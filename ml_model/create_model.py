import pandas as pd
import numpy as np
from sklearn.model_selection import train_test_split
from sklearn.ensemble import RandomForestRegressor
import joblib
import tensorflow as tf
from sklearn.preprocessing import StandardScaler
import os

# Create sample data
np.random.seed(42)
n_samples = 1000

# Generate training data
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
    'travel_frequency': np.random.choice(['Rarely', 'Sometimes', 'Often', 'Very Often'], n_samples)
}

# Create DataFrame
df = pd.DataFrame(data)

# Calculate target variable (monthly expenses)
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

# Prepare features (one-hot encoding for categorical variables)
X = pd.get_dummies(df.drop('monthly_expenses', axis=1))
y = df['monthly_expenses']

# Train model
model = RandomForestRegressor(n_estimators=100, random_state=42)
model.fit(X, y)

# Save the model
joblib.dump(model, 'expense_predictor_model.joblib')

print("Model created and saved successfully!")

# Test prediction
test_data = {
    'monthly_income': [50000],
    'food_preference': ['Vegetarian'],
    'dining_frequency': ['Sometimes'],
    'smartphone_count': [2],
    'fridge_count': [1],
    'tv_count': [1],
    'has_car': [True],
    'has_bike': [False],
    'has_scooter': [True],
    'travel_frequency': ['Often']
}

# Transform test data
test_df = pd.DataFrame(test_data)
test_X = pd.get_dummies(test_df)
test_X = test_X.reindex(columns=X.columns, fill_value=0)

# Make prediction
prediction = model.predict(test_X)
print(f"Test prediction: ₹{prediction[0]:.2f}")

# Create a temporary directory for saved model
SAVED_MODEL_PATH = "temp_saved_model"
if not os.path.exists(SAVED_MODEL_PATH):
    os.makedirs(SAVED_MODEL_PATH)

# Convert RandomForest to TFLite
class ModelWrapper(tf.Module):
    def __init__(self, model):
        super(ModelWrapper, self).__init__()
        self.model = model
    
    @tf.function(input_signature=[tf.TensorSpec(shape=[1, X.shape[1]], dtype=tf.float32)])
    def predict(self, x):
        x_numpy = tf.cast(x, tf.float32)
        prediction = tf.py_function(
            func=lambda x: self.model.predict(x.numpy()),
            inp=[x_numpy],
            Tout=tf.float32
        )
        return prediction

# Create and save TFLite model
model_wrapper = ModelWrapper(model)

# Save as SavedModel format first
saved_model_path = tf.saved_model.save(
    model_wrapper, 
    SAVED_MODEL_PATH,
    signatures={'serving_default': model_wrapper.predict}
)

# Convert to TFLite
converter = tf.lite.TFLiteConverter.from_saved_model(SAVED_MODEL_PATH)
converter.target_spec.supported_ops = [tf.lite.OpsSet.TFLITE_BUILTINS, 
                                     tf.lite.OpsSet.SELECT_TF_OPS]
converter.allow_custom_ops = True

tflite_model = converter.convert()

# Save the TFLite model
with open('expense_predictor_model.tflite', 'wb') as f:
    f.write(tflite_model)

print("Model converted and saved as TFLite successfully!")