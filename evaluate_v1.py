import pandas as pd
import numpy as np
import yfinance as yf
import joblib
from sklearn.metrics import confusion_matrix, accuracy_score, precision_score, classification_report
import warnings

# Sklearn version warnings ko chupane ke liye
warnings.filterwarnings('ignore')

def calculate_rsi(series, period=14):
    delta = series.diff(1)
    gain = delta.where(delta > 0, 0)
    loss = -delta.where(delta < 0, 0)
    avg_gain = gain.ewm(alpha=1/period, adjust=False).mean()
    avg_loss = loss.ewm(alpha=1/period, adjust=False).mean()
    rs = avg_gain / avg_loss
    return 100 - (100 / (1 + rs))

print("Downloading Historical Gold Data for V1 Backtesting...")
df = yf.download("GC=F", period="2y", interval="1d", progress=False)

if isinstance(df.columns, pd.MultiIndex):
    df.columns = df.columns.get_level_values(0)

# 1. Raw Prices (Yfinance capital letters mein hi deta hai)
# Open, High, Low, Close, Volume automatically mojood hain

# 2. RSI
df['RSI'] = calculate_rsi(df['Close'], 14)

# 3. MACD Family
k = df['Close'].ewm(span=12, adjust=False).mean()
d = df['Close'].ewm(span=26, adjust=False).mean()
df['MACD'] = k - d
# Yahan 'MACD_signal' likha hai kyunke V1 array mein 's' small tha
df['MACD_signal'] = df['MACD'].ewm(span=9, adjust=False).mean()
df['MACD_hist'] = df['MACD'] - df['MACD_signal']

# 4. Bollinger Bands Family
df['BB_middle'] = df['Close'].rolling(window=20).mean()
std = df['Close'].rolling(window=20).std()
df['BB_upper'] = df['BB_middle'] + (2 * std)
df['BB_lower'] = df['BB_middle'] - (2 * std)

# 5. ATR (Average True Range)
high_low = df['High'] - df['Low']
high_close = np.abs(df['High'] - df['Close'].shift())
low_close = np.abs(df['Low'] - df['Close'].shift())
ranges = pd.concat([high_low, high_close, low_close], axis=1)
true_range = np.max(ranges, axis=1)
df['ATR'] = true_range.rolling(14).mean()

# 6. Target Variable
df['Actual_Target'] = np.where(df['Close'].shift(-1) > df['Close'], 1, 0)

# Khali (NaN) rows hata do
df.dropna(inplace=True)

# 7. Exact Feature List from V1
features = ['Open', 'High', 'Low', 'Close', 'Volume', 'RSI', 'MACD', 'MACD_signal', 'MACD_hist', 'BB_upper', 'BB_middle', 'BB_lower', 'ATR']
X = df[features]
y_true = df['Actual_Target']

try:
    # Tumhare purane v1 model ka exact path
    model = joblib.load("artifacts/models/gold_price_predictor.joblib")
    y_pred = model.predict(X)
    
    print("\n" + "="*40)
    print("V1 (RANDOM FOREST) BACKTESTING RESULTS")
    print("="*40)
    
    acc = accuracy_score(y_true, y_pred)
    prec = precision_score(y_true, y_pred, zero_division=0)
    cm = confusion_matrix(y_true, y_pred)
    
    print(f"Total Trading Days Tested: {len(y_true)}")
    print(f"Model Accuracy:  {acc * 100:.2f}%")
    print(f"Model Precision: {prec * 100:.2f}%")
    
    print("\n--- CONFUSION MATRIX ---")
    print(f"True Negatives (TN): {cm[0][0]}  |  False Positives (FP): {cm[0][1]}")
    print(f"False Negatives (FN): {cm[1][0]} |  True Positives (TP):  {cm[1][1]}")

except Exception as e:
    print(f"Error loading model: {e}")