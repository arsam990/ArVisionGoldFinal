import yfinance as yf
import pandas as pd
import numpy as np
import joblib
import os

class QuantEngine:
    def __init__(self, base_path="artifacts/models"):
        self.base_path = base_path

    def analyze_market(self, timeframe="15m", model_type="lightgbm"):
        try:
            # 1. DYNAMIC FILE LOCATOR
            clean_model_type = model_type.lower().replace(" ", "")
            model_name = f"gold_{timeframe}_{clean_model_type}.joblib"
            scaler_name = f"gold_{timeframe}_scaler.joblib"
            
            model_path = os.path.join(self.base_path, model_name)
            scaler_path = os.path.join(self.base_path, scaler_name)

            if not os.path.exists(model_path):
                return {"error": f"Missing model: {model_name}"}
            if not os.path.exists(scaler_path):
                return {"error": f"Missing scaler: {scaler_name}"}

            model = joblib.load(model_path)
            scaler = joblib.load(scaler_path)

            # 2. FETCH LIVE DATA
            interval_map = {"5m": "5m", "15m": "15m", "1h": "1h", "1d": "1d"}
            period_map = {"5m": "5d", "15m": "5d", "1h": "1mo", "1d": "6mo"}
            
            interval = interval_map.get(timeframe, "15m")
            period = period_map.get(timeframe, "5d")
            
            df = yf.download("GC=F", period=period, interval=interval, progress=False)
            if isinstance(df.columns, pd.MultiIndex):
                df.columns = df.columns.get_level_values(0)

            # YFinance default 'Open', 'High' waghera deta hai. Humein sirf base columns small chahiye.
            df.rename(columns={
                'Open': 'open', 'High': 'high', 'Low': 'low', 
                'Close': 'close', 'Volume': 'volume'
            }, inplace=True)
            
            if 'volume' not in df.columns:
                df['volume'] = 0

            # 3. CALCULATE EXACT 18 FEATURES WITH EXACT CASING
            df['RSI'] = self._calculate_rsi(df['close'], 14)
            
            # MACD
            ema12 = df['close'].ewm(span=12, adjust=False).mean()
            ema26 = df['close'].ewm(span=26, adjust=False).mean()
            df['MACD'] = ema12 - ema26
            df['MACD_signal'] = df['MACD'].ewm(span=9, adjust=False).mean()
            df['MACD_hist'] = df['MACD'] - df['MACD_signal']
            
            # Bollinger Bands
            df['BB_middle'] = df['close'].rolling(window=20).mean()
            std = df['close'].rolling(window=20).std()
            df['BB_upper'] = df['BB_middle'] + 2 * std
            df['BB_lower'] = df['BB_middle'] - 2 * std
            
            # ATR
            high_low = df['high'] - df['low']
            high_close = (df['high'] - df['close'].shift()).abs()
            low_close = (df['low'] - df['close'].shift()).abs()
            tr = pd.concat([high_low, high_close, low_close], axis=1).max(axis=1)
            df['ATR'] = tr.rolling(window=14).mean()
            
            # Lags
            df['close_lag_1'] = df['close'].shift(1)
            df['close_lag_2'] = df['close'].shift(2)
            df['return_lag_1'] = df['close'].pct_change().shift(1)
            df['return_lag_2'] = df['close'].pct_change().shift(2)
            
            # Sentiment (Exact title case)
            df['Sentiment_Score'] = 0.0

            df = df.dropna()
            
            if df.empty:
                return {"error": "Not enough data to calculate indicators."}

            # EXACT ORDER AND EXACT CASING FROM YOUR LOGS
            feature_cols = [
                'open', 'high', 'low', 'close', 'volume', 'RSI', 
                'MACD', 'MACD_signal', 'MACD_hist', 'BB_middle', 
                'BB_upper', 'BB_lower', 'ATR', 'close_lag_1', 
                'close_lag_2', 'return_lag_1', 'return_lag_2', 'Sentiment_Score'
            ]
            
            live_features = df[feature_cols].tail(1)
            
            # 4. SCALE AND PREDICT
            scaled_features = scaler.transform(live_features)
            prediction = model.predict(scaled_features)

            return {
                "current_price": round(float(df['close'].iloc[-1]), 2),
                "ai_trend": "UP" if prediction[0] == 1 else "DOWN",
                "rsi": round(float(df['RSI'].iloc[-1]), 2)
            }
            
        except Exception as e:
            return {"error": f"Quant Engine Crash: {str(e)}"}

    def _calculate_rsi(self, series, period=14):
        delta = series.diff(1)
        gain = delta.where(delta > 0, 0)
        loss = -delta.where(delta < 0, 0)
        avg_gain = gain.ewm(alpha=1/period, adjust=False).mean()
        avg_loss = loss.ewm(alpha=1/period, adjust=False).mean()
        rs = avg_gain / avg_loss
        return 100 - (100 / (1 + rs))