# main.py
from fastapi import FastAPI
from pydantic import BaseModel

app = FastAPI()

class Message(BaseModel):
    text: str

@app.post("/predict")
def predict(message: Message):
    user_text = message.text
    response_text = f"Your message was: '{user_text}'. AI says hello!"
    return {"reply": response_text}
