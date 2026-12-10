"""
Tier 2 server (FastAPI)

Works WITHOUT trained model pa: /predict returns a clearly marked placeholder
until we add models/latest/classifier.onnx (and config.json) from the training notebook.

/upload saves images to Google Drive when it is configured (see drive_storage.py),
otherwise to a local "uploads/" folder (temporary on free hosting).
"""
import io
import json
import logging
import os
import time
import uuid
from pathlib import Path
from typing import Optional
from fastapi.middleware.cors import CORSMiddleware      # CORS for Flutter web app (running on chrome)

import numpy as np

try:                                  # local runs: read settings from server/.env (git-ignored)
    from dotenv import load_dotenv
    load_dotenv()
except ImportError:
    pass

from fastapi import FastAPI, File, Form, Header, HTTPException, UploadFile
from PIL import Image
from starlette.concurrency import run_in_threadpool

import drive_storage

log = logging.getLogger("server")
app = FastAPI(title="Plate Classifier Server")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

MODEL_PATH = Path("models/latest/classifier.onnx")
CONFIG_PATH = Path("models/latest/config.json")      # written by the training notebook
UPLOAD_DIR = Path("uploads")
UPLOAD_DIR.mkdir(exist_ok=True)

# ---- upload rules ----
ALLOWED_LABELS = {"private", "public", "unlabeled"}   # 'unlabeled' = needs a human label before training
MAX_UPLOAD_BYTES = 5 * 1024 * 1024
UPLOAD_TOKEN = os.getenv("UPLOAD_TOKEN")              # if set, uploads must send header X-Upload-Token

# ---- model settings: defaults, overridden by config.json when it exists ----
cfg = json.loads(CONFIG_PATH.read_text()) if CONFIG_PATH.exists() else {}
LABELS = cfg.get("classes", ["private", "public"])   # order of the model's outputs
IMG_SIZE = (cfg.get("img_size", 224),) * 2
PRIVATE_THRESHOLD = cfg.get("recommended_private_threshold", 0.5)
MODEL_VERSION = os.getenv("MODEL_VERSION", cfg.get("model_version", "v1"))

session = None
if MODEL_PATH.exists():
    import onnxruntime as ort
    session = ort.InferenceSession(str(MODEL_PATH), providers=["CPUExecutionProvider"])


@app.get("/health")
def health():
    return {
        "status": "ok",
        "model_loaded": session is not None,
        "model_version": MODEL_VERSION if session else "placeholder",
        "uploads_to_drive": drive_storage.is_configured(),
        "upload_token_required": bool(UPLOAD_TOKEN),
    }


@app.post("/predict")
async def predict(file: UploadFile = File(...)):
    if session is None:
        # no model yet: confidence 0.0 makes the app show "check manually"
        return {"label": "unknown", "confidence": 0.0,
                "model_version": "placeholder", "placeholder": True}

    # Same preprocessing as training: RGB, bicubic resize, pixels / 255 (0-1), shape (1, H, W, 3)
    img = Image.open(io.BytesIO(await file.read())).convert("RGB")
    img = img.resize(IMG_SIZE, Image.Resampling.BICUBIC)
    x = np.expand_dims(np.array(img, dtype=np.float32) / 255.0, 0)
    probs = session.run(None, {session.get_inputs()[0].name: x})[0][0]
    p_private = float(probs[LABELS.index("private")])

    # A vehicle is only called "private" (charged) when the model is very sure (threshold
    # chosen in the notebook to keep false positives low). Between 0.5 and the threshold it
    # leans private but is not sure enough, so the app should ask the attendant to check.
    if p_private >= PRIVATE_THRESHOLD:
        label, confidence = "private", p_private
    elif p_private < 0.5:
        label, confidence = "public", 1.0 - p_private
    else:
        label, confidence = "unknown", 0.0

    return {"label": label, "confidence": confidence, "p_private": p_private,
            "model_version": MODEL_VERSION, "placeholder": False}


@app.post("/upload")
async def upload(
    file: UploadFile = File(...),
    label: str = Form("unlabeled"),               # the CONFIRMED label (human-confirmed or corrected)
    model_guess: Optional[str] = Form(None),      # what the model said (optional, for analysis)
    confidence: Optional[float] = Form(None),
    model_version: Optional[str] = Form(None),
    corrected: bool = Form(False),                # True if the human overrode the model
    x_upload_token: Optional[str] = Header(default=None),
):
    if UPLOAD_TOKEN and x_upload_token != UPLOAD_TOKEN:
        raise HTTPException(status_code=401, detail="Missing or wrong X-Upload-Token header")
    if label not in ALLOWED_LABELS:
        raise HTTPException(status_code=422, detail=f"label must be one of {sorted(ALLOWED_LABELS)}")

    data = await file.read()
    if len(data) > MAX_UPLOAD_BYTES:
        raise HTTPException(status_code=413, detail="Image too large (max 5 MB)")
    try:
        img = Image.open(io.BytesIO(data))
        fmt = img.format
        img.verify()
    except Exception:
        raise HTTPException(status_code=400, detail="File is not a valid image")
    if fmt not in ("JPEG", "PNG"):
        raise HTTPException(status_code=400, detail="Only JPEG or PNG images are accepted")
    ext, mime = ("jpg", "image/jpeg") if fmt == "JPEG" else ("png", "image/png")

    name = f"{label}_{int(time.time())}_{uuid.uuid4().hex[:8]}.{ext}"
    meta = {"label": label, "model_guess": model_guess, "confidence": confidence,
            "model_version": model_version, "corrected": corrected}

    result = {"label": label, "name": name}
    if drive_storage.is_configured():
        try:
            saved = await run_in_threadpool(drive_storage.save_image, name, data, mime, label, meta)
            return {**result, "saved_to": "drive", **saved}
        except Exception as e:                      # don't lose the upload if Drive fails
            log.exception("Drive upload failed, saving locally instead")
            result["drive_error"] = type(e).__name__

    (UPLOAD_DIR / name).write_bytes(data)
    (UPLOAD_DIR / (name + ".json")).write_text(json.dumps(meta))
    return {**result, "saved_to": "local", "path": str(UPLOAD_DIR / name)}