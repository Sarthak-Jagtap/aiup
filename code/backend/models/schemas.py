from pydantic import BaseModel
from typing import List, Optional

class CaseCreate(BaseModel):
    name: str
    property_value: float
    location: str
    
class CaseResponse(BaseModel):
    case_id: str
    status: str

class AnalysisResult(BaseModel):
    risk_level: str
    risk_score: int
    premium_range_min: float
    premium_range_max: float
    key_factors: List[str]
    recommendation: str
    
class Decision(BaseModel):
    case_id: str
    action: str # "Approve", "Reject", "Load"
    notes: Optional[str] = None
