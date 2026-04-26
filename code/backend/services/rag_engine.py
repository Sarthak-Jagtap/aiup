class RAGEngine:
    def __init__(self):
        pass

    def explain_risk(self, risk_level: str, enriched_data: dict) -> dict:
        """
        Mock RAG Engine simulating LLM explanation based on ML features.
        Tailored for Maharashtra context.
        """
        city = enriched_data.get('city', 'Unknown')
        flood_risk = enriched_data.get('flood_risk', 'Low')
        crime_rate = enriched_data.get('crime_rate', 1)
        prop_age = enriched_data.get('property_age', 0)
        past_claims = enriched_data.get('past_claims', 0)
        
        key_factors = []
        
        if flood_risk == 'High':
            key_factors.append(f"High flood risk zone in {city} (monsoon waterlogging vulnerability).")
        elif flood_risk == 'Medium':
            key_factors.append(f"Moderate flood risk in {city} area.")
            
        if crime_rate > 6:
            key_factors.append(f"Higher than average local crime index ({crime_rate}/10), increasing theft/vandalism risk.")
            
        if prop_age > 25:
            key_factors.append(f"Property is {prop_age} years old; potential for structural/plumbing issues.")
            
        if past_claims > 0:
            key_factors.append(f"Applicant has a history of {past_claims} past insurance claims.")
        else:
            key_factors.append("Clean claims history (No prior claims).")
            
        # Ensure we have at least 2 factors
        if len(key_factors) < 2:
            key_factors.append(f"Standard risk profile for properties in {city}, Maharashtra.")

        # Recommendations based on risk
        if risk_level == "High":
            recommendation = "Reject or apply significant premium loading (e.g., 20%+ increase) due to elevated risk factors in this region."
        elif risk_level == "Medium":
            recommendation = "Approve with standard underwriting guidelines. Consider minor loading if property age > 30 years."
        else:
            recommendation = "Approve immediately. Excellent risk profile."

        return {
            "key_factors": key_factors,
            "recommendation": recommendation
        }
