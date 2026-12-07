"""
Tier 2 server (FastAPI) - template for noooow

Works WITHOUT trained model: /predict returns a clearly marked placeholder
until we add models/latest/classifier.onnx
"""
import io
import os
import time
from pathlib import Path

import numpy as np
from fastapi import FastAPI, File, Form, UploadFile
from PIL import Image

app = FastAPI(title="Plate Classifier Server")

MODEL_PATH = Path("models/latest/classifier.onnx")
MODEL_VERSION = os.getenv("MODEL_VERSION", "v1")
LABELS = ["private", "public"]   # must match the training label order
IMG_SIZE = (224, 224)            # must match the training preprocessing
UPLOAD_DIR = Path("uploads")
UPLOAD_DIR.mkdir(exist_ok=True)

session = None
if MODEL_PATH.exists():
    import onnxruntime as ort
    session = ort.InferenceSession(str(MODEL_PATH))


@app.get("/health")
def health():
    return {
        "status": "ok",
        "model_loaded": session is not None,
        "model_version": MODEL_VERSION if session else "placeholder",
    }


@app.post("/predict")
async def predict(file: UploadFile = File(...)):
    if session is None:
        # no model yet: confidence 0.0 makes the app show "check manually"
        return {"label": "unknown", "confidence": 0.0,
                "model_version": "placeholder", "placeholder": True}

    img = Image.open(io.BytesIO(await file.read())).convert("RGB").resize(IMG_SIZE)
    x = np.expand_dims(np.array(img, dtype=np.float32) / 255.0, 0)
    probs = session.run(None, {session.get_inputs()[0].name: x})[0][0]
    return {"label": LABELS[int(probs.argmax())],
            "confidence": float(probs.max()),
            "model_version": MODEL_VERSION,
            "placeholder": False}


@app.post("/upload")
async def upload(file: UploadFile = File(...), label: str = Form("unlabeled")):
    # note: on free hosting the disk is temporary and may reset on restart
    path = UPLOAD_DIR / f"{label}_{int(time.time())}.jpg"
    path.write_bytes(await file.read())
    return {"saved": str(path)}
