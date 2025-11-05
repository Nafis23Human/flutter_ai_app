from fastapi import FastAPI

app = FastAPI()

# Root endpoint
@app.get("/")
def read_root():
    return {"message": "Hello from backend!"}

# Example: test endpoint for Flutter app
@app.get("/test")
def test():
    return {"status": "API is working!"}
