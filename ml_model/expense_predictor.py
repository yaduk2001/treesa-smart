import pandas as pd
import numpy as np
from sklearn.model_selection import train_test_split
from sklearn.preprocessing import StandardScaler
from sklearn.ensemble import RandomForestRegressor
import joblib

# Create sample data (you should replace this with real data)
np.random.seed(42)
n_samples = 1000

data = {
    'monthly_income': np.random.uniform(30000, 200000, n_samples),
    'food_preference': np.random.choice(['Vegetarian', 'Non-Vegetarian', 'Vegan'], n_samples),
    'dining_frequency': np.random.choice(['Rarely', 'Sometimes', 'Often', 'Very Often'], n_samples),
    'smartphone_count': np.random.randint(0, 5, n_samples),
    'fridge_count': np.random.randint(0, 3, n_samples),
    'tv_count': np.random.randint(0, 4, n_samples),
    'has_car': np.random.choice([0, 1], n_samples),
    'has_bike': np.random.choice([0, 1], n_samples),
    'has_scooter': np.random.choice([0, 1], n_samples),
    'travel_frequency': np.random.choice(['Rarely', 'Sometimes', 'Often', 'Very Often'], n_samples),
}

# Create target variable (monthly expenses) based on features
df = pd.DataFrame(data)
df['monthly_expenses'] = (
    df['monthly_income'] * 0.3 +  # Base expense
    (df['dining_frequency'].map({'Rarely': 0.1, 'Sometimes': 0.2, 'Often': 0.3, 'Very Often': 0.4}) * df['monthly_income']) +
    (df['smartphone_count'] * 2000) +
    (df['fridge_count'] * 1000) +
    (df['tv_count'] * 1500) +
    (df['has_car'] * 8000) +
    (df['has_bike'] * 2000) +
    (df['has_scooter'] * 3000) +
    (df['travel_frequency'].map({'Rarely': 2000, 'Sometimes': 5000, 'Often': 8000, 'Very Often': 12000}))
)

# Prepare features
X = pd.get_dummies(df.drop('monthly_expenses', axis=1))
y = df['monthly_expenses']

# Train the model
model = RandomForestRegressor(n_estimators=100, random_state=42)
model.fit(X, y)

# Save the model
joblib.dump(model, 'assets/ml_model/expense_predictor_model.joblib')

print("Model saved successfully!")