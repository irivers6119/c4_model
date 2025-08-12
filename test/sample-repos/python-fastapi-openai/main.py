from fastapi import FastAPI, HTTPException, Depends, WebSocket, WebSocketDisconnect
from fastapi.middleware.cors import CORSMiddleware
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
import uvicorn
import logging
from contextlib import asynccontextmanager

from app.core.config import settings
from app.core.security import verify_token
from app.api import chat, users, health
from app.database.connection import init_db
from app.services.openai_service import OpenAIService

# Configure logging
logging.basicConfig(
    level=getattr(logging, settings.log_level.upper()),
    format="%(asctime)s - %(name)s - %(levelname)s - %(message)s"
)
logger = logging.getLogger(__name__)

# Application lifespan management
@asynccontextmanager
async def lifespan(app: FastAPI):
    """
    Application startup and shutdown events
    """
    # Startup
    logger.info("Starting AI Chat API application...")
    
    # Initialize database
    await init_db()
    logger.info("Database initialized")
    
    # Initialize OpenAI service
    openai_service = OpenAIService()
    await openai_service.validate_api_key()
    logger.info("OpenAI service initialized")
    
    # Store services in app state
    app.state.openai_service = openai_service
    
    yield
    
    # Shutdown
    logger.info("Shutting down AI Chat API application...")

# Create FastAPI application
app = FastAPI(
    title="AI Chat API",
    description="FastAPI application with OpenAI GPT integration",
    version="1.0.0",
    docs_url="/docs",
    redoc_url="/redoc",
    lifespan=lifespan
)

# CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.allowed_origins,
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "DELETE", "OPTIONS"],
    allow_headers=["*"],
)

# Security scheme
security = HTTPBearer()

# Dependency for authentication
async def get_current_user(credentials: HTTPAuthorizationCredentials = Depends(security)):
    """
    Validate JWT token and extract user information
    """
    try:
        payload = verify_token(credentials.credentials)
        return payload
    except Exception as e:
        logger.error(f"Authentication failed: {e}")
        raise HTTPException(status_code=401, detail="Invalid authentication credentials")

# Include API routers
app.include_router(
    health.router,
    prefix="/health",
    tags=["Health"]
)

app.include_router(
    users.router,
    prefix="/api/v1/users",
    tags=["Users"]
)

app.include_router(
    chat.router,
    prefix="/api/v1/chat",
    tags=["Chat"],
    dependencies=[Depends(get_current_user)]
)

# WebSocket connection manager for real-time chat
class ConnectionManager:
    """
    Manages WebSocket connections for real-time chat
    """
    def __init__(self):
        self.active_connections: dict[str, WebSocket] = {}
    
    async def connect(self, websocket: WebSocket, user_id: str):
        await websocket.accept()
        self.active_connections[user_id] = websocket
        logger.info(f"User {user_id} connected via WebSocket")
    
    def disconnect(self, user_id: str):
        if user_id in self.active_connections:
            del self.active_connections[user_id]
            logger.info(f"User {user_id} disconnected from WebSocket")
    
    async def send_message(self, user_id: str, message: str):
        if user_id in self.active_connections:
            await self.active_connections[user_id].send_text(message)

# Global connection manager
manager = ConnectionManager()

@app.websocket("/ws/chat/{user_id}")
async def websocket_chat_endpoint(websocket: WebSocket, user_id: str):
    """
    WebSocket endpoint for real-time chat streaming
    """
    await manager.connect(websocket, user_id)
    
    try:
        while True:
            # Receive message from client
            data = await websocket.receive_text()
            logger.info(f"Received WebSocket message from {user_id}: {data}")
            
            # Process message with OpenAI
            openai_service = app.state.openai_service
            
            # Stream response back to client
            async for chunk in openai_service.stream_chat_completion(
                user_id=user_id,
                message=data
            ):
                await manager.send_message(user_id, chunk)
                
    except WebSocketDisconnect:
        manager.disconnect(user_id)
        logger.info(f"WebSocket disconnected for user {user_id}")
    except Exception as e:
        logger.error(f"WebSocket error for user {user_id}: {e}")
        manager.disconnect(user_id)

@app.get("/")
async def root():
    """
    Root endpoint with API information
    """
    return {
        "message": "AI Chat API",
        "version": "1.0.0",
        "description": "FastAPI application with OpenAI GPT integration",
        "docs": "/docs",
        "health": "/health"
    }

@app.get("/info")
async def info():
    """
    Application information endpoint
    """
    return {
        "app_name": "AI Chat API",
        "version": "1.0.0",
        "python_version": "3.11+",
        "framework": "FastAPI",
        "ai_provider": "OpenAI",
        "features": [
            "Chat Completion API",
            "Real-time WebSocket Chat",
            "User Authentication",
            "Conversation History",
            "Health Monitoring"
        ],
        "endpoints": {
            "chat": "/api/v1/chat",
            "users": "/api/v1/users",
            "health": "/health",
            "docs": "/docs"
        }
    }

# Error handlers
@app.exception_handler(404)
async def not_found_handler(request, exc):
    return {
        "error": "Not Found",
        "message": "The requested resource was not found",
        "status_code": 404
    }

@app.exception_handler(500)
async def internal_error_handler(request, exc):
    logger.error(f"Internal server error: {exc}")
    return {
        "error": "Internal Server Error",
        "message": "An unexpected error occurred",
        "status_code": 500
    }

if __name__ == "__main__":
    uvicorn.run(
        "main:app",
        host=settings.host,
        port=settings.port,
        reload=settings.debug,
        log_level=settings.log_level.lower()
    )
