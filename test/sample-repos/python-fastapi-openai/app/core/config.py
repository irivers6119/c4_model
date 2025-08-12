from pydantic import BaseSettings, validator
from typing import List
import os

class Settings(BaseSettings):
    """
    Application configuration settings
    """
    # Application settings
    app_name: str = "AI Chat API"
    version: str = "1.0.0"
    debug: bool = False
    host: str = "0.0.0.0"
    port: int = 8000
    log_level: str = "INFO"
    
    # Security settings
    secret_key: str = "your-secret-key-change-in-production"
    algorithm: str = "HS256"
    access_token_expire_minutes: int = 30
    
    # OpenAI settings
    openai_api_key: str
    openai_model: str = "gpt-3.5-turbo"
    openai_max_tokens: int = 1000
    openai_temperature: float = 0.7
    
    # Database settings
    database_url: str = "sqlite:///./chat_api.db"
    database_echo: bool = False
    
    # Redis settings
    redis_url: str = "redis://localhost:6379"
    redis_expire_seconds: int = 3600
    
    # CORS settings
    allowed_origins: List[str] = ["*"]
    
    # Rate limiting
    rate_limit_requests: int = 100
    rate_limit_window: int = 60  # seconds
    
    @validator("openai_api_key")
    def validate_openai_api_key(cls, v):
        if not v:
            raise ValueError("OPENAI_API_KEY environment variable is required")
        if not v.startswith("sk-"):
            raise ValueError("Invalid OpenAI API key format")
        return v
    
    @validator("allowed_origins", pre=True)
    def validate_allowed_origins(cls, v):
        if isinstance(v, str):
            return [origin.strip() for origin in v.split(",")]
        return v
    
    class Config:
        env_file = ".env"
        case_sensitive = False

# Global settings instance
settings = Settings()
