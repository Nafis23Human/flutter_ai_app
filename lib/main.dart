# Import FastAPI library
from fastapi import FastAPI
# Import CORS middleware so Flutter / web can access this API
from fastapi.middleware.cors import CORSMiddleware

# Create FastAPI application instance
app = FastAPI()

# ---------------------------- CORS SETUP ----------------------------
# CORS = Cross-Origin Resource Sharing
# Without this, Flutter (or any frontend) may get blocked when calling the API
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],       # Allow all device/web origins (you can restrict later)
    allow_credentials=True,
    allow_methods=["*"],       # Allow GET, POST, PUT, DELETE
    allow_headers=["*"],
)

# ---------------------------- ROUTES / ENDPOINTS ----------------------------

# Root API endpoint
@app.get("/")
def read_root():
    # Returns a simple JSON response
    return {"message": "✅ Backend is running!"}

# Test endpoint to verify Flutter API call
@app.get("/test")
def test_api():
    return {"status": "API working", "code": 200}

# Example endpoint returning user data (JSON)
@app.get("/user")
def get_user():
    return {
        "name": "John Doe",
        "email": "johndoe@example.com",
        "city": "Dhaka",
        "skills": ["Flutter", "Python", "AI"]
    }

# Example endpoint that accepts a number and returns doubled result
@app.get("/double/{number}")
def double_number(number: int):
    return {"original": number, "double": number * 2}
