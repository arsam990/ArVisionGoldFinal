from sqlalchemy import create_engine, Column, Integer, String, Boolean, ForeignKey, DateTime
from sqlalchemy.orm import declarative_base, sessionmaker
import datetime

# STRICTLY LOCAL DB
DATABASE_URL = "sqlite:///./vision_gold.db"

# Engine setup for SQLite
engine = create_engine(DATABASE_URL, connect_args={"check_same_thread": False})
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base = declarative_base()

# User Table Schema
class User(Base):
    __tablename__ = "users"
    id = Column(Integer, primary_key=True, index=True)
    email = Column(String, unique=True, index=True, nullable=False)
    hashed_password = Column(String, nullable=False)
    is_active = Column(Boolean, default=True)

# Prediction History Table Schema
class Prediction(Base):
    __tablename__ = "predictions"
    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False) # Connects to the logged-in user
    verdict = Column(String, nullable=False) # BUY, SELL, or WAIT
    timestamp = Column(DateTime, default=datetime.datetime.utcnow) # Auto-saves date & time

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()