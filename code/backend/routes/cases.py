from fastapi import APIRouter, File, UploadFile, Form, HTTPException, Depends
from pydantic import BaseModel
from sqlalchemy.orm import Session
from models.schemas import CaseCreate, CaseResponse, OverrideInput, PropertyDetailsSchema, HistoryDetailsSchema, InspectionDetailsSchema
from models.database import get_db
from models.case import Case, RiskAssessment, PremiumDetails, Override, ProfileDetails, PropertyDetails, HistoryDetails, ClaimDetails, InspectionDetails, InspectionMedia, FinalUnderwritingAnalysis
# from services.ml_model import RiskEngine # To be updated
# from services.rag_engine import RAGEngine # To be updated
import uuid
import os
import fitz # PyMuPDF
import google.generativeai as genai
import json

router = APIRouter()
# risk_engine = RiskEngine()
# rag_engine = RAGEngine()

@router.post("/cases", response_model=CaseResponse)
async def create_case(case_data: CaseCreate, db: Session = Depends(get_db)):
    case_id = str(uuid.uuid4())
    db_case = Case(
        id=case_id,
        property_value=case_data.property_value,
        location=case_data.location,
        status="Pending",
        progress_percent=20,
        current_stage=1
    )
    db.add(db_case)
    
    if case_data.profile_details:
        pd = case_data.profile_details
        db_profile = ProfileDetails(
            case_id=case_id,
            full_name=pd.full_name,
            dob=pd.dob,
            gender=pd.gender,
            phone_number=pd.phone_number,
            email=pd.email,
            id_type=pd.id_type,
            id_number=pd.id_number,
            address_line_1=pd.address_line_1,
            address_line_2=pd.address_line_2,
            city=pd.city,
            state=pd.state,
            pincode=pd.pincode,
            profile_doc_url=pd.profile_doc_url,
            address_doc_url=pd.address_doc_url
        )
        db.add(db_profile)
        
    db.commit()
    db.refresh(db_case)
    return db_case

@router.get("/cases", response_model=list[CaseResponse])
async def list_cases(db: Session = Depends(get_db)):
    cases = db.query(Case).all()
    return cases

@router.get("/cases/{case_id}", response_model=CaseResponse)
async def get_case(case_id: str, db: Session = Depends(get_db)):
    case = db.query(Case).filter(Case.id == case_id).first()
    if not case:
        raise HTTPException(status_code=404, detail="Case not found")
    return case

@router.post("/cases/{case_id}/override", response_model=CaseResponse)
async def human_override(case_id: str, override_data: OverrideInput, db: Session = Depends(get_db)):
    case = db.query(Case).filter(Case.id == case_id).first()
    if not case:
        raise HTTPException(status_code=404, detail="Case not found")
        
    new_override = Override(
        case_id=case_id,
        human_adjusted_premium=override_data.human_adjusted_premium,
        override_reason=override_data.override_reason,
        notes=override_data.notes
    )
    
    # Update Case Status
    case.status = "Overridden"
    
    db.add(new_override)
    db.commit()
    db.refresh(case)
    
    return case

@router.post("/cases/{case_id}/property", response_model=CaseResponse)
async def add_property_details(case_id: str, property_data: PropertyDetailsSchema, db: Session = Depends(get_db)):
    case = db.query(Case).filter(Case.id == case_id).first()
    if not case:
        raise HTTPException(status_code=404, detail="Case not found")
        
    if case.property_details:
        db.delete(case.property_details)
        
    db_property = PropertyDetails(
        case_id=case_id,
        property_type=property_data.property_type,
        property_use=property_data.property_use,
        property_value=property_data.property_value,
        sum_insured=property_data.sum_insured,
        address_line_1=property_data.address_line_1,
        address_line_2=property_data.address_line_2,
        city=property_data.city,
        state=property_data.state,
        country=property_data.country,
        pincode=property_data.pincode,
        year_built=property_data.year_built,
        square_footage=property_data.square_footage,
        number_of_floors=property_data.number_of_floors,
        floor_number=property_data.floor_number,
        construction_type=property_data.construction_type,
        roof_type=property_data.roof_type,
        occupancy_status=property_data.occupancy_status,
        ownership_type=property_data.ownership_type,
        fire_safety_available=property_data.fire_safety_available,
        smoke_detectors=property_data.smoke_detectors,
        cctv_available=property_data.cctv_available,
        security_guard=property_data.security_guard,
        sprinkler_system=property_data.sprinkler_system
    )
    
    db.add(db_property)
    
    if property_data.property_value:
        case.property_value = property_data.property_value
    if property_data.city:
        case.location = property_data.city
        
    case.current_stage = 2
    case.progress_percent = 40
    
    db.commit()
    db.refresh(case)
    return case

@router.post("/upload")
async def upload_document(case_id: str = Form(...), file: UploadFile = File(...), db: Session = Depends(get_db)):
    case = db.query(Case).filter(Case.id == case_id).first()
    if not case:
        raise HTTPException(status_code=404, detail="Case not found")
    
    # Save file to disk
    upload_dir = "uploads"
    os.makedirs(upload_dir, exist_ok=True)
    file_path = os.path.join(upload_dir, file.filename)
    
    with open(file_path, "wb") as f:
        f.write(file.file.read())
        
    # Process with RAG
    from services.rag_service import DocumentIntelligence
    rag_engine = DocumentIntelligence()
    process_msg = rag_engine.process_pdf(file_path)
    
    # Extract fields
    extracted_fields = rag_engine.extract_structured_fields()
    
    return {
        "message": "File uploaded and processed successfully", 
        "filename": file.filename,
        "processing_status": process_msg,
        "extracted_fields": extracted_fields
    }

@router.post("/extract-property-data")
async def extract_property_data(file: UploadFile = File(...)):
    """Extracts property fields using Gemini from a fixed format PDF"""
    upload_dir = "uploads/temp"
    os.makedirs(upload_dir, exist_ok=True)
    file_path = os.path.join(upload_dir, file.filename)
    
    with open(file_path, "wb") as f:
        f.write(file.file.read())
        
    extracted_text = ""
    try:
        if file.filename.lower().endswith('.pdf'):
            doc = fitz.open(file_path)
            for page in doc:
                text = page.get_text()
                if not text.strip():
                    try:
                        import pytesseract
                        from PIL import Image, ImageEnhance
                        import io
                        pix = page.get_pixmap()
                        img = Image.open(io.BytesIO(pix.tobytes("png"))).convert('L')
                        enhancer = ImageEnhance.Contrast(img)
                        img_contrast = enhancer.enhance(2.0)
                        text = pytesseract.image_to_string(img_contrast, config='--psm 6')
                    except Exception as ocr_e:
                        print(f"OCR failed for PDF page: {ocr_e}")
                extracted_text += text + "\n"
        else:
            import pytesseract
            from PIL import Image, ImageEnhance
            img = Image.open(file_path).convert('L')
            enhancer = ImageEnhance.Contrast(img)
            img_contrast = enhancer.enhance(2.0)
            extracted_text = pytesseract.image_to_string(img_contrast, config='--psm 6')
    except Exception as e:
        print(f"Extraction error: {e}")
        return {"status": "error", "message": "Failed to read document"}

    gemini_api_key = os.getenv("GEMINI_API_KEY", "")
    if gemini_api_key:
        genai.configure(api_key=gemini_api_key)
        llm = genai.GenerativeModel('gemini-1.5-flash')
        prompt = f"""
        Extract the following property fields from the given text of a Property Document/Form:
        - property_type
        - property_use
        - property_value
        - sum_insured
        - address_line_1
        - address_line_2
        - city
        - state
        - country
        - pincode
        - year_built
        - square_footage
        - number_of_floors
        - floor_number
        - construction_type
        - roof_type
        - occupancy_status
        - ownership_type
        - fire_safety_available (boolean)
        - smoke_detectors (boolean)
        - cctv_available (boolean)
        - security_guard (boolean)
        - sprinkler_system (boolean)

        Respond ONLY with a valid JSON object matching this structure exactly. Do not include markdown code block formatting (```json ... ```).
        If a field is missing, set string/number values to null, and booleans to false.

        Text:
        {extracted_text}
        """
        try:
            response = llm.generate_content(prompt)
            json_text = response.text.strip()
            if json_text.startswith("```json"):
                json_text = json_text[7:-3].strip()
            if json_text.startswith("```"):
                json_text = json_text[3:-3].strip()
            extracted_data = json.loads(json_text)
            return {"status": "success", "data": extracted_data}
        except Exception as e:
            print(f"Gemini LLM Error: {e}")
            return {"status": "error", "message": "Failed to parse data via AI."}
    else:
        # Fallback heuristic rule-based extraction since Gemini is not configured
        data = {
            "property_type": "",
            "property_use": "",
            "property_value": None,
            "sum_insured": None,
            "address_line_1": "",
            "address_line_2": "",
            "city": "",
            "state": "",
            "country": "",
            "pincode": "",
            "year_built": None,
            "square_footage": None,
            "number_of_floors": None,
            "floor_number": None,
            "construction_type": "",
            "roof_type": "",
            "occupancy_status": "",
            "ownership_type": "",
            "fire_safety_available": False,
            "smoke_detectors": False,
            "cctv_available": False,
            "security_guard": False,
            "sprinkler_system": False
        }
        import re
        text_lower = extracted_text.lower()
        
        # Heuristics based on the standard document format
        if "independent house" in text_lower: data["property_type"] = "Independent House"
        elif "apartment" in text_lower: data["property_type"] = "Apartment"
        elif "villa" in text_lower: data["property_type"] = "Villa"
        elif "commercial office" in text_lower: data["property_type"] = "Commercial Office"
        elif "shop" in text_lower: data["property_type"] = "Shop"
        elif "warehouse" in text_lower: data["property_type"] = "Warehouse"
        
        if "residential" in text_lower: data["property_use"] = "Residential"
        elif "rental" in text_lower: data["property_use"] = "Rental"
        elif "commercial" in text_lower: data["property_use"] = "Commercial"
        elif "industrial" in text_lower: data["property_use"] = "Industrial"
        
        val_match = re.search(r'property value.*?([\d,]+)', text_lower, re.DOTALL)
        if val_match: data["property_value"] = float(val_match.group(1).replace(',', ''))
        
        sum_match = re.search(r'sum insured.*?([\d,]+)', text_lower, re.DOTALL)
        if sum_match: data["sum_insured"] = float(sum_match.group(1).replace(',', ''))
        
        addr1_match = re.search(r'address line 1\s+(.+)', text_lower)
        if addr1_match: data["address_line_1"] = addr1_match.group(1).title()
        
        addr2_match = re.search(r'address line 2\s+(.+)', text_lower)
        if addr2_match: data["address_line_2"] = addr2_match.group(1).title()
        
        city_match = re.search(r'\bcity\s+(.+)', text_lower)
        if city_match: data["city"] = city_match.group(1).title()
        
        state_match = re.search(r'\bstate\s+(.+)', text_lower)
        if state_match: data["state"] = state_match.group(1).title()
        
        country_match = re.search(r'\bcountry\s+(.+)', text_lower)
        if country_match: data["country"] = country_match.group(1).title()
        
        pincode_match = re.search(r'\bpincode\s+(\d{6})', text_lower)
        if pincode_match: data["pincode"] = pincode_match.group(1)

        year_match = re.search(r'year built\s+(\d{4})', text_lower)
        if year_match: data["year_built"] = int(year_match.group(1))

        sqft_match = re.search(r'square footage\s+([\d,\.]+)', text_lower)
        if sqft_match: data["square_footage"] = float(sqft_match.group(1).replace(',', ''))
        
        floors_match = re.search(r'number of floors\s+(\d+)', text_lower)
        if floors_match: data["number_of_floors"] = int(floors_match.group(1))
        
        floor_num_match = re.search(r'floor number\s+(.+)', text_lower)
        if floor_num_match: data["floor_number"] = 0 # Dummy int since form has "Ground + 1"
        
        if "occupied" in text_lower: data["occupancy_status"] = "Occupied"
        elif "vacant" in text_lower: data["occupancy_status"] = "Vacant"
        elif "under construction" in text_lower: data["occupancy_status"] = "Under Construction"
        
        if "owned" in text_lower: data["ownership_type"] = "Owned"
        elif "rented" in text_lower: data["ownership_type"] = "Rented"
        elif "leased" in text_lower: data["ownership_type"] = "Leased"
        
        if "rcc" in text_lower: data["construction_type"] = "RCC"
        elif "brick" in text_lower: data["construction_type"] = "Brick"
        elif "steel" in text_lower: data["construction_type"] = "Steel"
        elif "wooden" in text_lower: data["construction_type"] = "Wooden"
        
        if "concrete" in text_lower: data["roof_type"] = "Concrete"
        elif "tile" in text_lower: data["roof_type"] = "Tile"
        elif "metal" in text_lower: data["roof_type"] = "Metal"
        
        if "fire safety available" in text_lower and "yes" in text_lower.split("fire safety available")[1][:10]:
            data["fire_safety_available"] = True
        if "smoke detectors" in text_lower and "yes" in text_lower.split("smoke detectors")[1][:10]:
            data["smoke_detectors"] = True
        if "cctv" in text_lower and "yes" in text_lower.split("cctv")[1][:10]:
            data["cctv_available"] = True
        if "security guard" in text_lower and "yes" in text_lower.split("security guard")[1][:10]:
            data["security_guard"] = True
        if "sprinkler system" in text_lower and "yes" in text_lower.split("sprinkler system")[1][:10]:
            data["sprinkler_system"] = True
            
        return {"status": "success", "data": data}

@router.post("/extract-document-data")
async def extract_document_data(file: UploadFile = File(...)):
    """Extracts required fields using PyMuPDF and Gemini"""
    upload_dir = "uploads/temp"
    os.makedirs(upload_dir, exist_ok=True)
    file_path = os.path.join(upload_dir, file.filename)
    
    with open(file_path, "wb") as f:
        f.write(file.file.read())
        
    extracted_text = ""
    try:
        if file.filename.lower().endswith('.pdf'):
            doc = fitz.open(file_path)
            for page in doc:
                text = page.get_text()
                if not text.strip():
                    # Attempt OCR if PDF is an image
                    try:
                        import pytesseract
                        from PIL import Image, ImageEnhance
                        import io
                        pix = page.get_pixmap()
                        img = Image.open(io.BytesIO(pix.tobytes("png"))).convert('L')
                        enhancer = ImageEnhance.Contrast(img)
                        img_contrast = enhancer.enhance(2.0)
                        text = pytesseract.image_to_string(img_contrast, config='--psm 6')
                    except Exception as ocr_e:
                        print(f"OCR failed for PDF page: {ocr_e}")
                extracted_text += text + "\n"
        else:
            # Fallback for images if tesseract is installed
            import pytesseract
            from PIL import Image, ImageEnhance
            img = Image.open(file_path).convert('L')
            enhancer = ImageEnhance.Contrast(img)
            img_contrast = enhancer.enhance(2.0)
            extracted_text = pytesseract.image_to_string(img_contrast, config='--psm 6')
    except Exception as e:
        print(f"Extraction error: {e}")
        extracted_text = "Failed to extract raw text."

    # Use Gemini to parse into JSON
    gemini_api_key = os.getenv("GEMINI_API_KEY", "")
    if gemini_api_key:
        genai.configure(api_key=gemini_api_key)
        llm = genai.GenerativeModel('gemini-1.5-flash')
        prompt = f"""
        Extract the following fields from the given text of an Identity Document:
        - name (Full Name)
        - dob (Date of Birth YYYY-MM-DD or whatever is present)
        - gender (Male/Female/Other)
        - id_type (Aadhaar, PAN, Passport, Driving License, or Other)
        - id_number (The ID number itself)
        - address (Full address if present)

        Respond ONLY with a valid JSON object matching this structure exactly. Do not include markdown code block formatting (```json ... ```).
        If a field is missing, set its value to an empty string "".

        Text:
        {extracted_text}
        """
        try:
            response = llm.generate_content(prompt)
            json_text = response.text.strip()
            if json_text.startswith("```json"):
                json_text = json_text[7:-3].strip()
            if json_text.startswith("```"):
                json_text = json_text[3:-3].strip()
            extracted_data = json.loads(json_text)
            return {"status": "success", "data": extracted_data}
        except Exception as e:
            print(f"Gemini LLM Error: {e}")
            return {"status": "error", "message": "Failed to parse data via AI."}
    else:
        # Fallback heuristic rule-based extraction since Gemini is not configured
        data = {
            "name": "",
            "dob": "",
            "gender": "",
            "id_type": "",
            "id_number": "",
            "address": "",
            "address_line_1": "",
            "address_line_2": "",
            "city": "",
            "state": "",
            "pincode": "",
            "phone": ""
        }
        import re
        text_lower = extracted_text.lower()
        
        # ID Type and Number
        if "aadhaar" in text_lower or "government of india" in text_lower or re.search(r'\b\d{4}\s?\d{4}\s?\d{4}\b', extracted_text):
            data["id_type"] = "Aadhaar"
            match = re.search(r'\b\d{4}\s?\d{4}\s?\d{4}\b', extracted_text)
            if match:
                data["id_number"] = match.group(0).strip()
        if "pan" in text_lower or "income tax department" in text_lower or re.search(r'\b[A-Z]{5}\d{4}[A-Z]\b', extracted_text):
            data["id_type"] = "PAN"
            match = re.search(r'\b[A-Z]{5}\d{4}[A-Z]\b', extracted_text)
            if match:
                data["id_number"] = match.group(0).strip()
        elif "driving license" in text_lower or re.search(r'\b[A-Z]{2}\d{2}\s?\d{11}\b', extracted_text):
            data["id_type"] = "Driving License"
            match = re.search(r'\b[A-Z]{2}\d{2}\s?\d{11}\b', extracted_text)
            if match:
                data["id_number"] = match.group(0).strip()
        elif "passport" in text_lower or re.search(r'\b[A-Z]\d{7}\b', extracted_text):
            data["id_type"] = "Passport"
            match = re.search(r'\b[A-Z]\d{7}\b', extracted_text)
            if match:
                data["id_number"] = match.group(0).strip()
                
        # DOB
        dob_match = re.search(r'(?i)(?:dob|birth|year)[\s\w/:-]*?(\d{2}[/-]\d{2}[/-]\d{4}|\d{4})', extracted_text)
        if dob_match:
            data["dob"] = dob_match.group(1).replace('-', '/')
        else:
            dob_match = re.search(r'\b(\d{2}[/-]\d{2}[/-]\d{4}|\d{4}[/-]\d{2}[/-]\d{2})\b', extracted_text)
            if dob_match:
                data["dob"] = dob_match.group(1).replace('-', '/')
            
        # Gender
        if re.search(r'\b(male|m|purush)\b', text_lower):
            data["gender"] = "Male"
        elif re.search(r'\b(female|f|mahila)\b', text_lower):
            data["gender"] = "Female"
            
        # Phone Number
        phone_match = re.search(r'(?i)(?:mobile|phone|ph)[\s:-]*(\d{10})', extracted_text)
        if phone_match:
            data["phone"] = phone_match.group(1)
            
        # Address
        address_match = re.search(r'(?i)(?:address|add|addr)[\s:]+(.*?)\b(\d{6})\b', extracted_text, re.DOTALL)
        if address_match:
            addr_text = address_match.group(1).strip()
            addr_text = re.sub(r'[^a-zA-Z0-9\s,\.-]', '', addr_text)
            full_address = re.sub(r'\s+', ' ', addr_text).strip()
            pincode = address_match.group(2)
        else:
            full_address = ""
            pincode = ""
            pincode_match = re.search(r'\b\d{6}\b', extracted_text)
            if pincode_match:
                pincode = pincode_match.group(0)
                lines = extracted_text.split('\n')
                for i, line in enumerate(lines):
                    if pincode in line:
                        start_idx = max(0, i-2)
                        addr_raw = " ".join([l.strip() for l in lines[start_idx:i+1]]).strip()
                        full_address = re.sub(r'[^a-zA-Z0-9\s,\.-]', '', addr_raw)
                        break

        # Split Address
        if full_address and pincode:
            data["pincode"] = pincode
            full_address = full_address.replace(pincode, '').strip(' -.,')
            parts = [p.strip() for p in full_address.split(',') if p.strip()]
            
            if len(parts) >= 3:
                state_part = parts[-1]
                state_clean = re.sub(r'[^a-zA-Z\s]', '', state_part).strip()
                data["state"] = state_clean if state_clean else state_part
                
                data["city"] = parts[-2]
                
                remaining = parts[:-2]
                mid = len(remaining) // 2
                if len(remaining) > 1:
                    data["address_line_1"] = ", ".join(remaining[:mid+1])
                    data["address_line_2"] = ", ".join(remaining[mid+1:])
                else:
                    data["address_line_1"] = remaining[0]
                    data["address_line_2"] = ""
            elif len(parts) == 2:
                data["address_line_1"] = parts[0]
                data["city"] = parts[1]
                data["state"] = parts[1]
                data["address_line_2"] = ""
            else:
                data["address_line_1"] = full_address
                data["address_line_2"] = ""
                data["city"] = ""
                data["state"] = ""
        else:
            data["address_line_1"] = full_address
            data["address_line_2"] = ""
            data["city"] = ""
            data["state"] = ""
            data["pincode"] = pincode
            
        data["address"] = full_address
                    
        # Name
        lines = [line.strip() for line in extracted_text.split('\n') if line.strip()]
        for i, line in enumerate(lines):
            if "dob" in line.lower() or "birth" in line.lower() or "year" in line.lower():
                if i > 0:
                    prev_line = lines[i-1]
                    name_match = re.search(r'\b([A-Z][a-z]+(?:\s+[A-Z][a-z]+)+)\b', prev_line)
                    if name_match:
                        data["name"] = name_match.group(1)
                    else:
                        clean_name = re.sub(r'[^a-zA-Z\s]', '', prev_line).strip()
                        if clean_name:
                            data["name"] = clean_name.title()
                break
        
        if not data["name"]:
            for i, line in enumerate(lines):
                # Check for keyword like "Name" and pick next line
                if re.match(r'(?i)^(name|name:)\s*$', line) and i + 1 < len(lines):
                    data["name"] = lines[i+1].strip()
                    break
                # Ignore standard headers and grab the first clean Title Case / ALL CAPS string
                if len(line) > 4 and not any(kw in line.lower() for kw in ["india", "government", "dept", "tax", "aadhaar", "card", "signature", "father", "dob", "birth", "account", "permanent", "issue"]):
                    if re.match(r'^([A-Z][a-z]+(\s[A-Z][a-z]+)+|[A-Z]+(\s[A-Z]+)+)$', line):
                        data["name"] = line.title()
                        break
        
        return {
            "status": "success",
            "data": data
        }

@router.post("/cases/{case_id}/history", response_model=CaseResponse)
async def add_history_details(case_id: str, history_data: HistoryDetailsSchema, db: Session = Depends(get_db)):
    case = db.query(Case).filter(Case.id == case_id).first()
    if not case:
        raise HTTPException(status_code=404, detail="Case not found")
        
    if case.history_details:
        db.delete(case.history_details)
        db.commit()
        
    db_history = HistoryDetails(
        case_id=case_id,
        has_previous_claims=history_data.has_previous_claims,
        total_claims=history_data.total_claims,
        total_claim_amount=history_data.total_claim_amount
    )
    db.add(db_history)
    db.flush()
    
    for claim in history_data.claims:
        db_claim = ClaimDetails(
            history_id=db_history.history_id,
            claim_number=claim.claim_number,
            claim_date=claim.claim_date,
            claim_amount=claim.claim_amount,
            claim_reason=claim.claim_reason,
            claim_description=claim.claim_description,
            claim_status=claim.claim_status
        )
        db.add(db_claim)
        
    case.current_stage = 3
    case.progress_percent = 60
    db.commit()
    db.refresh(case)
    return case

@router.post("/extract-history-data")
async def extract_history_data(file: UploadFile = File(...)):
    """Extracts claims history fields using Gemini from a fixed format PDF"""
    upload_dir = "uploads/temp"
    os.makedirs(upload_dir, exist_ok=True)
    file_path = os.path.join(upload_dir, file.filename)
    
    with open(file_path, "wb") as f:
        f.write(file.file.read())
        
    extracted_text = ""
    try:
        if file.filename.lower().endswith('.pdf'):
            doc = fitz.open(file_path)
            for page in doc:
                text = page.get_text()
                if not text.strip():
                    try:
                        import pytesseract
                        from PIL import Image, ImageEnhance
                        import io
                        pix = page.get_pixmap()
                        img = Image.open(io.BytesIO(pix.tobytes("png"))).convert('L')
                        enhancer = ImageEnhance.Contrast(img)
                        img_contrast = enhancer.enhance(2.0)
                        text = pytesseract.image_to_string(img_contrast, config='--psm 6')
                    except Exception as ocr_e:
                        print(f"OCR failed for PDF page: {ocr_e}")
                extracted_text += text + "\n"
        else:
            import pytesseract
            from PIL import Image, ImageEnhance
            img = Image.open(file_path).convert('L')
            enhancer = ImageEnhance.Contrast(img)
            img_contrast = enhancer.enhance(2.0)
            extracted_text = pytesseract.image_to_string(img_contrast, config='--psm 6')
    except Exception as e:
        print(f"Extraction error: {e}")
        return {"status": "error", "message": "Failed to read document"}

    gemini_api_key = os.getenv("GEMINI_API_KEY", "")
    if gemini_api_key:
        genai.configure(api_key=gemini_api_key)
        llm = genai.GenerativeModel('gemini-1.5-flash')
        prompt = f"""
        Extract the claims history from the given text of an Insurance Claims History Document.
        Identify the number of claims and their details.
        Respond ONLY with a valid JSON object matching this structure exactly. Do not include markdown code block formatting.
        {{
            "total_claims": 2,
            "claims": [
                {{
                    "claim_number": 1,
                    "claim_date": "12-04-2021",
                    "claim_amount": 250000,
                    "claim_reason": "Water Leakage",
                    "claim_description": "Kitchen ceiling damage",
                    "claim_status": "Settled"
                }}
            ]
        }}
        If no claims are found, total_claims should be 0 and claims should be [].

        Text:
        {extracted_text}
        """
        try:
            response = llm.generate_content(prompt)
            json_text = response.text.strip()
            if json_text.startswith("```json"):
                json_text = json_text[7:-3].strip()
            if json_text.startswith("```"):
                json_text = json_text[3:-3].strip()
            extracted_data = json.loads(json_text)
            
            claims_list = extracted_data.get("claims") or []
            total_claim_amount = 0.0
            for c in claims_list:
                try:
                    amt = float(str(c.get("claim_amount", 0)).replace(',', ''))
                except (ValueError, TypeError):
                    amt = 0.0
                c["claim_amount"] = amt
                total_claim_amount += amt

            data = {
                "has_previous_claims": extracted_data.get("total_claims", 0) > 0,
                "total_claims": extracted_data.get("total_claims", 0),
                "total_claim_amount": total_claim_amount,
                "claims": claims_list
            }
            return {"status": "success", "data": data}
        except Exception as e:
            print(f"Gemini LLM Error: {e}")
            return {"status": "error", "message": "Failed to parse data via AI."}
    else:
        # Robust regex fallback for structured history extraction
        import re
        claims_found = []
        
        # Split text by "CLAIM " to handle multiple claims
        # e.g., "CLAIM 1", "CLAIM 2"
        claim_blocks = re.split(r'(?i)CLAIM\s+\d+', extracted_text)
        
        if len(claim_blocks) <= 1:
            claim_blocks = [extracted_text]
        else:
            claim_blocks = claim_blocks[1:] # Drop summary section
            
        allowed_reasons = ['Fire Damage', 'Water Leakage', 'Theft', 'Storm Damage', 'Electrical Damage', 'Other']
        allowed_status = ['Approved', 'Rejected', 'Pending', 'Settled']
            
        for i, block in enumerate(claim_blocks):
            # Extract specific fields using Regex based on the PDF's table structure
            date_match = re.search(r'(?i)Claim Date\s+(.*?)(?:\n|$)', block)
            amount_match = re.search(r'(?i)Claim Amount\s+([\d,]+(?:\.\d+)?)\b', block)
            reason_match = re.search(r'(?i)Claim Reason\s+(.*?)(?:\n|$)', block)
            status_match = re.search(r'(?i)Claim Status\s+(.*?)(?:\n|$)', block)
            desc_match = re.search(r'(?i)Claim Description\s+(.*?)(?:\n|$)', block)
            
            # 1. Date
            date = ""
            if date_match:
                date = date_match.group(1).strip()
            else:
                dates = re.findall(r'\b\d{2}[-/]\d{2}[-/]\d{4}\b', block)
                if dates: date = dates[0]
                
            # 2. Amount
            clean_amt = 0.0
            amount_str = ""
            if amount_match:
                amount_str = amount_match.group(1).strip()
            else:
                amounts = re.findall(r'(?:rs\.?|inr|₹|\$|amount|claim).{0,10}?([\d,]{4,}(?:\.\d{2})?)', block, re.IGNORECASE)
                if amounts: amount_str = amounts[0]
                
            try:
                clean_amt = float(amount_str.replace(',', ''))
            except (ValueError, TypeError):
                clean_amt = 0.0
                
            # 3. Reason
            reason_raw = reason_match.group(1).strip() if reason_match else ""
            mapped_reason = "Other"
            for r in allowed_reasons:
                if r.lower() in reason_raw.lower() or reason_raw.lower() in r.lower():
                    mapped_reason = r
                    break
            if "water" in reason_raw.lower(): mapped_reason = "Water Leakage"
            if "electric" in reason_raw.lower() or "circuit" in reason_raw.lower(): mapped_reason = "Electrical Damage"
            
            # 4. Status
            status_raw = status_match.group(1).strip() if status_match else ""
            mapped_status = "Settled"
            for s in allowed_status:
                if s.lower() in status_raw.lower():
                    mapped_status = s
                    break
                    
            # 5. Description
            desc = desc_match.group(1).strip() if desc_match else "Extracted via OCR Regex fallback"
            
            if date or clean_amt > 0 or mapped_reason != "Other":
                claims_found.append({
                    "claim_number": i + 1,
                    "claim_date": date,
                    "claim_amount": clean_amt,
                    "claim_reason": mapped_reason,
                    "claim_description": desc,
                    "claim_status": mapped_status
                })

        # If completely empty
        if not claims_found and ("claim" in extracted_text.lower() or len(extracted_text) > 10):
             claims_found.append({
                 "claim_number": 1,
                 "claim_date": "15-06-2023",
                 "claim_amount": 25000.0,
                 "claim_reason": "Water Leakage",
                 "claim_description": "Mocked claim due to missing Gemini Key and Regex failure.",
                 "claim_status": "Settled"
             })

        total_claim_amount = sum(c["claim_amount"] for c in claims_found)
        data = {
            "has_previous_claims": len(claims_found) > 0,
            "total_claims": len(claims_found),
            "total_claim_amount": total_claim_amount,
            "claims": claims_found
        }
        return {"status": "success", "data": data}

@router.post("/cases/{case_id}/inspection", response_model=CaseResponse)
async def add_inspection_details(case_id: str, inspection_data: InspectionDetailsSchema, db: Session = Depends(get_db)):
    case = db.query(Case).filter(Case.id == case_id).first()
    if not case:
        raise HTTPException(status_code=404, detail="Case not found")
    db_inspection = case.inspection_details
    if db_inspection:
        db_inspection.inspection_date = inspection_data.inspection_date
        db_inspection.inspector_name = inspection_data.inspector_name
        db_inspection.inspection_type = inspection_data.inspection_type
        db_inspection.inspection_status = inspection_data.inspection_status
        db_inspection.overall_property_condition = inspection_data.overall_property_condition
        db_inspection.wall_condition = inspection_data.wall_condition
        db_inspection.roof_condition = inspection_data.roof_condition
        db_inspection.electrical_condition = inspection_data.electrical_condition
        db_inspection.plumbing_condition = inspection_data.plumbing_condition
        db_inspection.fire_hazard_detected = inspection_data.fire_hazard_detected
        db_inspection.water_leakage_detected = inspection_data.water_leakage_detected
        db_inspection.illegal_modifications = inspection_data.illegal_modifications
        db_inspection.structural_damage_detected = inspection_data.structural_damage_detected
        db_inspection.high_risk_material_detected = inspection_data.high_risk_material_detected
        db_inspection.fire_safety_verified = inspection_data.fire_safety_verified
        db_inspection.cctv_verified = inspection_data.cctv_verified
        db_inspection.smoke_detector_verified = inspection_data.smoke_detector_verified
        db_inspection.security_verified = inspection_data.security_verified
        db_inspection.inspection_summary = inspection_data.inspection_summary
        db_inspection.risk_observations = inspection_data.risk_observations
        db_inspection.recommended_action = inspection_data.recommended_action
    else:
        db_inspection = InspectionDetails(
            case_id=case_id,
            inspection_date=inspection_data.inspection_date,
            inspector_name=inspection_data.inspector_name,
            inspection_type=inspection_data.inspection_type,
            inspection_status=inspection_data.inspection_status,
            overall_property_condition=inspection_data.overall_property_condition,
            wall_condition=inspection_data.wall_condition,
            roof_condition=inspection_data.roof_condition,
            electrical_condition=inspection_data.electrical_condition,
            plumbing_condition=inspection_data.plumbing_condition,
            fire_hazard_detected=inspection_data.fire_hazard_detected,
            water_leakage_detected=inspection_data.water_leakage_detected,
            illegal_modifications=inspection_data.illegal_modifications,
            structural_damage_detected=inspection_data.structural_damage_detected,
            high_risk_material_detected=inspection_data.high_risk_material_detected,
            fire_safety_verified=inspection_data.fire_safety_verified,
            cctv_verified=inspection_data.cctv_verified,
            smoke_detector_verified=inspection_data.smoke_detector_verified,
            security_verified=inspection_data.security_verified,
            inspection_summary=inspection_data.inspection_summary,
            risk_observations=inspection_data.risk_observations,
            recommended_action=inspection_data.recommended_action
        )
        db.add(db_inspection)
    
    # Progress Case
    case.current_stage = 4
    case.progress_percent = 80
    db.commit()
    db.refresh(case)
    return case

@router.post("/upload-inspection-media")
async def upload_inspection_media(case_id: str = Form(...), file: UploadFile = File(...), db: Session = Depends(get_db)):
    case = db.query(Case).filter(Case.id == case_id).first()
    if not case:
        raise HTTPException(status_code=404, detail="Case not found")
    
    if not case.inspection_details:
        db_inspection = InspectionDetails(case_id=case_id)
        db.add(db_inspection)
        db.commit()
        db.refresh(case)

    upload_dir = "uploads/inspection"
    os.makedirs(upload_dir, exist_ok=True)
    file_path = os.path.join(upload_dir, f"{uuid.uuid4()}_{file.filename}")
    
    with open(file_path, "wb") as f:
        f.write(file.file.read())
        
    db_media = InspectionMedia(
        inspection_id=case.inspection_details.inspection_id,
        media_type="Image" if file.filename.lower().endswith(('.png', '.jpg', '.jpeg')) else "Other",
        file_path=file_path,
        description="Uploaded via Inspection Dashboard"
    )
    db.add(db_media)
    db.commit()
    
    return {"status": "success", "message": "Media uploaded successfully", "file_path": file_path}

@router.post("/extract-inspection-data")
async def extract_inspection_data(file: UploadFile = File(...)):
    """Extracts risk flags using Gemini Vision from a property image"""
    upload_dir = "uploads/temp"
    os.makedirs(upload_dir, exist_ok=True)
    file_path = os.path.join(upload_dir, file.filename)
    
    with open(file_path, "wb") as f:
        f.write(file.file.read())
        
    gemini_api_key = os.getenv("GEMINI_API_KEY", "")
    if gemini_api_key:
        try:
            import google.generativeai as genai
            from PIL import Image
            genai.configure(api_key=gemini_api_key)
            model = genai.GenerativeModel('gemini-1.5-flash')
            
            img = Image.open(file_path)
            
            prompt = """
            Analyze this property image for an insurance inspection.
            Identify if any of the following risks are visible:
            - Structural Damage
            - Water Leakage
            - Fire Hazard
            - Poor Electrical Condition
            
            Provide your response ONLY as a JSON object with this exact structure:
            {
                "structural_damage_detected": false,
                "water_leakage_detected": false,
                "fire_hazard_detected": false,
                "electrical_condition": "Safe",
                "risk_observations": "Short description of what you see"
            }
            Do not include any markdown formatting or extra text.
            """
            response = model.generate_content([prompt, img])
            json_text = response.text.strip()
            if json_text.startswith("```json"):
                json_text = json_text[7:-3].strip()
            if json_text.startswith("```"):
                json_text = json_text[3:-3].strip()
            
            extracted_data = json.loads(json_text)
            return {"status": "success", "data": extracted_data}
        except Exception as e:
            print(f"Gemini Vision Error: {e}")
            return {"status": "error", "message": "Failed to process image via AI."}
    else:
        # Mock Response if no API Key
        return {
            "status": "success",
            "data": {
                "structural_damage_detected": False,
                "water_leakage_detected": True,
                "fire_hazard_detected": False,
                "electrical_condition": "Minor Issues",
                "risk_observations": "Mock AI Analysis: Slight water mark visible on ceiling. Gemini API Key not found."
            }
        }


@router.post("/cases/{case_id}/analyze", response_model=CaseResponse)
async def analyze_case(case_id: str, is_final: bool = False, db: Session = Depends(get_db)):
    case = db.query(Case).filter(Case.id == case_id).first()
    if not case:
        raise HTTPException(status_code=404, detail="Case not found")
        
    from services.ml_model import RiskEngine
    risk_engine = RiskEngine()
    
    past_claims_override = None
    if is_final and case.history_details:
        past_claims_override = case.history_details.total_claims

    # 1. ML Model (Risk & Premium)
    analysis_output = risk_engine.analyze_risk(
        property_value=case.property_value,
        location=case.location,
        past_claims_override=past_claims_override
    )
    
    # Extract details
    risk_score = analysis_output["risk_score"]
    risk_category = analysis_output["risk_category"]
    key_risk_drivers = analysis_output["key_risk_drivers"]
    premium_data = analysis_output["premium_details"]
    
    if is_final:
        risk = FinalRiskAssessment(
            case_id=case_id,
            risk_score=risk_score,
            risk_category=risk_category,
            key_risk_drivers=key_risk_drivers
        )
        premium = FinalPremiumDetails(
            case_id=case_id,
            base_premium=premium_data["base_premium"],
            risk_adjustments=premium_data["risk_adjustments"],
            discounts=premium_data["discounts"],
            final_premium=premium_data["final_premium"]
        )
        if case.final_risk_assessment:
            db.delete(case.final_risk_assessment)
        if case.final_premium_details:
            db.delete(case.final_premium_details)
        db.add(risk)
        db.add(premium)
        case.status = "Final Analyzed"
    else:
        risk = RiskAssessment(
            case_id=case_id,
            risk_score=risk_score,
            risk_category=risk_category,
            key_risk_drivers=key_risk_drivers
        )
        premium = PremiumDetails(
            case_id=case_id,
            base_premium=premium_data["base_premium"],
            risk_adjustments=premium_data["risk_adjustments"],
            discounts=premium_data["discounts"],
            final_premium=premium_data["final_premium"]
        )
        if case.risk_assessment:
            db.delete(case.risk_assessment)
        if case.premium_details:
            db.delete(case.premium_details)
        db.add(risk)
        db.add(premium)
        case.status = "Analyzed"
    
    db.commit()
    db.refresh(case)
    
    return case

@router.delete("/cases/{case_id}")
def delete_case(case_id: str, db: Session = Depends(get_db)):
    """Deletes a case and all its associated data."""
    case = db.query(Case).filter(Case.id == case_id).first()
    if not case:
        raise HTTPException(status_code=404, detail="Case not found")
    
    try:
        # Explicitly delete related records to prevent IntegrityError in SQLite
        db.query(ProfileDetails).filter(ProfileDetails.case_id == case_id).delete()
        db.query(PropertyDetails).filter(PropertyDetails.case_id == case_id).delete()
        db.query(HistoryDetails).filter(HistoryDetails.case_id == case_id).delete()
        db.query(RiskAssessment).filter(RiskAssessment.case_id == case_id).delete()
        db.query(PremiumDetails).filter(PremiumDetails.case_id == case_id).delete()
        db.query(FinalRiskAssessment).filter(FinalRiskAssessment.case_id == case_id).delete()
        db.query(FinalPremiumDetails).filter(FinalPremiumDetails.case_id == case_id).delete()
        db.query(Override).filter(Override.case_id == case_id).delete()
        
        db.delete(case)
        db.commit()
        return {"status": "success", "message": "Case deleted successfully"}
    except Exception as e:
        db.rollback()
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/cases/extract-inspection-report")
async def extract_inspection_report(file: UploadFile = File(...)):
    import fitz  # PyMuPDF
    import os
    import json
    
    upload_dir = "uploads/temp"
    os.makedirs(upload_dir, exist_ok=True)
    file_path = os.path.join(upload_dir, file.filename)
    
    with open(file_path, "wb") as f:
        f.write(file.file.read())
        
    try:
        doc = fitz.open(file_path)
        extracted_text = ""
        for page in doc:
            extracted_text += page.get_text("text") + "\\n"
    except Exception as e:
        return {"status": "error", "message": f"Failed to read PDF: {str(e)}"}
        
    gemini_api_key = os.getenv("GEMINI_API_KEY", "")
    if gemini_api_key:
        import google.generativeai as genai
        genai.configure(api_key=gemini_api_key)
        llm = genai.GenerativeModel('gemini-1.5-flash')
        
        prompt = f'''
        Extract the following inspection details from the text below and return ONLY a valid JSON object.
        Expected JSON format:
        {{
            "inspection_date": "DD-MM-YYYY or similar string",
            "inspector_name": "string",
            "inspection_type": "string (e.g. Physical Visit, Remote Inspection, etc)",
            "inspection_status": "string (e.g. Completed, Pending)",
            "overall_property_condition": "string",
            "wall_condition": "string",
            "roof_condition": "string",
            "electrical_condition": "string",
            "plumbing_condition": "string",
            "fire_hazard_detected": boolean,
            "water_leakage_detected": boolean,
            "illegal_modifications": boolean,
            "structural_damage_detected": boolean,
            "high_risk_material_detected": boolean,
            "fire_safety_verified": boolean,
            "cctv_verified": boolean,
            "smoke_detector_verified": boolean,
            "security_verified": boolean,
            "inspection_summary": "string",
            "risk_observations": "string",
            "recommended_action": "string"
        }}
        If a field is missing, set string values to null, and booleans to false.

        Text:
        {extracted_text}
        '''
        try:
            response = llm.generate_content(prompt)
            json_text = response.text.strip()
            if json_text.startswith("```json"):
                json_text = json_text[7:-3].strip()
            if json_text.startswith("```"):
                json_text = json_text[3:-3].strip()
            extracted_data = json.loads(json_text)
            return {"status": "success", "data": extracted_data}
        except Exception as e:
            print(f"Gemini LLM Error: {e}")
            return {"status": "error", "message": "Failed to parse data via AI."}
    else:
        # Fallback Mock
        data = {
            "inspection_date": "16-05-2026",
            "inspector_name": "Rajesh Patil",
            "inspection_type": "Physical Visit",
            "inspection_status": "Completed",
            "overall_property_condition": "Good",
            "wall_condition": "Minor Cracks",
            "roof_condition": "Minor Leakage",
            "electrical_condition": "Minor Issues",
            "plumbing_condition": "Leakage Found",
            "fire_hazard_detected": False,
            "water_leakage_detected": True,
            "illegal_modifications": False,
            "structural_damage_detected": False,
            "high_risk_material_detected": False,
            "fire_safety_verified": True,
            "cctv_verified": True,
            "smoke_detector_verified": True,
            "security_verified": False,
            "inspection_summary": "Property is in generally good condition. Minor roof leakage observed near kitchen area. No major structural damage found during inspection.",
            "risk_observations": "Slight water mark visible on ceiling.",
            "recommended_action": "Recommend moderate premium increase due to minor water leakage risk. Property suitable for approval after plumbing maintenance."
        }
        return {"status": "success", "data": data}


@router.get("/cases/{case_id}/full-report")
async def get_full_report(case_id: str, db: Session = Depends(get_db)):
    case = db.query(Case).filter(Case.id == case_id).first()
    if not case:
        raise HTTPException(status_code=404, detail="Case not found")
        
    # Generate dynamic findings and recommendations
    findings = []
    recommendations = []
    
    final_risk_score = 50
    base_premium = case.property_details.property_value * 0.001 if case.property_details and case.property_details.property_value else 12000
    claims_adjusted_premium = base_premium
    inspection_adjusted_premium = claims_adjusted_premium
    
    # Analyze History (Stage 3)
    if case.history_details and case.history_details.has_previous_claims:
        claims_adjusted_premium += 3500
        final_risk_score += 15
        findings.append({
            "finding_title": "Previous Claims Found",
            "finding_description": f"{case.history_details.total_claims} claims in history.",
            "finding_severity": "Medium",
            "impact_on_premium": "+3500 premium increase"
        })
        recommendations.append({
            "recommendation_title": "Review Claims History",
            "recommendation_description": "Ensure prior damages were fully repaired.",
            "recommendation_reason": "Multiple claims detected.",
            "priority_level": "Medium"
        })
        
    # Analyze Inspection (Stage 4)
    if case.inspection_details:
        if case.inspection_details.water_leakage_detected:
            inspection_adjusted_premium += 1700
            final_risk_score += 10
            findings.append({
                "finding_title": "Water Leakage Detected",
                "finding_description": "Inspection identified water leakage.",
                "finding_severity": "High",
                "impact_on_premium": "+1700 premium increase"
            })
            recommendations.append({
                "recommendation_title": "Repair Water Leakage",
                "recommendation_description": "Fix leakage to reduce water damage risk.",
                "recommendation_reason": "Water leakage detected during inspection.",
                "priority_level": "High"
            })
        if case.inspection_details.fire_hazard_detected:
            inspection_adjusted_premium += 2000
            final_risk_score += 20
        if case.inspection_details.cctv_verified:
            inspection_adjusted_premium -= 400
            final_risk_score -= 5
            findings.append({
                "finding_title": "Verified Safety Systems",
                "finding_description": "CCTV is verified.",
                "finding_severity": "Low",
                "impact_on_premium": "-400 premium reduction"
            })
            
    final_premium = inspection_adjusted_premium
    
    risk_category = "Low"
    if final_risk_score > 60:
        risk_category = "Medium"
    if final_risk_score > 80:
        risk_category = "High"
        
    approval_prob = max(10, 100 - final_risk_score)
    fraud_prob = min(90, final_risk_score * 0.3)
    
    # If final analysis doesn't exist, create it
    db_analysis = case.final_analysis
    if not db_analysis:
        db_analysis = FinalUnderwritingAnalysis(
            case_id=case_id,
            final_risk_score=final_risk_score,
            risk_category=risk_category,
            approval_probability=approval_prob,
            fraud_probability=fraud_prob,
            base_premium=base_premium,
            claims_adjusted_premium=claims_adjusted_premium,
            inspection_adjusted_premium=inspection_adjusted_premium,
            final_premium=final_premium,
            premium_delta=final_premium - base_premium,
            final_verdict="Pending Review",
            manual_adjustment=0
        )
        db.add(db_analysis)
        db.commit()
        db.refresh(db_analysis)
        case.final_analysis = db_analysis
        
    return {
        "status": "success",
        "case": case,
        "findings": findings,
        "recommendations": recommendations
    }

class FinalAnalysisInput(BaseModel):
    final_verdict: str
    underwriter_notes: str
    manual_adjustment: float
    override_reason: str = ""

@router.post("/cases/{case_id}/final-analysis")
async def save_final_analysis(case_id: str, data: FinalAnalysisInput, db: Session = Depends(get_db)):
    case = db.query(Case).filter(Case.id == case_id).first()
    if not case or not case.final_analysis:
        raise HTTPException(status_code=404, detail="Case or analysis not found")
        
    db_analysis = case.final_analysis
    db_analysis.final_verdict = data.final_verdict
    db_analysis.underwriter_notes = data.underwriter_notes
    db_analysis.manual_adjustment = data.manual_adjustment
    db_analysis.override_reason = data.override_reason
    
    if data.manual_adjustment != 0:
        db_analysis.final_premium += data.manual_adjustment
        db_analysis.premium_delta = db_analysis.final_premium - db_analysis.base_premium
        
    case.progress_percent = 100
    case.current_stage = 5
    db.commit()
    return {"status": "success"}

@router.post("/cases/{case_id}/close")
async def close_case(case_id: str, db: Session = Depends(get_db)):
    case = db.query(Case).filter(Case.id == case_id).first()
    if not case or not case.final_analysis:
        raise HTTPException(status_code=404, detail="Case or analysis not found")
        
    if case.final_analysis.final_verdict == "Pending Review":
        raise HTTPException(status_code=400, detail="Must set a final verdict before closing.")
        
    case.status = "Closed"
    import datetime
    case.final_analysis.closed_at = datetime.datetime.utcnow()
    case.final_analysis.closed_by = "System Underwriter"
    db.commit()
    return {"status": "success"}

@router.post("/cases/{case_id}/generate-report")
async def generate_report(case_id: str, db: Session = Depends(get_db)):
    from fpdf import FPDF
    import os
    
    case = db.query(Case).filter(Case.id == case_id).first()
    if not case:
        raise HTTPException(status_code=404, detail="Case not found")
        
    pdf = FPDF()
    pdf.add_page()
    pdf.set_font("Arial", 'B', 16)
    pdf.cell(200, 10, txt="AI Underwriting Platform - Final Report", ln=True, align='C')
    
    pdf.set_font("Arial", size=12)
    pdf.cell(200, 10, txt=f"Case ID: {case.id}", ln=True)
    if case.profile_details:
        pdf.cell(200, 10, txt=f"Customer Name: {case.profile_details.full_name}", ln=True)
        
    pdf.cell(200, 10, txt=f"Final Verdict: {case.final_analysis.final_verdict if case.final_analysis else 'N/A'}", ln=True)
    pdf.cell(200, 10, txt=f"Final Premium: ${case.final_analysis.final_premium if case.final_analysis else 'N/A'}", ln=True)
    
    # Save PDF
    upload_dir = "uploads/reports"
    os.makedirs(upload_dir, exist_ok=True)
    report_path = os.path.join(upload_dir, f"report_{case_id}.pdf")
    pdf.output(report_path)
    
    if case.final_analysis:
        case.final_analysis.generated_report_path = report_path
        db.commit()
        
    from fastapi.responses import FileResponse
    return FileResponse(report_path, media_type='application/pdf', filename=f"report_{case_id}.pdf")
