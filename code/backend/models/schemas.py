from pydantic import BaseModel, Field
from typing import List, Optional, Dict, Any
from datetime import datetime

# Key Drivers structure
class KeyRiskDriver(BaseModel):
    factor: str
    impact: str # "High", "Medium", "Low"

class RiskAssessmentSchema(BaseModel):
    risk_score: int
    risk_category: str
    key_risk_drivers: List[KeyRiskDriver]

    class Config:
        from_attributes = True

class PremiumDetailsSchema(BaseModel):
    base_premium: float
    risk_adjustments: float
    discounts: float
    final_premium: float

    class Config:
        from_attributes = True

class OverrideSchema(BaseModel):
    human_adjusted_premium: float
    override_reason: str
    notes: Optional[str] = None
    created_at: datetime

    class Config:
        from_attributes = True

class ProfileDetailsSchema(BaseModel):
    full_name: Optional[str] = None
    dob: Optional[str] = None
    gender: Optional[str] = None
    phone_number: Optional[str] = None
    email: Optional[str] = None
    id_type: Optional[str] = None
    id_number: Optional[str] = None
    address_line_1: Optional[str] = None
    address_line_2: Optional[str] = None
    city: Optional[str] = None
    state: Optional[str] = None
    pincode: Optional[str] = None
    profile_doc_url: Optional[str] = None
    address_doc_url: Optional[str] = None

    class Config:
        from_attributes = True

class PropertyDetailsSchema(BaseModel):
    property_type: Optional[str] = None
    property_use: Optional[str] = None
    property_value: Optional[float] = None
    sum_insured: Optional[float] = None
    address_line_1: Optional[str] = None
    address_line_2: Optional[str] = None
    city: Optional[str] = None
    state: Optional[str] = None
    country: Optional[str] = None
    pincode: Optional[str] = None
    year_built: Optional[int] = None
    square_footage: Optional[float] = None
    number_of_floors: Optional[int] = None
    floor_number: Optional[int] = None
    construction_type: Optional[str] = None
    roof_type: Optional[str] = None
    occupancy_status: Optional[str] = None
    ownership_type: Optional[str] = None
    fire_safety_available: Optional[bool] = False
    smoke_detectors: Optional[bool] = False
    cctv_available: Optional[bool] = False
    security_guard: Optional[bool] = False
    sprinkler_system: Optional[bool] = False

    class Config:
        from_attributes = True

class ClaimDetailsSchema(BaseModel):
    claim_number: Optional[int] = None
    claim_date: Optional[str] = None
    claim_amount: Optional[float] = None
    claim_reason: Optional[str] = None
    claim_description: Optional[str] = None
    claim_status: Optional[str] = None

    class Config:
        from_attributes = True

class HistoryDetailsSchema(BaseModel):
    has_previous_claims: bool = False
    total_claims: int = 0
    total_claim_amount: float = 0.0
    claims: List[ClaimDetailsSchema] = []

    class Config:
        from_attributes = True

class InspectionMediaSchema(BaseModel):
    media_id: Optional[int] = None
    media_type: Optional[str] = None
    category: Optional[str] = None
    file_path: Optional[str] = None
    description: Optional[str] = None
    upload_time: Optional[datetime] = None

    class Config:
        from_attributes = True

class InspectionDetailsSchema(BaseModel):
    inspection_date: Optional[str] = None
    inspector_name: Optional[str] = None
    inspection_type: Optional[str] = None
    inspection_status: Optional[str] = "Pending"
    overall_property_condition: Optional[str] = None
    wall_condition: Optional[str] = None
    roof_condition: Optional[str] = None
    electrical_condition: Optional[str] = None
    plumbing_condition: Optional[str] = None
    fire_hazard_detected: Optional[bool] = False
    water_leakage_detected: Optional[bool] = False
    illegal_modifications: Optional[bool] = False
    structural_damage_detected: Optional[bool] = False
    high_risk_material_detected: Optional[bool] = False
    fire_safety_verified: Optional[bool] = False
    cctv_verified: Optional[bool] = False
    smoke_detector_verified: Optional[bool] = False
    security_verified: Optional[bool] = False
    inspection_summary: Optional[str] = None
    risk_observations: Optional[str] = None
    recommended_action: Optional[str] = None
    media: List[InspectionMediaSchema] = []

    class Config:
        from_attributes = True

class FinalUnderwritingAnalysisSchema(BaseModel):
    final_risk_score: Optional[int] = None
    risk_category: Optional[str] = None
    approval_probability: Optional[float] = None
    fraud_probability: Optional[float] = None
    base_premium: Optional[float] = None
    claims_adjusted_premium: Optional[float] = None
    inspection_adjusted_premium: Optional[float] = None
    final_premium: Optional[float] = None
    premium_delta: Optional[float] = None
    final_verdict: Optional[str] = None
    underwriter_notes: Optional[str] = None
    manual_adjustment: Optional[float] = None
    override_reason: Optional[str] = None
    generated_report_path: Optional[str] = None
    closed_at: Optional[datetime] = None
    closed_by: Optional[str] = None

    class Config:
        from_attributes = True

# Case Create
class CaseCreate(BaseModel):
    property_value: Optional[float] = None
    location: Optional[str] = None
    profile_details: Optional[ProfileDetailsSchema] = None

# Case Response
class CaseResponse(BaseModel):
    id: str
    property_value: Optional[float] = None
    location: Optional[str] = None
    status: str
    progress_percent: int
    current_stage: int
    created_at: datetime
    updated_at: datetime
    
    profile_details: Optional[ProfileDetailsSchema] = None
    property_details: Optional[PropertyDetailsSchema] = None
    history_details: Optional[HistoryDetailsSchema] = None
    risk_assessment: Optional[RiskAssessmentSchema] = None
    premium_details: Optional[PremiumDetailsSchema] = None
    override: Optional[OverrideSchema] = None
    inspection_details: Optional[InspectionDetailsSchema] = None
    final_analysis: Optional[FinalUnderwritingAnalysisSchema] = None

    class Config:
        from_attributes = True

# Human Override Input
class OverrideInput(BaseModel):
    human_adjusted_premium: float = Field(gt=0)
    override_reason: str
    notes: Optional[str] = None
