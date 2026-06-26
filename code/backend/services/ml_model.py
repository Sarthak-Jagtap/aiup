import joblib
import pandas as pd
import numpy as np
import os
import random
from services.external_data_service import ExternalDataService

class RiskEngine:
    def __init__(self):
        # Load the trained ML pipeline
        model_path = os.path.join(os.path.dirname(__file__), '..', 'models', 'risk_model.pkl')
        if os.path.exists(model_path):
            self.model = joblib.load(model_path)
            self.model_loaded = True
        else:
            self.model_loaded = False
            print("Warning: ML model not found. Run train_model.py first.")
            
        self.external_data = ExternalDataService()

    def analyze_risk(self, property_value: float, location: str, past_claims_override: int = None) -> dict:
        """
        Real ML model for Risk Analysis using the trained RandomForestRegressor.
        """
        # --- 1. Data Enrichment (Using External APIs) ---
        city = location.split(',')[0].strip() if ',' in location else location
        
        # Fetch external data
        enriched = self.external_data.enrich_data(city)
        
        loc_type = 'Urban' if city.lower() in ['mumbai', 'pune', 'thane', 'delhi', 'bangalore', 'chennai'] else 'Suburb'
        prop_age = random.randint(5, 40)
        
        crime_rate = enriched["crime"]["crime_index"]
        flood_risk = enriched["flood"]["flood_risk_level"]
        past_claims = past_claims_override if past_claims_override is not None else random.choices([0, 1, 2], weights=[0.7, 0.2, 0.1])[0]

        # --- 2. ML Prediction ---
        if self.model_loaded:
            # Prepare dataframe for prediction
            input_df = pd.DataFrame([{
                'city': city,
                'location_type': loc_type,
                'property_value_inr': property_value,
                'property_age_years': prop_age,
                'crime_rate_index': crime_rate,
                'flood_risk_zone': flood_risk,
                'past_claims_count': past_claims
            }])
            
            risk_score_float = self.model.predict(input_df)[0]
            risk_score = int(round(risk_score_float))
        else:
            # Fallback if model missing
            base_risk = 30
            if flood_risk == 'High': base_risk += 30
            if crime_rate > 6: base_risk += 20
            risk_score = min(90, base_risk + random.randint(0, 10))
            
        # Ensure bounds
        risk_score = max(10, min(90, risk_score))

        # --- 3. Classification & Pricing ---
        if risk_score < 40:
            risk_level = "Low"
            risk_multiplier = 1.0
        elif risk_score < 70:
            risk_level = "Medium"
            risk_multiplier = 1.5
        else:
            risk_level = "High"
            risk_multiplier = 2.5
            
        # Extract Key Risk Drivers (Rule-based based on inputs)
        key_risk_drivers = []
        if flood_risk == 'High':
            key_risk_drivers.append({"factor": "Flood Risk", "impact": "High"})
        elif flood_risk == 'Medium':
            key_risk_drivers.append({"factor": "Flood Risk", "impact": "Medium"})
            
        if crime_rate > 6:
            key_risk_drivers.append({"factor": "Crime Rate", "impact": "High"})
        elif crime_rate > 3:
            key_risk_drivers.append({"factor": "Crime Rate", "impact": "Medium"})
            
        if past_claims > 0:
            key_risk_drivers.append({"factor": "Past Claims", "impact": "High"})
            
        if prop_age > 30:
            key_risk_drivers.append({"factor": "Property Age", "impact": "High"})
        elif prop_age > 15:
            key_risk_drivers.append({"factor": "Property Age", "impact": "Medium"})
            
        if not key_risk_drivers:
            key_risk_drivers.append({"factor": "General Location Profile", "impact": "Low"})
            
        # Sort by impact (High first)
        impact_order = {"High": 0, "Medium": 1, "Low": 2}
        key_risk_drivers.sort(key=lambda x: impact_order[x["impact"]])
            
        # Premium Calculation Breakdown (Base rate of 0.2% of value in INR)
        base_rate = 0.002
        base_premium = base_rate * property_value
        
        # Adjustments based on risk
        risk_adjustments = base_premium * (risk_multiplier - 1.0)
        
        # Explicit surcharge for past claims
        if past_claims > 0:
            risk_adjustments += base_premium * (0.15 * past_claims)
            
        # Simple discount logic
        discounts = 0.0
        if loc_type == 'Suburb' and risk_score < 50:
            discounts = base_premium * 0.05 # 5% discount for safe suburbs
            
        final_premium = base_premium + risk_adjustments - discounts
        
        # Save enriched data for RAG explainability
        enriched_data = {
            "city": city,
            "flood_risk": flood_risk,
            "crime_rate": crime_rate,
            "property_age": prop_age,
            "past_claims": past_claims
        }
        
        return {
            "risk_score": risk_score,
            "risk_category": risk_level, # Renamed to match DB schema
            "key_risk_drivers": key_risk_drivers,
            "premium_details": {
                "base_premium": base_premium,
                "risk_adjustments": risk_adjustments,
                "discounts": discounts,
                "final_premium": final_premium
            },
            "enriched_data": enriched_data
        }
