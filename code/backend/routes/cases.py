from fastapi import APIRouter, File, UploadFile, Form, HTTPException
from models.schemas import CaseCreate, CaseResponse, AnalysisResult, Decision
from services.ml_model import RiskEngine
from services.rag_engine import RAGEngine
import uuid

router = APIRouter()
risk_engine = RiskEngine()
rag_engine = RAGEngine()

# In-memory storage for mock purposes
db_cases = {}

@router.post("/cases", response_model=CaseResponse)
async def create_case(case: CaseCreate):
    case_id = str(uuid.uuid4())
    db_cases[case_id] = {
        "data": case.dict(),
        "status": "Created",
        "documents": [],
        "analysis": None,
        "decision": None
    }
    return CaseResponse(case_id=case_id, status="Created")

@router.post("/upload")
async def upload_document(case_id: str = Form(...), file: UploadFile = File(...)):
    if case_id not in db_cases:
        raise HTTPException(status_code=404, detail="Case not found")
    
    db_cases[case_id]["documents"].append(file.filename)
    return {"message": "File uploaded successfully", "filename": file.filename}

@router.post("/analyze", response_model=AnalysisResult)
async def analyze_case(case_id: str):
    if case_id not in db_cases:
        raise HTTPException(status_code=404, detail="Case not found")
    
    case_data = db_cases[case_id]["data"]
    
    # 1. ML Model (Risk & Premium)
    risk_output = risk_engine.analyze_risk(
        property_value=case_data["property_value"],
        location=case_data["location"]
    )
    
    enriched_data = risk_output.pop("enriched_data", {})
    
    # 2. RAG Engine (Explainability)
    rag_output = rag_engine.explain_risk(
        risk_level=risk_output["risk_level"],
        enriched_data=enriched_data
    )
    
    analysis_result = {**risk_output, **rag_output}
    db_cases[case_id]["analysis"] = analysis_result
    db_cases[case_id]["status"] = "Analyzed"
    
    return analysis_result

@router.get("/result/{case_id}", response_model=AnalysisResult)
async def get_result(case_id: str):
    if case_id not in db_cases or not db_cases[case_id]["analysis"]:
        raise HTTPException(status_code=404, detail="Result not found or not analyzed yet")
    
    return db_cases[case_id]["analysis"]

@router.post("/decision")
async def make_decision(decision: Decision):
    if decision.case_id not in db_cases:
        raise HTTPException(status_code=404, detail="Case not found")
    
    db_cases[decision.case_id]["decision"] = decision.dict()
    db_cases[decision.case_id]["status"] = f"Decision: {decision.action}"
    
    return {"status": "success", "message": f"Case {decision.action}"}

@router.get("/cases/list")
async def list_cases():
    return [{"case_id": k, **v} for k, v in db_cases.items()]
