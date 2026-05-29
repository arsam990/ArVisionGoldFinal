import io
import os
from datetime import datetime
from fastapi import FastAPI, File, UploadFile, Depends, HTTPException, status, Form
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session
from passlib.context import CryptContext
import requests
import pandas as pd
import yfinance as yf
from PIL import Image
from ultralytics import YOLO
import cv2
import numpy as np
from PIL import Image, ImageOps

# Import Quant Engine (Make sure quant_engine.py exists in your directory)
from quant_engine import QuantEngine

# Import Database tools
from database import engine, Base, get_db, User, Prediction     

# Automatic Local SQLite Table Creation/Sync
Base.metadata.create_all(bind=engine)

app = FastAPI(title="Vision Gold API", version="2.0")

# Security Layer: Password Hashing Configuration
pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")

# The Ultimate CORS Bypass for Local Development
app.add_middleware(
    CORSMiddleware,
    allow_origin_regex=".*",
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Initialize Quant Engine
quant = QuantEngine()

# --- 🧠 DUAL-VISION AI INITIALIZATION ---
MACRO_MODEL_PATH = "vision_models/macro_vision_PRO.pt"
MICRO_MODEL_PATH = "vision_models/micro_vision_PRO.pt"

print("Loading AI Vision Models... This might take a few seconds.")
# Models global scope mein load hote hain taake har request par reload na hon (Fast Performance)
macro_model = YOLO(MACRO_MODEL_PATH) if os.path.exists(MACRO_MODEL_PATH) else None
micro_model = YOLO(MICRO_MODEL_PATH) if os.path.exists(MICRO_MODEL_PATH) else None

if not macro_model or not micro_model:
    print("🚨 WARNING: YOLO models not found! Please ensure 'macro_vision.pt' and 'micro_vision.pt' are inside a 'models/' folder.")


# --- DATABASE AUTH ENDPOINTS ---

@app.post("/api/register", status_code=status.HTTP_201_CREATED)
async def register_user(payload: dict, db: Session = Depends(get_db)):
    email = payload.get("email")
    password = payload.get("password", "")[:72]
    
    if not email or not password:
        raise HTTPException(status_code=400, detail="Email and password are required")
        
    existing_user = db.query(User).filter(User.email == email).first()
    if existing_user:
        raise HTTPException(status_code=400, detail="This email is already registered")
    
    hashed_password = pwd_context.hash(password)
    new_user = User(email=email, hashed_password=hashed_password)
    db.add(new_user)
    db.commit()
    db.refresh(new_user)
    
    return {"status": "success", "message": "User registered successfully", "user_id": new_user.id}


@app.post("/api/login")
async def login_user(payload: dict, db: Session = Depends(get_db)):
    email = payload.get("email")
    password = payload.get("password", "")[:72]
    
    if not email or not password:
        raise HTTPException(status_code=400, detail="Email and password are required")
        
    user = db.query(User).filter(User.email == email).first()
    if not user:
        raise HTTPException(status_code=400, detail="Invalid email or password")
    
    if not pwd_context.verify(password, user.hashed_password):
        raise HTTPException(status_code=400, detail="Invalid email or password")
        
    return {
        "status": "success",
        "message": "Login successful",
        "user": {
            "id": user.id,
            "email": user.email
        }
    }


@app.get("/api/profile/{user_id}")
async def get_profile_data(user_id: int, db: Session = Depends(get_db)):
    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
        
    pred_count = db.query(Prediction).filter(Prediction.user_id == user_id).count()
    history_records = db.query(Prediction).filter(Prediction.user_id == user_id).order_by(Prediction.timestamp.desc()).all()
    
    history_list = [
        {
            "id": p.id,
            "verdict": p.verdict,
            "date": p.timestamp.strftime("%Y-%m-%d %H:%M:%S")
        } for p in history_records
    ]
        
    return {
        "status": "success",
        "data": {
            "id": user.id,
            "email": user.email,
            "is_active": user.is_active,
            "prediction_count": pred_count,
            "history": history_list
        }
    }


# --- DIAGNOSTICS ROUTE (THE BRAIN) ---

@app.get("/")
def root():
    return {"status": "ONLINE", "message": "Vision Gold Institutional API Running"}


@app.post("/api/predict")
async def run_diagnostics(
    file: UploadFile = File(...), 
    timeframe: str = Form("15m"), 
    model_type: str = Form("lightgbm"),
    user_id: int = Form(...), 
    db: Session = Depends(get_db)
):
    image_bytes = await file.read()
    
    # 1. --- 🧠 VISION ENGINE LOGIC ---
    macro_pattern, micro_pattern = "None", "None"
    vision_conf = 0.0
    v_sig = "NEUTRAL"
    
    if macro_model and micro_model:
        # Convert incoming bytes to an image YOLO can read
        img = Image.open(io.BytesIO(image_bytes)).convert("RGB")
        
        # MACRO ANALYSIS (Chart Patterns)
        macro_res = macro_model.predict(img, conf=0.10, verbose=False)[0]
        if len(macro_res.boxes) > 0:
            best_macro = max(macro_res.boxes, key=lambda x: x.conf[0])
            macro_pattern = macro_model.names[int(best_macro.cls[0])]
            vision_conf = float(best_macro.conf[0]) * 100
            
        # MICRO ANALYSIS (Single Candles)
        micro_res = micro_model.predict(img, conf=0.10, verbose=False)[0]
        if len(micro_res.boxes) > 0:
            best_micro = max(micro_res.boxes, key=lambda x: x.conf[0])
            micro_pattern = micro_model.names[int(best_micro.cls[0])]
            micro_conf = float(best_micro.conf[0]) * 100
            # Aggregate confidence if both exist
            vision_conf = (vision_conf + micro_conf) / 2 if vision_conf > 0 else micro_conf

        # THE TRANSLATOR: Mapping Patterns to Trading Signals
        bullish_patterns = [
            "Double-Bottom", "Inverse-Head-Shoulders", "bullish_engulfing_rise", 
            "hammer_rise", "morning_star_rise", "three_white_soldiers_rise", 
            "Cup-and-handle", "Support-breakout", "Rounding-Bottom", 
            "Ascending-Triangle", "Channel-up"
        ]
        bearish_patterns = [
            "Double-Top", "Head-Shoulders", "bearish_engulfing_fall", 
            "shooting_star_fall", "evening_star_fall", "three_black_crows_fall", 
            "hanging_man_fall", "Resistance-breakout", "Rounding-Top", 
            "Descending-Triangle", "Channel-down"
        ]
        
        # Decide Vision Signal
        if macro_pattern in bullish_patterns or micro_pattern in bullish_patterns:
            v_sig = "BULLISH"
        elif macro_pattern in bearish_patterns or micro_pattern in bearish_patterns:
            v_sig = "BEARISH"

    # Format the pattern string for the UI
    combined_pattern = []
    if macro_pattern != "None": combined_pattern.append(macro_pattern)
    if micro_pattern != "None": combined_pattern.append(micro_pattern)
    final_pattern_str = " + ".join(combined_pattern) if combined_pattern else "No Pattern Detected"

    vision_result = {
        "pattern": final_pattern_str,
        "confidence": round(vision_conf, 2),
        "signal": v_sig
    }
    
    # 2. --- 📈 QUANT ENGINE LOGIC ---
    quant_result = quant.analyze_market(timeframe=timeframe, model_type=model_type)
    
    # 3. --- ⚖️ THE VERDICT ALGORITHM ---
    final_signal = "WAIT"
    q_trend = quant_result.get("ai_trend", "NEUTRAL")
    
    if v_sig == "BULLISH" and q_trend == "UP":
        final_signal = "BUY"
    elif v_sig == "BEARISH" and q_trend == "DOWN":
        final_signal = "SELL"
        
    # Save this prediction inside history linked to this specific user
    if user_id:
        new_prediction = Prediction(user_id=user_id, verdict=final_signal)
        db.add(new_prediction)
        db.commit()
        
    return {
        "status": "success",
        "verdict": final_signal,
        "vision_data": vision_result,
        "quant_data": quant_result
    }


# --- SECONDARY ROUTES ---

@app.get("/api/quant/metrics")
async def get_model_metrics():
    metrics_data = {
        "5m": {
            "champion": "LightGBM",
            "models": {
                "LightGBM": {
                    "accuracy": 50.85, "f1_score": 0.4960,
                    "matrix": {"tn": 76975, "fp": 66688, "fn": 75179, "tp": 69818}
                },
                "XGBoost": {
                    "accuracy": 50.90, "f1_score": 0.4957,
                    "matrix": {"tn": 77243, "fp": 66420, "fn": 75325, "tp": 69672}
                },
                "Random Forest": {
                    "accuracy": 50.95, "f1_score": 0.4660,
                    "matrix": {"tn": 85299, "fp": 58364, "fn": 83220, "tp": 61777}
                },
                "LSTM": {
                    "accuracy": 50.00, "f1_score": 0.4900,
                    "matrix": {"tn": 91008, "fp": 52643, "fn": 90835, "tp": 54154}
                }
            }
        },
        "15m": {
            "champion": "LightGBM",
            "models": {
                "LightGBM": {
                    "accuracy": 50.60, "f1_score": 0.4940,
                    "matrix": {"tn": 25000, "fp": 23905, "fn": 24900, "tp": 25016}
                },
                "XGBoost": {
                    "accuracy": 50.40, "f1_score": 0.4850,
                    "matrix": {"tn": 24800, "fp": 24105, "fn": 25100, "tp": 24816}
                },
                "Random Forest": {
                    "accuracy": 50.20, "f1_score": 0.4600,
                    "matrix": {"tn": 26000, "fp": 22905, "fn": 26800, "tp": 23116}
                },
                "LSTM": {
                    "accuracy": 50.00, "f1_score": 0.4200,
                    "matrix": {"tn": 42174, "fp": 6731, "fn": 43004, "tp": 6912}
                }
            }
        },
        "1h": {
            "champion": "LightGBM",
            "models": {
                "LightGBM": {
                    "accuracy": 50.45, "f1_score": 0.4927,
                    "matrix": {"tn": 6607, "fp": 5679, "fn": 6728, "tp": 6024}
                },
                "XGBoost": {
                    "accuracy": 50.44, "f1_score": 0.4888,
                    "matrix": {"tn": 6694, "fp": 5592, "fn": 6818, "tp": 5934}
                },
                "Random Forest": {
                    "accuracy": 50.65, "f1_score": 0.4594,
                    "matrix": {"tn": 7431, "fp": 4855, "fn": 7502, "tp": 5250}
                },
                "LSTM": {
                    "accuracy": 51.00, "f1_score": 0.5000,
                    "matrix": {"tn": 4839, "fp": 7436, "fn": 4947, "tp": 7796}
                }
            }
        },
        "1d": {
            "champion": "LightGBM",
            "models": {
                "LightGBM": {
                    "accuracy": 52.13, "f1_score": 0.5056,
                    "matrix": {"tn": 305, "fp": 206, "fn": 322, "tp": 270}
                },
                "XGBoost": {
                    "accuracy": 50.68, "f1_score": 0.4759,
                    "matrix": {"tn": 312, "fp": 199, "fn": 345, "tp": 247}
                },
                "Random Forest": {
                    "accuracy": 50.05, "f1_score": 0.4206,
                    "matrix": {"tn": 352, "fp": 159, "fn": 392, "tp": 200}
                },
                "LSTM": {
                    "accuracy": 54.00, "f1_score": 0.3700,
                    "matrix": {"tn": 0, "fp": 502, "fn": 0, "tp": 581},
                    "warning": "CRITICAL: Mode Collapse Detected. Model is predicting UP 100% of the time. Do not use for live trading."
                }
            }
        }
    }
    
    return JSONResponse(content={"status": "success", "data": metrics_data})

@app.get("/api/quant/chart")
async def get_chart_data(timeframe: str = "15m"):
    """
    YFinance Live Charts with Weekend Fallback Logic
    """
    try:
        interval_map = {"5m": "5m", "15m": "15m", "1h": "1h", "1d": "1d"}
        # ✨ FIX: 5m ke liye 1d ke bajaye 5d kar diya hai taake weekend par data mil jaye
        period_map = {"5m": "5d", "15m": "5d", "1h": "1mo", "1d": "1y"} 
        
        interval = interval_map.get(timeframe, "15m")
        period = period_map.get(timeframe, "5d")
        
        # Pehle Gold Futures try karo
        df = yf.download("GC=F", period=period, interval=interval, progress=False)
        
        # ✨ FIX: Agar Futures fail ho (weekend issue), toh Gold ETF (GLD) use karo
        if df.empty:
            print("GC=F empty, falling back to GLD...")
            df = yf.download("GLD", period=period, interval=interval, progress=False)
            
        if df.empty:
            raise Exception("Market data unavailable (Market closed or no connection).")

        # Handle YFinance MultiIndex format gracefully
        if isinstance(df.columns, pd.MultiIndex):
            df.columns = [col[0] for col in df.columns]
            
        df = df.dropna()
        
        candles = []
        for idx, row in df.iterrows():
            candles.append({
                "time": idx.strftime("%Y-%m-%d %H:%M:%S"),
                "open": round(float(row['Open']), 2),
                "high": round(float(row['High']), 2),
                "low": round(float(row['Low']), 2),
                "close": round(float(row['Close']), 2),
                "volume": int(row['Volume'])
            })
            
        return {"status": "success", "data": candles}
    except Exception as e:
        return JSONResponse(status_code=500, content={"status": "error", "message": str(e)})




@app.get("/api/market/news")
async def get_market_news():
    """
    ⚡ LIVE INSTITUTIONAL GOLD NEWS FETCHING ⚡
    Fetches real-time news headlines specifically for Gold (GC=F) using Yahoo Finance.
    """
    try:
        gold_ticker = yf.Ticker("GC=F")
        news_data = gold_ticker.news  # Yahoo Finance built-in news fetcher
        
        live_news = []
        # Hum top 5 latest news extract karenge
        for article in news_data[:5]:
            # Formatting the timestamp
            pub_time = datetime.fromtimestamp(article.get('providerPublishTime', 0))
            formatted_time = pub_time.strftime("%d %b %Y, %H:%M")
            
            live_news.append({
                "title": article.get('title', 'Market Update'),
                "publisher": article.get('publisher', 'Yahoo Finance'),
                "link": article.get('link', '#'),
                "time": formatted_time
            })
            
        # Agar by chance Yahoo ne list empty bheji
        if not live_news:
             live_news.append({
                "title": "Gold Market Stable Ahead of Fed Meeting",
                "publisher": "System Alert",
                "link": "#",
                "time": "Just Now"
            })
             
        return {"status": "success", "news": live_news}
        
    except Exception as e:
        print(f"🚨 Live News Error: {e}")
        # System fail-safe
        return JSONResponse(status_code=500, content={"status": "error", "message": "Could not fetch live news."})

@app.post("/api/ar_vision")
async def process_ar_frame(
    file: UploadFile = File(...),
    timeframe: str = Form("15m")
):
    """
    ⚡ AR CAMERA ENDPOINT WITH AUTO-ROTATION & REVERSE COORDINATE MAPPING ⚡
    """
    try:
        image_bytes = await file.read()
        
        # 1. Image read & EXIF check
        img = Image.open(io.BytesIO(image_bytes)).convert("RGB")
        img = ImageOps.exif_transpose(img)
        orig_width, orig_height = img.size
        
        # 2. OpenCV Enhancement
        cv_image = np.array(img)[:, :, ::-1].copy() # RGB to BGR
        kernel = np.array([[0, -1, 0], [-1, 5, -1], [0, -1, 0]])
        sharpened = cv2.filter2D(cv_image, -1, kernel)
        enhanced_cv = cv2.convertScaleAbs(sharpened, alpha=1.2, beta=10)

        # ==========================================
        # 🚀 THE "JESE MARZI HO" AUTO-ROTATION BRAIN 
        # ==========================================
        is_rotated = False
        if orig_height > orig_width:
            # Agar user ne phone Portrait pakra hai, image ko 90 degree Clockwise ghumao
            enhanced_cv = cv2.rotate(enhanced_cv, cv2.ROTATE_90_CLOCKWISE)
            is_rotated = True

        # Convert back to PIL for YOLO
        enhanced_rgb = cv2.cvtColor(enhanced_cv, cv2.COLOR_BGR2RGB)
        ai_input_img = Image.fromarray(enhanced_rgb) 
        
        # DEBUG: Save karke check karne ke liye (Ab chart hamesha seedha hoga)
        ai_input_img.save("debug_camera_frame.jpg")
        # ==========================================

        detections = []
        macro_pattern, micro_pattern = "None", "None"
        v_sig = "NEUTRAL"

        bullish_patterns = [
            "Double-Bottom", "Inverse-Head-Shoulders", "bullish_engulfing_rise", 
            "hammer_rise", "morning_star_rise", "three_white_soldiers_rise", 
            "Cup-and-handle", "Support-breakout", "Rounding-Bottom", 
            "Ascending-Triangle", "Channel-up"
        ]
        bearish_patterns = [
            "Double-Top", "Head-Shoulders", "bearish_engulfing_fall", 
            "shooting_star_fall", "evening_star_fall", "three_black_crows_fall", 
            "hanging_man_fall", "Resistance-breakout", "Rounding-Top", 
            "Descending-Triangle", "Channel-down"
        ]

        # 🧮 MATHEMATICS: YOLO ke rotated boxes ko wapas Portrait screen par fix karna
        def fix_box_coordinates(box, orig_h, rotated):
            rx1, ry1, rx2, ry2 = box
            if rotated:
                # 90-degree Clockwise rotation ka reverse formula
                ox1 = ry1
                oy1 = orig_h - rx2
                ox2 = ry2
                oy2 = orig_h - rx1
                return [ox1, oy1, ox2, oy2]
            return [rx1, ry1, rx2, ry2]

        # --- MACRO VISION ---
        if macro_model:
            macro_res = macro_model.predict(ai_input_img, conf=0.10, verbose=False)[0]
            if len(macro_res.boxes) > 0:
                best_macro = max(macro_res.boxes, key=lambda x: x.conf[0])
                macro_pattern = macro_model.names[int(best_macro.cls[0])]

            for box in macro_res.boxes:
                pattern = macro_model.names[int(box.cls[0])]
                b_sig = "BUY" if pattern in bullish_patterns else "SELL" if pattern in bearish_patterns else "NEUTRAL"
                
                # 🚀 Coordinates yahan theek ho rahe hain
                fixed_box = fix_box_coordinates(box.xyxy[0].tolist(), orig_height, is_rotated)
                
                detections.append({
                    "type": "Macro",
                    "pattern": pattern,
                    "signal": b_sig,
                    "confidence": round(float(box.conf[0]) * 100, 2),
                    "box": fixed_box 
                })
                
        # --- MICRO VISION ---
        if micro_model:
            micro_res = micro_model.predict(ai_input_img, conf=0.10, verbose=False)[0]
            if len(micro_res.boxes) > 0:
                best_micro = max(micro_res.boxes, key=lambda x: x.conf[0])
                micro_pattern = micro_model.names[int(best_micro.cls[0])]

            for box in micro_res.boxes:
                pattern = micro_model.names[int(box.cls[0])]
                b_sig = "BUY" if "rise" in pattern.lower() or pattern in bullish_patterns else "SELL" if "fall" in pattern.lower() or pattern in bearish_patterns else "NEUTRAL"
                
                # 🚀 Coordinates yahan theek ho rahe hain
                fixed_box = fix_box_coordinates(box.xyxy[0].tolist(), orig_height, is_rotated)
                
                detections.append({
                    "type": "Micro",
                    "pattern": pattern,
                    "signal": b_sig,
                    "confidence": round(float(box.conf[0]) * 100, 2),
                    "box": fixed_box 
                })

        # --- THE DECISION LOGIC ---
        if macro_pattern in bullish_patterns or micro_pattern in bullish_patterns:
            v_sig = "BULLISH"
        elif macro_pattern in bearish_patterns or micro_pattern in bearish_patterns:
            v_sig = "BEARISH"

        # 🚀 Quant Engine Call
        quant_result = quant.analyze_market(timeframe=timeframe, model_type="lightgbm")
        q_trend = quant_result.get("ai_trend", "NEUTRAL")
        
        final_signal = "WAIT"
        if v_sig == "BULLISH" and q_trend == "UP":
            final_signal = "BUY"
        elif v_sig == "BEARISH" and q_trend == "DOWN":
            final_signal = "SELL"

        print(f"🎯 Detections: {len(detections)} | 📉 Quant: {q_trend} ({timeframe}) | ⚖️ Final Verdict: {final_signal}")
        
        # Return resolution MUST be original width/height so Flutter scales boxes correctly
        return {
            "status": "success",
            "resolution": {"width": orig_width, "height": orig_height},
            "detections": detections,
            "verdict": final_signal,
            "quant_data": quant_result
        }
        
    except Exception as e:
        print(f"AR Vision Error: {e}")
        return JSONResponse(status_code=500, content={"status": "error", "message": str(e)})