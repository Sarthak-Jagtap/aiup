import pandas as pd
import numpy as np
from sklearn.model_selection import train_test_split
from sklearn.ensemble import RandomForestRegressor
from sklearn.preprocessing import OneHotEncoder, StandardScaler
from sklearn.compose import ColumnTransformer
from sklearn.pipeline import Pipeline
from sklearn.metrics import mean_squared_error, mean_absolute_error
import joblib
import os

def train_and_save_model():
    data_path = 'data/maharashtra_insurance_data.csv'
    if not os.path.exists(data_path):
        print(f"Error: {data_path} not found. Run generate_dataset.py first.")
        return

    df = pd.DataFrame(pd.read_csv(data_path))
    
    # Features and Target
    X = df.drop('target_risk_score', axis=1)
    y = df['target_risk_score']
    
    # Define categorical and numerical features
    categorical_features = ['city', 'location_type', 'flood_risk_zone']
    numerical_features = ['property_value_inr', 'property_age_years', 'crime_rate_index', 'past_claims_count']
    
    # Create preprocessing steps
    preprocessor = ColumnTransformer(
        transformers=[
            ('num', StandardScaler(), numerical_features),
            ('cat', OneHotEncoder(handle_unknown='ignore'), categorical_features)
        ])
    
    # Create training pipeline
    model_pipeline = Pipeline(steps=[
        ('preprocessor', preprocessor),
        ('regressor', RandomForestRegressor(n_estimators=100, random_state=42))
    ])
    
    # Train test split
    X_train, X_test, y_train, y_test = train_test_split(X, y, test_size=0.2, random_state=42)
    
    print("Training model...")
    model_pipeline.fit(X_train, y_train)
    
    # Evaluate
    y_pred = model_pipeline.predict(X_test)
    mse = mean_squared_error(y_test, y_pred)
    mae = mean_absolute_error(y_test, y_pred)
    
    print(f"Model trained successfully!")
    print(f"Mean Absolute Error: {mae:.2f}")
    print(f"Mean Squared Error: {mse:.2f}")
    
    # Save the model
    os.makedirs('services/models', exist_ok=True)
    model_path = 'services/models/risk_model.pkl'
    joblib.dump(model_pipeline, model_path)
    print(f"Model pipeline saved to {model_path}")

if __name__ == "__main__":
    train_and_save_model()
