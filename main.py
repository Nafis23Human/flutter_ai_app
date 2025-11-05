import base64
import os
import asyncio
import httpx
from pydantic import BaseModel
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from starlette.status import HTTP_503_SERVICE_UNAVAILABLE

# 🚨 Added required imports for real AI call: os, asyncio, httpx, HTTPException, HTTP_503_SERVICE_UNAVAILABLE

# --- Configuration ---
# 🛑 CRITICAL CHANGE: Read API Key from environment variable for Render security
API_KEY = os.environ.get("GEMINI_API_KEY", "")
# Using gemini-2.5-flash for its multimodal capabilities
API_URL = "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash-preview-09-2025:generateContent"
MAX_RETRIES = 5

# --- FastAPI Setup ---
app = FastAPI(title="AI Image Analyzer Backend", version="1.0.0")

# Set up CORS for frontend/backend communication
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Allows all origins for development
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# --- Pydantic Model for Request Body (POST) ---
class ImageRequest(BaseModel):
    image_base64: str


# --- LLM Service Layer (NEW) ---

async def analyze_image_with_gemini(image_base64: str) -> str:
    """
    Calls the Gemini API with the image data for multimodal analysis.
    Implements exponential backoff for reliability.
    """
    if not API_KEY:
        raise HTTPException(status_code=500, detail="Gemini API Key is missing from server environment.")

    # Define the multimodal prompt
    system_prompt = (
        "You are a computer vision expert. Analyze the provided image and give a "
        "detailed, descriptive summary of the subject, colors, and potential context. "
        "The response should be 2-3 concise paragraphs."
    )
    user_query = "Describe this image in detail and suggest a creative caption for it."

    payload = {
        "contents": [
            {
                "role": "user",
                "parts": [
                    {"text": user_query},
                    {
                        "inlineData": {
                            "mimeType": "image/jpeg",
                            "data": image_base64
                        }
                    }
                ]
            }
        ],
        "systemInstruction": {"parts": [{"text": system_prompt}]},
    }

    headers = {
        'Content-Type': 'application/json'
    }

    # Implement Exponential Backoff and Retry Logic
    for attempt in range(MAX_RETRIES):
        try:
            async with httpx.AsyncClient(timeout=60.0) as client:
                response = await client.post(
                    f"{API_URL}?key={API_KEY}",
                    headers=headers,
                    json=payload
                )
                response.raise_for_status()

                result = response.json()

                # Extract the generated text
                candidate = result.get('candidates', [{}])[0]
                text_part = candidate.get('content', {}).get('parts', [{}])[0]
                generated_text = text_part.get('text')

                if generated_text:
                    return generated_text
                else:
                    raise ValueError("API call succeeded but returned no generated text.")

        except httpx.HTTPStatusError as e:
            if e.response.status_code < 500 and e.response.status_code != 429:
                raise HTTPException(status_code=e.response.status_code,
                                    detail=f"API Client Error: {e.response.text}") from e

        except (httpx.RequestError, ValueError) as e:
            print(f"Error on attempt {attempt + 1}: {e}")

        # Exponential Backoff Delay
        if attempt < MAX_RETRIES - 1:
            delay = 2 ** attempt
            await asyncio.sleep(delay)
        else:
            raise HTTPException(
                status_code=HTTP_503_SERVICE_UNAVAILABLE,
                detail="The AI service is unavailable after multiple retries."
            )

    return "An unknown error occurred during AI analysis."


# --- API Routes ---

@app.post("/analyze_image")
async def analyze_image(request: ImageRequest):
    """Takes base64 image, calls the AI model, and returns the analysis."""
    try:
        ai_response_text = await analyze_image_with_gemini(request.image_base64)

        # 🛑 CRITICAL CHANGE: Returning 'reply' to match Flutter's expected key.
        return {"reply": ai_response_text}

    except HTTPException as e:
        raise e
    except Exception as e:
        print(f"An unexpected error occurred in POST /analyze_image: {e}")
        raise HTTPException(
            status_code=500,
            detail="An internal server error occurred during image analysis."
        )


@app.get("/")
async def root():
    return {"message": "Welcome to the AI Image Analyzer Backend."}