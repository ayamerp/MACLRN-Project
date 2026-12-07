# Tier 2: Cloud Server Setup (FastAPI + Render + Google Colab)

This folder is the **Tier 2** part of the project: a small FastAPI server that receives plate images from the phone (Tier 1) and returns a public/private result. Training happens separately in Google Colab.

## Current status

| Item | Status |
|------|--------|
| FastAPI server (`main.py`) with `/health`, `/predict`, `/upload` | Done |
| Run locally | Done |
| Deployed on Render (free web service) | Done |
| Google Colab + Google Drive folder (`MACLRN-Project`) | Done |
| Trained classifier (`classifier.onnx`) | Not yet. The server returns a placeholder until the model is added |
| Flutter app connected to the server | Not yet |

## What's in this folder

```
server/
├── main.py            # the FastAPI app
├── requirements.txt   # Python libraries
├── render.yaml        # Render deploy settings (optional, for Blueprints)
└── models/latest/     # put classifier.onnx (and config.json) here lateer
```

## 1. Run the server on your laptop

```bash
cd server
pip install -r requirements.txt
uvicorn main:app --reload
```

Open `http://127.0.0.1:8000/docs` in your browser. It shows every endpoint, and you can try them there.

| Endpoint | What it does |
|----------|--------------|
| `GET /health` | Says whether the server is running and whether a model is loaded |
| `POST /predict` | Receives a plate crop image, returns a label and confidence |
| `POST /upload` | Saves an image (with an optional label) for later retraining |

Test from the command line:

```bash
curl http://127.0.0.1:8000/health
curl -F "file=@plate.jpg" http://127.0.0.1:8000/predict
curl -F "file=@plate.jpg" -F "label=public" http://127.0.0.1:8000/upload
```

### What `/predict` returns

**No model yet (current state):** a placeholder, so the app can already be tested.

```json
{"label": "unknown", "confidence": 0.0, "model_version": "placeholder", "placeholder": true}
```

**With a trained model:** `label` is `private`, `public`, or `unknown`.
`unknown` means the model is not sure enough, so the app should show **"Check manually"** and let the attendant decide.

```json
{"label": "private", "confidence": 0.97, "p_private": 0.97, "model_version": "v1", "placeholder": false}
```

## 2. Deploy to Render (free) [DONE]

1. Sign in at [render.com](https://render.com) with GitHub.
2. Create a new **Web Service** from this repository.
3. Use these settings (`render.yaml` has the same values if you use Blueprints):

| Setting | Value |
|---------|-------|
| Language | Python 3 |
| Root Directory | `server` |
| Build Command | `pip install -r requirements.txt` |
| Start Command | `uvicorn main:app --host 0.0.0.0 --port $PORT` |
| Instance Type | Free |
| Health Check Path | `/health` |
| Environment variable | `PYTHON_VERSION` = `3.12` |

4. When the deploy finishes, Render gives you an HTTPS URL. Open `<your-url>/health` to confirm it is running.

**Our Render URL:** `https://maclrn-project.onrender.com/`

### Things to know about the free tier

- The service **goes to sleep after about 15 minutes** without requests. The first request afterward can take up to a minute. Open `/health` a few minutes before a demo to wake it up.
- Free memory is small (about 512 MB). That is why the server uses `onnxruntime` and not TensorFlow or PyTorch.
- Files saved by `/upload` are **temporary**. They can disappear when the service restarts, so download anything you want to keep.

## 3. Google Colab (training side) [DONE]

We use the notebook MACLRN-Project.ipynb: `https://colab.research.google.com/drive/1gfY6FZ9bLIjmJHrMl4uTEO6zaxPKfF9E?usp=sharing`

1. Open it in Google Colab.
2. Optional for training later: Runtime → Change runtime type → **GPU**.
3. Run the cells in order. It does the following:
   - Connects Colab to Google Drive (`drive.mount`)
   - Sets `PROJECT_DIR = "/content/drive/MyDrive/MACLRN-Project"`
   - Creates the folder if missing, plus `models/` and `runs/` inside it
   - Saves a small test file to confirm saving works
4. Run the first code cell at the start of **every** new Colab session, because Colab disconnects Drive when a session ends.

When you save things from Colab, build the path from `PROJECT_DIR` (not sure which pa so yan examples):

```python
# PyTorch
torch.save(model.state_dict(), f"{PROJECT_DIR}/models/classifier_v1.pt")
# Keras / TensorFlow
model.save(f"{PROJECT_DIR}/models/classifier_v1.keras")
```

Notes:
- Google Drive space is limited, so save only the final models and small result files. Keep raw datasets on Colab's temporary disk (`/content/`).
- The notebook is saved in this repository so it is version controlled.
- Google Drive Folder: `https://drive.google.com/drive/folders/13s5IyTu8Yz6fog1YO1W2Qt2OlIN9MPZw?usp=sharing`

### Not done yet

1. **Connect the Flutter app to the server.** Put the Render URL in the app, call `/health` first, then `/predict`. Use the HTTPS URL from Render (Android blocks plain `http://` by default).
2. **Train the classifier** and export it to ONNX.
3. **Add the model to the server:** copy `classifier.onnx` (and `config.json`) into `server/models/latest/`, commit, and redeploy. Then `/health` shows `"model_loaded": true`.
