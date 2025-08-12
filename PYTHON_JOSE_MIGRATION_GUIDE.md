# Python-jose to PyJWT Migration Guide

**Migration Required:** CVE-2024-33664, CVE-2024-33663 in python-jose  
**Target Library:** PyJWT + Cryptography  
**Security Status:** ✅ Secure alternative with active maintenance  

---

## 📋 Migration Overview

The `python-jose` library has critical security vulnerabilities with no available fixes. This guide provides a complete migration path to `PyJWT` with `cryptography` for secure JWT operations.

### Vulnerability Summary
- **CVE-2024-33664:** Denial of Service via "JWT bomb" attacks
- **CVE-2024-33663:** Algorithm confusion with ECDSA keys
- **Status:** No secure version available, library deprecated

### Replacement Libraries
```python
# Remove
python-jose[cryptography]==3.3.0

# Add  
pyjwt==2.8.0
cryptography==41.0.7
```

---

## 🔄 Code Migration

### 1. Import Changes

**Before (python-jose):**
```python
from jose import jwt, jwk, jws
from jose.exceptions import JWTError, JWTClaimsError, ExpiredSignatureError
```

**After (PyJWT):**
```python
import jwt
from jwt.exceptions import (
    InvalidTokenError, 
    ExpiredSignatureError, 
    InvalidSignatureError,
    DecodeError
)
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.asymmetric import rsa, padding
from cryptography.hazmat.primitives.serialization import (
    load_pem_private_key, 
    load_pem_public_key
)
```

### 2. JWT Encoding Migration

**Before (python-jose):**
```python
from jose import jwt

def create_access_token(data: dict, expires_delta: timedelta = None):
    to_encode = data.copy()
    if expires_delta:
        expire = datetime.utcnow() + expires_delta
    else:
        expire = datetime.utcnow() + timedelta(minutes=15)
    
    to_encode.update({"exp": expire})
    encoded_jwt = jwt.encode(to_encode, SECRET_KEY, algorithm=ALGORITHM)
    return encoded_jwt
```

**After (PyJWT):**
```python
import jwt
from datetime import datetime, timedelta

def create_access_token(data: dict, expires_delta: timedelta = None):
    to_encode = data.copy()
    if expires_delta:
        expire = datetime.utcnow() + expires_delta
    else:
        expire = datetime.utcnow() + timedelta(minutes=15)
    
    to_encode.update({"exp": expire})
    # PyJWT returns string directly (no .decode() needed)
    encoded_jwt = jwt.encode(to_encode, SECRET_KEY, algorithm=ALGORITHM)
    return encoded_jwt
```

### 3. JWT Decoding Migration

**Before (python-jose):**
```python
from jose import jwt
from jose.exceptions import JWTError

def verify_token(token: str):
    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        username: str = payload.get("sub")
        if username is None:
            raise credentials_exception
        return username
    except JWTError:
        raise credentials_exception
```

**After (PyJWT):**
```python
import jwt
from jwt.exceptions import InvalidTokenError

def verify_token(token: str):
    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        username: str = payload.get("sub")
        if username is None:
            raise credentials_exception
        return username
    except InvalidTokenError:
        raise credentials_exception
```

### 4. RSA Key Handling Migration

**Before (python-jose):**
```python
from jose import jwk
from jose.backends import RSAKey

# Loading RSA key
rsa_key = jwk.construct(key_data, algorithm='RS256')
```

**After (PyJWT + Cryptography):**
```python
from cryptography.hazmat.primitives.serialization import (
    load_pem_private_key, 
    load_pem_public_key
)
from cryptography.hazmat.primitives.asymmetric import rsa

# Loading RSA private key
with open('private_key.pem', 'rb') as key_file:
    private_key = load_pem_private_key(
        key_file.read(),
        password=None,  # or your password
    )

# Loading RSA public key
with open('public_key.pem', 'rb') as key_file:
    public_key = load_pem_public_key(key_file.read())

# Using with JWT
token = jwt.encode(payload, private_key, algorithm='RS256')
decoded = jwt.decode(token, public_key, algorithms=['RS256'])
```

### 5. Exception Handling Migration

**Before (python-jose):**
```python
from jose.exceptions import (
    JWTError,
    JWTClaimsError, 
    ExpiredSignatureError
)

try:
    payload = jwt.decode(token, key, algorithms=['HS256'])
except ExpiredSignatureError:
    raise HTTPException(status_code=401, detail="Token expired")
except JWTClaimsError:
    raise HTTPException(status_code=401, detail="Invalid claims")
except JWTError:
    raise HTTPException(status_code=401, detail="Invalid token")
```

**After (PyJWT):**
```python
from jwt.exceptions import (
    InvalidTokenError,
    ExpiredSignatureError,
    InvalidSignatureError,
    DecodeError
)

try:
    payload = jwt.decode(token, key, algorithms=['HS256'])
except ExpiredSignatureError:
    raise HTTPException(status_code=401, detail="Token expired")
except InvalidSignatureError:
    raise HTTPException(status_code=401, detail="Invalid signature")
except DecodeError:
    raise HTTPException(status_code=401, detail="Token decode error")
except InvalidTokenError:
    raise HTTPException(status_code=401, detail="Invalid token")
```

---

## 🔧 FastAPI Integration

### Complete FastAPI Auth Migration

**Updated Authentication Module:**
```python
# auth.py - Updated with PyJWT
import jwt
from datetime import datetime, timedelta
from typing import Optional
from fastapi import HTTPException, status
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from jwt.exceptions import InvalidTokenError, ExpiredSignatureError
from passlib.context import CryptContext

# Configuration
SECRET_KEY = "your-secret-key"  # Use environment variable
ALGORITHM = "HS256"
ACCESS_TOKEN_EXPIRE_MINUTES = 30

# Password hashing
pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")

# JWT Bearer token security
security = HTTPBearer()

class JWTHandler:
    @staticmethod
    def create_access_token(data: dict, expires_delta: Optional[timedelta] = None):
        """Create JWT access token"""
        to_encode = data.copy()
        if expires_delta:
            expire = datetime.utcnow() + expires_delta
        else:
            expire = datetime.utcnow() + timedelta(minutes=ACCESS_TOKEN_EXPIRE_MINUTES)
        
        to_encode.update({"exp": expire})
        encoded_jwt = jwt.encode(to_encode, SECRET_KEY, algorithm=ALGORITHM)
        return encoded_jwt
    
    @staticmethod
    def decode_token(token: str) -> dict:
        """Decode and verify JWT token"""
        try:
            payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
            return payload
        except ExpiredSignatureError:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Token has expired",
                headers={"WWW-Authenticate": "Bearer"},
            )
        except InvalidTokenError:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Invalid token",
                headers={"WWW-Authenticate": "Bearer"},
            )
    
    @staticmethod
    def get_current_user(credentials: HTTPAuthorizationCredentials = None):
        """Get current user from JWT token"""
        if not credentials:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Authorization header missing",
                headers={"WWW-Authenticate": "Bearer"},
            )
        
        payload = JWTHandler.decode_token(credentials.credentials)
        username: str = payload.get("sub")
        
        if username is None:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Invalid token payload",
                headers={"WWW-Authenticate": "Bearer"},
            )
        
        return username

# Helper functions
def verify_password(plain_password: str, hashed_password: str) -> bool:
    """Verify password against hash"""
    return pwd_context.verify(plain_password, hashed_password)

def get_password_hash(password: str) -> str:
    """Hash password"""
    return pwd_context.hash(password)

def authenticate_user(username: str, password: str) -> Optional[dict]:
    """Authenticate user credentials"""
    # Replace with your user authentication logic
    # This is a placeholder implementation
    user = get_user(username)  # Implement this function
    if not user or not verify_password(password, user.hashed_password):
        return None
    return user
```

### FastAPI Route Implementation

**Updated Login Endpoint:**
```python
# main.py - FastAPI routes with PyJWT
from fastapi import FastAPI, Depends, HTTPException, status
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from pydantic import BaseModel
from datetime import timedelta
from auth import JWTHandler, authenticate_user

app = FastAPI()
security = HTTPBearer()

class LoginRequest(BaseModel):
    username: str
    password: str

class TokenResponse(BaseModel):
    access_token: str
    token_type: str

@app.post("/auth/login", response_model=TokenResponse)
async def login(login_data: LoginRequest):
    """User login endpoint"""
    user = authenticate_user(login_data.username, login_data.password)
    if not user:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Incorrect username or password",
            headers={"WWW-Authenticate": "Bearer"},
        )
    
    access_token_expires = timedelta(minutes=30)
    access_token = JWTHandler.create_access_token(
        data={"sub": user.username},
        expires_delta=access_token_expires
    )
    
    return TokenResponse(
        access_token=access_token,
        token_type="bearer"
    )

@app.get("/auth/me")
async def get_current_user_endpoint(credentials: HTTPAuthorizationCredentials = Depends(security)):
    """Get current user information"""
    username = JWTHandler.get_current_user(credentials)
    # Return user information based on username
    return {"username": username}

@app.get("/protected")
async def protected_route(credentials: HTTPAuthorizationCredentials = Depends(security)):
    """Protected route example"""
    username = JWTHandler.get_current_user(credentials)
    return {"message": f"Hello {username}, this is a protected route!"}
```

---

## 🧪 Testing Migration

### Unit Tests for JWT Operations

```python
# test_jwt.py - PyJWT testing
import pytest
from datetime import datetime, timedelta
import jwt
from auth import JWTHandler

def test_create_and_decode_token():
    """Test JWT token creation and decoding"""
    data = {"sub": "testuser", "iat": datetime.utcnow()}
    token = JWTHandler.create_access_token(data)
    
    # Verify token can be decoded
    decoded = JWTHandler.decode_token(token)
    assert decoded["sub"] == "testuser"

def test_expired_token():
    """Test expired token handling"""
    data = {"sub": "testuser"}
    expires_delta = timedelta(seconds=-1)  # Already expired
    token = JWTHandler.create_access_token(data, expires_delta)
    
    # Should raise HTTPException for expired token
    with pytest.raises(HTTPException) as exc_info:
        JWTHandler.decode_token(token)
    assert exc_info.value.status_code == 401

def test_invalid_token():
    """Test invalid token handling"""
    invalid_token = "invalid.token.here"
    
    # Should raise HTTPException for invalid token
    with pytest.raises(HTTPException) as exc_info:
        JWTHandler.decode_token(invalid_token)
    assert exc_info.value.status_code == 401
```

### Integration Tests

```python
# test_integration.py - FastAPI integration testing
from fastapi.testclient import TestClient
from main import app

client = TestClient(app)

def test_login_and_access_protected():
    """Test full authentication flow"""
    # Login
    login_response = client.post("/auth/login", json={
        "username": "testuser",
        "password": "testpass"
    })
    assert login_response.status_code == 200
    token = login_response.json()["access_token"]
    
    # Access protected route
    headers = {"Authorization": f"Bearer {token}"}
    protected_response = client.get("/protected", headers=headers)
    assert protected_response.status_code == 200
    assert "testuser" in protected_response.json()["message"]

def test_unauthorized_access():
    """Test unauthorized access to protected route"""
    response = client.get("/protected")
    assert response.status_code == 401
```

---

## ✅ Migration Checklist

### Pre-Migration
- [ ] Backup current authentication implementation
- [ ] Document existing JWT workflows
- [ ] Identify all python-jose usage locations
- [ ] Plan testing strategy

### During Migration  
- [ ] Update requirements.txt with PyJWT dependencies
- [ ] Replace import statements
- [ ] Update JWT encoding/decoding functions
- [ ] Migrate exception handling
- [ ] Update RSA key handling (if used)
- [ ] Update FastAPI dependency injection

### Post-Migration
- [ ] Run comprehensive test suite
- [ ] Verify JWT token compatibility
- [ ] Test authentication workflows
- [ ] Security audit of new implementation
- [ ] Performance testing
- [ ] Update documentation

### Validation
- [ ] All tests pass
- [ ] No security vulnerabilities detected
- [ ] Performance benchmarks meet requirements
- [ ] Authentication flows work correctly
- [ ] Error handling works as expected

---

## 🔒 Security Improvements

### Additional Security Enhancements

```python
# Enhanced security configuration
import jwt
from cryptography.fernet import Fernet

class EnhancedJWTHandler:
    def __init__(self, secret_key: str, algorithm: str = "HS256"):
        self.secret_key = secret_key
        self.algorithm = algorithm
        self.fernet = Fernet(Fernet.generate_key())  # For sensitive data encryption
    
    def create_access_token(
        self, 
        data: dict, 
        expires_delta: Optional[timedelta] = None,
        audience: str = None,
        issuer: str = None
    ):
        """Enhanced token creation with additional claims"""
        to_encode = data.copy()
        
        # Set expiration
        if expires_delta:
            expire = datetime.utcnow() + expires_delta
        else:
            expire = datetime.utcnow() + timedelta(minutes=15)
        
        # Add standard claims
        to_encode.update({
            "exp": expire,
            "iat": datetime.utcnow(),
            "nbf": datetime.utcnow(),  # Not before
        })
        
        # Add optional claims
        if audience:
            to_encode["aud"] = audience
        if issuer:
            to_encode["iss"] = issuer
        
        # Add JTI (JWT ID) for token tracking
        to_encode["jti"] = str(uuid.uuid4())
        
        return jwt.encode(to_encode, self.secret_key, algorithm=self.algorithm)
    
    def decode_token(self, token: str, audience: str = None) -> dict:
        """Enhanced token decoding with additional validations"""
        try:
            payload = jwt.decode(
                token, 
                self.secret_key, 
                algorithms=[self.algorithm],
                audience=audience,
                options={"require": ["exp", "iat", "nbf"]}  # Require these claims
            )
            return payload
        except jwt.ExpiredSignatureError:
            raise HTTPException(status_code=401, detail="Token expired")
        except jwt.InvalidAudienceError:
            raise HTTPException(status_code=401, detail="Invalid audience")
        except jwt.InvalidTokenError:
            raise HTTPException(status_code=401, detail="Invalid token")
```

---

## 📚 Additional Resources

### Documentation Links
- [PyJWT Documentation](https://pyjwt.readthedocs.io/)
- [Cryptography Library](https://cryptography.io/)
- [FastAPI Security](https://fastapi.tiangolo.com/tutorial/security/)
- [JWT Best Practices](https://auth0.com/blog/a-look-at-the-latest-draft-for-jwt-bcp/)

### Security Best Practices
1. **Use strong secret keys** (minimum 256 bits)
2. **Implement token rotation** for long-lived applications
3. **Add audience and issuer claims** for token validation
4. **Use short token lifetimes** with refresh tokens
5. **Implement proper error handling** without information leakage
6. **Log authentication events** for security monitoring

---

**Migration Status:** ✅ Ready for implementation  
**Security Level:** 🔒 High - Resolves all python-jose CVEs  
**Compatibility:** ✅ Backward compatible JWT tokens  
**Maintenance:** ✅ Active library with regular security updates
