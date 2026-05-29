import pandas as pd
import numpy as np
import yfinance as yf
import joblib
from sklearn.metrics import confusion_matrix, accuracy_score, precision_score, classification_report

# 1. Tumhara RSI Function (Same as app.py)
def calculate_rsi(series, period=14):
    delta = series.diff(1)
    gain = delta.where(delta > 0, 0)
    loss = -delta.where(delta < 0, 0)
    avg_gain = gain.ewm(alpha=1/period, adjust=False).mean()
    avg_loss = loss.ewm(alpha=1/period, adjust=False).mean()
    rs = avg_gain / avg_loss
    return 100 - (100 / (1 + rs))

print("Downloading Historical Gold Data for Backtesting...")
# Pichle 2 saal ka data utha rahe hain backtesting ke liye
df = yf.download("GC=F", period="2y", interval="1d", progress=False)

if isinstance(df.columns, pd.MultiIndex):
    df.columns = df.columns.get_level_values(0)

# 2. Features Calculate Karo (Same as app.py)
close = df['Close']
df['RSI'] = calculate_rsi(close, 14)
df['SMA_50'] = close.rolling(window=50).mean()
df['EMA_20'] = close.ewm(span=20, adjust=False).mean()

k = close.ewm(span=12, adjust=False).mean()
d = close.ewm(span=26, adjust=False).mean()
df['MACD'] = k - d
df['MACD_SIGNAL'] = df['MACD'].ewm(span=9, adjust=False).mean()

ma = close.rolling(window=20).mean()
std = close.rolling(window=20).std()
df['BB_UPPER'] = ma + (2 * std)
df['BB_LOWER'] = ma - (2 * std)

for i in range(1, 6):
    df[f'Return_Lag_{i}'] = df['Close'].pct_change(i)

# 3. Target Variable Banao (Asal mein agle din market kahan gayi?)
# Agar kal ki price aaj ki price se zyada thi, toh Target = 1 (UP), warna 0 (DOWN)
df['Actual_Target'] = np.where(df['Close'].shift(-1) > df['Close'], 1, 0)

# Khali (NaN) rows ko hata do jo indicator calculations ki wajah se aayin
df.dropna(inplace=True)

# 4. Model Load Karo Aur Predictions Lo
features = ['RSI', 'SMA_50', 'EMA_20', 'MACD', 'MACD_SIGNAL', 'BB_UPPER', 'BB_LOWER', 'Return_Lag_1', 'Return_Lag_2', 'Return_Lag_3', 'Return_Lag_4', 'Return_Lag_5']
X = df[features]
y_true = df['Actual_Target']

try:
    model = joblib.load("artifacts/models/gold_price_predictor_v2.joblib")
    y_pred = model.predict(X)
    
    # 5. Results Print Karo
    print("\n" + "="*40)
    print("BACKTESTING & VALIDATION RESULTS")
    print("="*40)
    
    acc = accuracy_score(y_true, y_pred)
    prec = precision_score(y_true, y_pred)
    cm = confusion_matrix(y_true, y_pred)
    
    print(f"Total Trading Days Tested: {len(y_true)}")
    print(f"Model Accuracy:  {acc * 100:.2f}%")
    print(f"Model Precision: {prec * 100:.2f}%")
    
    print("\n--- CONFUSION MATRIX ---")
    print(f"True Negatives (TN): {cm[0][0]}  |  False Positives (FP): {cm[0][1]}")
    print(f"False Negatives (FN): {cm[1][0]} |  True Positives (TP):  {cm[1][1]}")
    
    print("\n--- DETAILED REPORT ---")
    print(classification_report(y_true, y_pred, target_names=["DOWN (0)", "UP (1)"]))

except Exception as e:
    print(f"Error loading model: {e}")