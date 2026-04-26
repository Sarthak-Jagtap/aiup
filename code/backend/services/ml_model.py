import joblib
import pandas as pd
import numpy as np
import os
import random

class RiskEngine:
    def __init__(self):
        # Load the trained ML pipeline
        model_path = os.path.join(os.path.dirname(__file__), 'models', 'risk_model.pkl')
        if os.path.exists(model_path):
            self.model = joblib.load(model_path)
            self.model_loaded = True
        else:
            self.model_loaded = False
            print("Warning: ML model not found. Run train_model.py first.")

    def analyze_risk(self, property_value: float, location: str) -> dict:
        """
        Real ML model for Risk Analysis using the trained RandomForestRegressor.
        """
        # --- 1. Data Enrichment (Simulating External API Fetch) ---
        # Parse city from location (assume simple mapping or fallback to Pune)
        location_lower = location.lower()
        if 'mumbai' in location_lower or 'bombay' in location_lower: city = 'Mumbai'
        elif 'pune' in location_lower: city = 'Pune'
        elif 'nagpur' in location_lower: city = 'Nagpur'
        elif 'nashik' in location_lower: city = 'Nashik'
        elif 'aurangabad' in location_lower: city = 'Aurangabad'
        elif 'thane' in location_lower: city = 'Thane'
        else: city = 'Kolhapur' # Default fallback
            
        # Simulate fetching property details based on location
        loc_type = 'Urban' if city in ['Mumbai', 'Pune', 'Thane'] else 'Suburb'
        prop_age = random.randint(5, 40)
        
        # Simulate fetching crime and weather APIs
        crime_rate = random.randint(4, 9) if loc_type == 'Urban' else random.randint(2, 6)
        flood_risk = 'High' if city in ['Mumbai', 'Kolhapur'] else ('Medium' if city == 'Thane' else 'Low')
        past_claims = random.choices([0, 1, 2], weights=[0.7, 0.2, 0.1])[0]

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
            risk_score = random.randint(20, 80)
            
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
            
        # Premium Calculation (Base rate of 0.2% of value in INR)
        base_rate = 0.002
        premium_base = base_rate * risk_multiplier * property_value
        premium_min = premium_base * 0.9
        premium_max = premium_base * 1.1
        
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
            "risk_level": risk_level,
            "premium_range_min": premium_min,
            "premium_range_max": premium_max,
            "enriched_data": enriched_data
        }
