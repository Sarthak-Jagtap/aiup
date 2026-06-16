import os
import requests
from pathlib import Path

# Load mock datasets
BASE_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = BASE_DIR / "data"

# Crime Data Mock (Dataset based)
CRIME_DATA = {
    "mumbai": {"crime_index": 7.5, "crime_level": "High"},
    "pune": {"crime_index": 4.5, "crime_level": "Medium"},
    "delhi": {"crime_index": 8.0, "crime_level": "High"},
    "bangalore": {"crime_index": 5.0, "crime_level": "Medium"},
    "chennai": {"crime_index": 4.0, "crime_level": "Medium"},
}

# Flood History Mock
FLOOD_HISTORY = {
    "mumbai": {"history_level": "High", "base_score": 8},
    "pune": {"history_level": "Low", "base_score": 2},
    "delhi": {"history_level": "Medium", "base_score": 5},
    "chennai": {"history_level": "High", "base_score": 9},
}

class ExternalDataService:
    def __init__(self):
        # self.weather_api_key = os.getenv("OPENWEATHER_API_KEY", "REMOVED")
        self.weather_api_key = os.getenv("OPENWEATHER_API_KEY","")

    def get_weather_data(self, city: str) -> dict:
        """Fetch weather data from OpenWeatherMap or use simulated data if no key."""
        city_lower = city.lower()
        if not self.weather_api_key:
            # Simulated fallback for testing
            return {
                "temperature": 30.0,
                "humidity": 80,
                "rainfall_mm": 150 if city_lower in ["mumbai", "chennai"] else 20,
                "status": "Simulated"
            }
            
        try:
            url = f"https://api.openweathermap.org/data/2.5/weather?q={city}&appid={self.weather_api_key}&units=metric"
            response = requests.get(url, timeout=5)
            if response.status_code == 200:
                data = response.json()
                # Extract rain in last 1h if available
                rain_1h = data.get("rain", {}).get("1h", 0)
                return {
                    "temperature": data["main"]["temp"],
                    "humidity": data["main"]["humidity"],
                    "rainfall_mm": rain_1h,
                    "status": "Real"
                }
        except Exception as e:
            pass
            
        # Fallback on error
        return {
            "temperature": 25.0,
            "humidity": 50,
            "rainfall_mm": 0,
            "status": "Error-Fallback"
        }

    def get_crime_rate(self, city: str) -> dict:
        city_lower = city.lower()
        return CRIME_DATA.get(city_lower, {"crime_index": 5.0, "crime_level": "Medium"})

    def get_flood_risk(self, city: str, weather_data: dict) -> dict:
        city_lower = city.lower()
        history = FLOOD_HISTORY.get(city_lower, {"history_level": "Medium", "base_score": 5})
        
        # Derive risk: History + Current Weather (Rainfall)
        current_rain = weather_data.get("rainfall_mm", 0)
        
        risk_score = history["base_score"]
        if current_rain > 50:
            risk_score += 3
        elif current_rain > 10:
            risk_score += 1
            
        if risk_score >= 8:
            risk_level = "High"
        elif risk_score >= 5:
            risk_level = "Medium"
        else:
            risk_level = "Low"
            
        return {
            "flood_risk_score": min(10, risk_score),
            "flood_risk_level": risk_level
        }
        
    def enrich_data(self, city: str) -> dict:
        weather = self.get_weather_data(city)
        crime = self.get_crime_rate(city)
        flood = self.get_flood_risk(city, weather)
        
        return {
            "weather": weather,
            "crime": crime,
            "flood": flood
        }
