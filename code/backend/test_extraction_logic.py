import re

extracted_text = """Ieee Date; 04/04/2019

Government of India &

om:

ards STS GeTATE areas Para, Reinet te, aret wer was, Se,
Sarthak Appasaheb Jagtap 1S Tt, 4
= fafti/DOB: 22/10/2003
wy MALE 3 Address:
3 sarthak niwas, lingali road, near sarswati
|S sadan, Daund, Pune,

‘3 Maharashtra - 413801

  
 

_ 9455 9725 7252 9455 9725 7252
2 VID : 9197 1490 4810 9289

Ge 1047) |S helpeuiaaigouin | Ep wwmuidai.govin"""

data = {"name": "", "dob": "", "address": ""}

# DOB
dob_match = re.search(r'(?i)(?:dob|birth|year)[\s\w/:-]*?(\d{2}[/-]\d{2}[/-]\d{4}|\d{4})', extracted_text)
if dob_match:
    data["dob"] = dob_match.group(1).replace('-', '/')

# Address
address_match = re.search(r'(?i)(?:address|add|addr)[\s:]+(.*?)\b(\d{6})\b', extracted_text, re.DOTALL)
if address_match:
    addr_text = address_match.group(1).strip()
    addr_text = re.sub(r'[^a-zA-Z0-9\s,\.-]', '', addr_text)
    data["address"] = (re.sub(r'\s+', ' ', addr_text) + " " + address_match.group(2)).strip()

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

print(data)
