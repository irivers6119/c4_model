# AI-Powered Chat API

A Python FastAPI application that integrates with OpenAI's GPT models to provide conversational AI capabilities.

## Architecture Overview

This application demonstrates a modern Python microservice architecture with:

### Core Components
- **FastAPI**: High-performance Python web framework with automatic API documentation
- **OpenAI Integration**: Direct integration with OpenAI's Chat GPT API
- **Pydantic Models**: Type-safe data validation and serialization
- **Async/Await**: Non-blocking I/O for high concurrency

### API Services
- **Chat Completion**: Send messages to OpenAI and stream responses
- **Conversation Management**: Maintain chat history and context
- **User Session Management**: Track user interactions and preferences
- **Health Monitoring**: Application health checks and metrics

### Dependencies
- **External APIs**: OpenAI GPT-3.5/GPT-4 models
- **Database**: SQLite for conversation history (upgradeable to PostgreSQL)
- **Caching**: Redis for session management and response caching
- **Authentication**: JWT-based user authentication

## Project Structure

```
├── main.py                 # FastAPI application entry point
├── requirements.txt        # Python dependencies
├── app/
│   ├── __init__.py        # Application package
│   ├── models/            # Pydantic data models
│   │   ├── __init__.py
│   │   ├── chat.py        # Chat-related models
│   │   └── user.py        # User models
│   ├── services/          # Business logic services
│   │   ├── __init__.py
│   │   ├── openai_service.py  # OpenAI API integration
│   │   ├── chat_service.py    # Chat management
│   │   └── user_service.py    # User management
│   ├── api/               # API route handlers
│   │   ├── __init__.py
│   │   ├── chat.py        # Chat endpoints
│   │   ├── users.py       # User endpoints
│   │   └── health.py      # Health check endpoints
│   ├── core/              # Core configuration
│   │   ├── __init__.py
│   │   ├── config.py      # Application settings
│   │   └── security.py    # Authentication & security
│   └── database/          # Database models and connection
│       ├── __init__.py
│       ├── models.py      # SQLAlchemy models
│       └── connection.py  # Database connection
├── tests/                 # Test suite
│   ├── __init__.py
│   ├── test_chat.py      # Chat API tests
│   ├── test_openai.py    # OpenAI integration tests
│   └── test_users.py     # User API tests
├── docker/
│   ├── Dockerfile         # Container definition
│   └── docker-compose.yml # Multi-service setup
└── docs/
    ├── api.md            # API documentation
    └── deployment.md     # Deployment guide
```

## Features

### Chat API
- **POST** `/api/v1/chat/completions` - Send chat messages to OpenAI
- **GET** `/api/v1/chat/history/{user_id}` - Retrieve conversation history
- **DELETE** `/api/v1/chat/history/{user_id}` - Clear conversation history
- **WebSocket** `/ws/chat/{user_id}` - Real-time chat streaming

### User Management
- **POST** `/api/v1/users/register` - User registration
- **POST** `/api/v1/users/login` - User authentication
- **GET** `/api/v1/users/profile` - Get user profile
- **PUT** `/api/v1/users/profile` - Update user profile

### System
- **GET** `/health` - Health check endpoint
- **GET** `/metrics` - Application metrics
- **GET** `/docs` - Interactive API documentation

## Technology Stack

- **Python 3.11+**: Modern Python with type hints
- **FastAPI**: High-performance async web framework
- **OpenAI Python Client**: Official OpenAI API client
- **SQLAlchemy**: Database ORM with async support
- **Pydantic**: Data validation and settings management
- **Redis**: Caching and session storage
- **JWT**: Secure user authentication
- **Pytest**: Comprehensive testing framework
- **Docker**: Containerization for deployment

## Configuration

Environment variables for application configuration:
- `OPENAI_API_KEY`: OpenAI API key
- `DATABASE_URL`: Database connection string
- `REDIS_URL`: Redis connection string
- `JWT_SECRET_KEY`: JWT signing secret
- `LOG_LEVEL`: Application log level

## Testing

The application includes comprehensive test coverage for:
- API endpoint functionality
- OpenAI service integration
- Database operations
- Authentication flows
- Error handling scenarios

## Deployment

Supports multiple deployment options:
- Local development with hot reload
- Docker containerization
- Cloud deployment (AWS, Azure, GCP)
- Kubernetes orchestration

This project demonstrates best practices for:
- Modern Python web service architecture
- External API integration patterns
- Async programming in Python
- Type-safe API development
- Comprehensive testing strategies
