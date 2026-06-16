from sqlalchemy import Column, Integer, String, Float, DateTime, ForeignKey, JSON, Boolean
from sqlalchemy.orm import relationship
import datetime
from .database import Base

class Case(Base):
    __tablename__ = "cases"

    id = Column(String, primary_key=True, index=True)
    property_value = Column(Float, nullable=True) # Optional initially
    location = Column(String, nullable=True)      # Optional initially
    status = Column(String, default="Pending") # Pending, In Review, Completed
    progress_percent = Column(Integer, default=20)
    current_stage = Column(Integer, default=1)
    created_at = Column(DateTime, default=datetime.datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.datetime.utcnow, onupdate=datetime.datetime.utcnow)

    profile_details = relationship("ProfileDetails", back_populates="case", uselist=False, cascade="all, delete-orphan")
    risk_assessment = relationship("RiskAssessment", back_populates="case", uselist=False, cascade="all, delete-orphan")
    premium_details = relationship("PremiumDetails", back_populates="case", uselist=False, cascade="all, delete-orphan")
    override = relationship("Override", back_populates="case", uselist=False, cascade="all, delete-orphan")
    property_details = relationship("PropertyDetails", back_populates="case", uselist=False, cascade="all, delete-orphan")
    history_details = relationship("HistoryDetails", back_populates="case", uselist=False, cascade="all, delete-orphan")
    inspection_details = relationship("InspectionDetails", back_populates="case", uselist=False, cascade="all, delete-orphan")
    final_analysis = relationship("FinalUnderwritingAnalysis", back_populates="case", uselist=False, cascade="all, delete-orphan")

class ProfileDetails(Base):
    __tablename__ = "profile_details"

    id = Column(Integer, primary_key=True, index=True)
    case_id = Column(String, ForeignKey("cases.id"))
    
    # Personal Details
    full_name = Column(String, nullable=True)
    dob = Column(String, nullable=True)
    gender = Column(String, nullable=True)
    phone_number = Column(String, nullable=True)
    email = Column(String, nullable=True)
    
    # Identity Details
    id_type = Column(String, nullable=True)
    id_number = Column(String, nullable=True)
    
    # Address Details
    address_line_1 = Column(String, nullable=True)
    address_line_2 = Column(String, nullable=True)
    city = Column(String, nullable=True)
    state = Column(String, nullable=True)
    pincode = Column(String, nullable=True)

    # File References
    profile_doc_url = Column(String, nullable=True)
    address_doc_url = Column(String, nullable=True)

    case = relationship("Case", back_populates="profile_details")


class PropertyDetails(Base):
    __tablename__ = "property_details"

    id = Column(Integer, primary_key=True, index=True)
    case_id = Column(String, ForeignKey("cases.id"))
    
    # Basic Info
    property_type = Column(String, nullable=True)
    property_use = Column(String, nullable=True)
    property_value = Column(Float, nullable=True)
    sum_insured = Column(Float, nullable=True)
    
    # Address
    address_line_1 = Column(String, nullable=True)
    address_line_2 = Column(String, nullable=True)
    city = Column(String, nullable=True)
    state = Column(String, nullable=True)
    country = Column(String, nullable=True)
    pincode = Column(String, nullable=True)
    
    # Structural Details
    year_built = Column(Integer, nullable=True)
    square_footage = Column(Float, nullable=True)
    number_of_floors = Column(Integer, nullable=True)
    floor_number = Column(Integer, nullable=True)
    construction_type = Column(String, nullable=True)
    roof_type = Column(String, nullable=True)
    
    # Occupancy
    occupancy_status = Column(String, nullable=True)
    ownership_type = Column(String, nullable=True)
    
    # Safety Features
    fire_safety_available = Column(Boolean, default=False)
    smoke_detectors = Column(Boolean, default=False)
    cctv_available = Column(Boolean, default=False)
    security_guard = Column(Boolean, default=False)
    sprinkler_system = Column(Boolean, default=False)

    case = relationship("Case", back_populates="property_details")


class RiskAssessment(Base):
    __tablename__ = "risk_assessments"

    id = Column(Integer, primary_key=True, index=True)
    case_id = Column(String, ForeignKey("cases.id"))
    risk_score = Column(Integer)
    risk_category = Column(String) # Low, Medium, High
    key_risk_drivers = Column(JSON) # e.g. [{"factor": "Flood Risk", "impact": "High"}]

    case = relationship("Case", back_populates="risk_assessment")

class PremiumDetails(Base):
    __tablename__ = "premium_details"

    id = Column(Integer, primary_key=True, index=True)
    case_id = Column(String, ForeignKey("cases.id"))
    base_premium = Column(Float)
    risk_adjustments = Column(Float)
    discounts = Column(Float)
    final_premium = Column(Float)

    case = relationship("Case", back_populates="premium_details")

class Override(Base):
    __tablename__ = "overrides"

    id = Column(Integer, primary_key=True, index=True)
    case_id = Column(String, ForeignKey("cases.id"))
    human_adjusted_premium = Column(Float)
    override_reason = Column(String)
    notes = Column(String)
    created_at = Column(DateTime, default=datetime.datetime.utcnow)

    case = relationship("Case", back_populates="override")

class HistoryDetails(Base):
    __tablename__ = "history_details"

    history_id = Column(Integer, primary_key=True, index=True)
    case_id = Column(String, ForeignKey("cases.id"))
    has_previous_claims = Column(Boolean, default=False)
    total_claims = Column(Integer, default=0)
    total_claim_amount = Column(Float, default=0.0)

    case = relationship("Case", back_populates="history_details")
    claims = relationship("ClaimDetails", back_populates="history", cascade="all, delete-orphan")

class ClaimDetails(Base):
    __tablename__ = "claim_details"

    claim_id = Column(Integer, primary_key=True, index=True)
    history_id = Column(Integer, ForeignKey("history_details.history_id"))
    claim_number = Column(Integer)
    claim_date = Column(String, nullable=True)
    claim_amount = Column(Float, nullable=True)
    claim_reason = Column(String, nullable=True)
    claim_description = Column(String, nullable=True)
    claim_status = Column(String, nullable=True)

    history = relationship("HistoryDetails", back_populates="claims")

class FinalUnderwritingAnalysis(Base):
    __tablename__ = "final_underwriting_analysis"

    id = Column(Integer, primary_key=True, index=True)
    case_id = Column(String, ForeignKey("cases.id"))
    final_risk_score = Column(Integer)
    risk_category = Column(String)
    approval_probability = Column(Float)
    fraud_probability = Column(Float)
    base_premium = Column(Float)
    claims_adjusted_premium = Column(Float)
    inspection_adjusted_premium = Column(Float)
    final_premium = Column(Float)
    premium_delta = Column(Float)
    final_verdict = Column(String)
    underwriter_notes = Column(String)
    manual_adjustment = Column(Float)
    override_reason = Column(String)
    generated_report_path = Column(String)
    closed_at = Column(DateTime)
    closed_by = Column(String)

    case = relationship("Case", back_populates="final_analysis")

class InspectionDetails(Base):
    __tablename__ = "inspection_details"

    inspection_id = Column(Integer, primary_key=True, index=True)
    case_id = Column(String, ForeignKey("cases.id"))
    
    # Section 1
    inspection_date = Column(String, nullable=True)
    inspector_name = Column(String, nullable=True)
    inspection_type = Column(String, nullable=True)
    inspection_status = Column(String, default="Pending")
    
    # Section 2
    overall_property_condition = Column(String, nullable=True)
    wall_condition = Column(String, nullable=True)
    roof_condition = Column(String, nullable=True)
    electrical_condition = Column(String, nullable=True)
    plumbing_condition = Column(String, nullable=True)
    
    # Section 3
    fire_hazard_detected = Column(Boolean, default=False)
    water_leakage_detected = Column(Boolean, default=False)
    illegal_modifications = Column(Boolean, default=False)
    structural_damage_detected = Column(Boolean, default=False)
    high_risk_material_detected = Column(Boolean, default=False)
    
    # Section 4
    fire_safety_verified = Column(Boolean, default=False)
    cctv_verified = Column(Boolean, default=False)
    smoke_detector_verified = Column(Boolean, default=False)
    security_verified = Column(Boolean, default=False)
    
    # Section 6
    inspection_summary = Column(String, nullable=True)
    risk_observations = Column(String, nullable=True)
    recommended_action = Column(String, nullable=True)

    case = relationship("Case", back_populates="inspection_details")
    media = relationship("InspectionMedia", back_populates="inspection", cascade="all, delete-orphan")

class InspectionMedia(Base):
    __tablename__ = "inspection_media"

    media_id = Column(Integer, primary_key=True, index=True)
    inspection_id = Column(Integer, ForeignKey("inspection_details.inspection_id"))
    media_type = Column(String, nullable=True)
    category = Column(String, nullable=True)
    file_path = Column(String, nullable=True)
    description = Column(String, nullable=True)
    upload_time = Column(DateTime, default=datetime.datetime.utcnow)

    inspection = relationship("InspectionDetails", back_populates="media")
