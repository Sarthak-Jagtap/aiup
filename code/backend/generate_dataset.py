import pandas as pd
import numpy as np
import os

def generate_maharashtra_insurance_data(num_records=5000):
    np.random.seed(42)
    
    cities = ['Mumbai', 'Pune', 'Nagpur', 'Nashik', 'Aurangabad', 'Thane', 'Kolhapur']
    location_types = ['Urban', 'Suburb', 'Rural']
    flood_zones = ['Low', 'Medium', 'High']
    
    data = []
    
    for _ in range(num_records):
        city = np.random.choice(cities)
        
        # Property value in INR (e.g., 20 Lakhs to 5 Crores)
        if city in ['Mumbai', 'Thane', 'Pune']:
            # More expensive
            prop_value = np.random.randint(50_000_00, 500_000_00)
            loc_type = np.random.choice(location_types, p=[0.7, 0.2, 0.1])
        else:
            prop_value = np.random.randint(20_000_00, 150_000_00)
            loc_type = np.random.choice(location_types, p=[0.4, 0.4, 0.2])
            
        prop_age = np.random.randint(0, 50)
        
        # Crime rate 1-10 (higher in urban areas)
        if loc_type == 'Urban':
            crime_rate = np.random.randint(4, 11)
        else:
            crime_rate = np.random.randint(1, 6)
            
        # Flood risk (higher in coastal/heavy rain areas)
        if city in ['Mumbai', 'Thane', 'Kolhapur']:
            flood_risk = np.random.choice(flood_zones, p=[0.2, 0.4, 0.4])
        else:
            flood_risk = np.random.choice(flood_zones, p=[0.7, 0.2, 0.1])
            
        past_claims = np.random.choice([0, 1, 2, 3], p=[0.6, 0.25, 0.1, 0.05])
        
        # Base risk calculation to give the model a pattern to learn
        risk = 10
        
        if crime_rate > 7: risk += 15
        elif crime_rate > 4: risk += 5
        
        if flood_risk == 'High': risk += 25
        elif flood_risk == 'Medium': risk += 10
        
        if prop_age > 30: risk += 10
        
        if past_claims == 1: risk += 15
        elif past_claims > 1: risk += 25
        
        # Add some noise
        risk += np.random.randint(-5, 5)
        
        # Bound between 10 and 90
        risk = max(10, min(90, risk))
        
        data.append({
            'city': city,
            'location_type': loc_type,
            'property_value_inr': prop_value,
            'property_age_years': prop_age,
            'crime_rate_index': crime_rate,
            'flood_risk_zone': flood_risk,
            'past_claims_count': past_claims,
            'target_risk_score': risk
        })
        
    df = pd.DataFrame(data)
    
    os.makedirs('data', exist_ok=True)
    file_path = 'data/maharashtra_insurance_data.csv'
    df.to_csv(file_path, index=False)
    print(f"Dataset generated successfully at {file_path}")

if __name__ == "__main__":
    generate_maharashtra_insurance_data(5000)
