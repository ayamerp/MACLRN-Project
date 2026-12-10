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
   - Sets `PROJECT_DIR = "/content/drive/MyDrive/MACLRN-Models"`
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
- Google Drive Folder: `` [TBD]

## 4. Saving uploads to Google Drive (so Colab can train on them) [DONE]
 
```
Phone ──/upload──> server (Render) ──Google Drive API──> MyDrive/MACLRN-uploads/<label>/  <──read by── Colab
```
 
The server creates this folder tree in the Drive of the Google account you authorize:
 
```
MACLRN-uploads/
├── private/     confirmed private plates
├── public/      confirmed public plates
└── unlabeled/   needs a human label before training
```
 
Each file is named `<label>_<time>_<random>.jpg`, and the Drive file description holds the model's guess, confidence, model version, and whether the attendant corrected it.
 
### Why OAuth and not a service account
A Google *service account* has no Drive storage of its own and cannot own files in a normal My Drive, so it fails with a "storage quota" error. The server therefore acts as a real Google user with an OAuth **refresh token**, and uses the narrow `drive.file` permission (it can only see the files and folders it created itself).
 
### One-time setup
1. In [Google Cloud Console](https://console.cloud.google.com), create a project and **enable the Google Drive API**.
2. Set up the **OAuth consent screen** and create an **OAuth client ID** of type **Desktop app**. Download its JSON file and save it as `server/client_secret.json` (it is git-ignored, never commit it). Google changes these screens often, so follow the current Google Cloud docs for the exact clicks.
3. On your own computer:
```bash
pip install google-auth-oauthlib
cd server
python get_drive_token.py
```
   A browser opens. Sign in with the Google account whose Drive should hold the uploads. The script prints `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`, and `GOOGLE_REFRESH_TOKEN`.
4. Put those three values plus `UPLOAD_TOKEN` (any long random string) where the server can read them: in `server/.env` if you run on a laptop (section 1b), or in Render → your service → **Environment** if you deploy there.
5. Check `/health` (on your laptop or `<your-url>`): it should show `"uploads_to_drive": true`.
6. Test:
```bash
curl -H "X-Upload-Token: <token>" -F "file=@plate.jpg" -F "label=public" <your-url>/upload
```
   The response says `"saved_to": "drive"`. Open Google Drive and look for `MACLRN-uploads`.
 
### Important notes
- **Refresh token may expire after 7 days.** Google says that if the OAuth consent screen is in **Testing** status, authorizations (including refresh tokens) expire after seven days. If uploads start saying `"saved_to": "local"` with a `drive_error`, run `get_drive_token.py` again and update `GOOGLE_REFRESH_TOKEN` in Render. Moving the consent screen to *In production* avoids this, but check Google's current rules for your account type first.
- **Keep the token secret.** Anyone with `UPLOAD_TOKEN` can add images to your Drive, and anyone with the Google values can act on the app's files. Never commit them, and set `UPLOAD_TOKEN` on Render (without it, anyone who finds the URL can upload).
- **Drive space:** uploads count toward the authorizing account's storage (your team has about 3 GB free). Uploads are limited to 5 MB each, JPEG or PNG only.
- **If Drive fails,** the server saves the image locally and reports `drive_error`, so a photo is not lost, but Render's local disk is temporary.
- **Privacy:** plate images are personal data. Share the Drive folder only with the team, and delete uploads after training.
- **Colab account:** open Colab with the **same Google account** that authorized the server (or share the folder with the teammate who trains).
 
### Using the uploads in Colab
In `MACLRN_resnet18_training.ipynb`, set `INCLUDE_UPLOADS = True` in the uploads cell. It copies `MACLRN-uploads/private` and `public` into the **training** set only. Keep `val/` and `test/` fixed, so v1 and v2 are compared fairly. Images in `unlabeled/` need a human label first (move them into `private/` or `public/` after checking).

### Not done yet

1. **Connect the Flutter app to the server.** Put the Render URL in the app, call `/health` first, then `/predict`. Use the HTTPS URL from Render (Android blocks plain `http://` by default).
2. **Train the classifier** and export it to ONNX.
3. **Add the model to the server:** copy `classifier.onnx` (and `config.json`) into `server/models/latest/`, commit, and redeploy. Then `/health` shows `"model_loaded": true`.
