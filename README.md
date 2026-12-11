# Philippine Plate Number Classification

**Course:** MAC-LRN (1T2627) – Machine Learning\
**Instructor:** Dr. Ann Franchesca Laguna\
**Project:** End-of-Term Project – Multi-Tier Machine Learning System

## Team Members

| Name | Role / Contribution |
|------|---------------------|
| Coluso, Zen Matthew | AI Training, Testing, and Creation in the Cloud, ACM Paper, Data Collection|
| Corpuz, Hannah Francesca | Spearheaded AI Flutter App, Upload and Camera functionality in app, Data Collection, Creation of AI App proper, Test and Debugging |
| Narito, Ivan Christian | AI Training, Testing, and Creation of Detector and Classifier in Mobile, ACM Paper, Data Collection |
| Pangan, Aaliyah Maxine Rochelle | Cloud and Server Connection and Storage functionality, Data Collection, ACM Paper |
| Zulueta, Isha Daphne | Connect and Upload from Mobile to Cloud, Data Collection, ACM Paper|

---

## 1. Problem

Manually identifying whether a vehicle is for **private** or **public** use is complicated because the Philippines uses multiple license plate formats across different generations. Older and newer plate designs differ in layout, colors, and characters, making visual identification inconsistent and error-prone.

## 2. Proposed Solution

An image classification system that analyzes the visual features and color patterns of a vehicle's license plate to determine whether it belongs to a **public** or **private** vehicle, based on the more recent LTO plate format standards.

## 3. Data

- Open-source image datasets of Philippine license plates with private and public labelled.
- Additional images may be collected by team members manually to expand the dataset with live recent data for tier 1 models. 

| Dataset | Source | Notes |
|---------|--------|-------|
| License Plate Detection and Classifier Dataset | [RoboFlow](https://universe.roboflow.com/2014-series-license-plate/enbor-eda-article-2-v3) | _ph local_ |

Splits: 2,283 images total for the detector (1,903 train / 167 val / 213 test). The classifier uses cropped plates from the same annotations (1,771 crops: 1,517 train / 91 val / 163 test). Government plates are excluded from the classifier.

## 4. System Architecture

This project integrates two computing environments:

| Tier | Environment | Responsibility |
|------|-------------|----------------|
| **Tier 1** | Mobile device (Flutter app; Android is the tested target) | Capture the image; detect and crop the plate; classify it on the device; show the result; let the person confirm or correct; upload the confirmed label. |
| **Tier 2** | Cloud server (FastAPI on Render) + Google Drive + Google Colab | Ingest uploads into Google Drive; train a larger ResNet18 model in Colab; store and version the models. |

```
[Phone app, Tier 1]
  capture -> detect + crop (YOLOv8n, TFLite) -> classify (ResNet18, TFLite) -> show result
     -> human confirms / corrects -> upload crop + label + model guess + confidence
                                          |
                                          v
[Render server, Tier 2]  /predict (ONNX, placeholder until model added)
                         /upload  -> Google Drive  MACLRN-uploads/{private,public,unlabeled}
                                          |
                                          v
[Google Colab, Tier 2]  train ResNet18 -> evaluate vs current version -> better?
                         -> save versioned model + metrics -> copy to server / app
                                          |
                                          +--> updated model back to the phone (feedback loop)
```

**Frameworks:** Flutter with `tflite_flutter` (on device); PyTorch and torchvision for training; ONNX Runtime and FastAPI on the server; Google Drive API for storage.

## 5. Repository Structure

```
.
├── README.md
├── docs/              # Architecture diagram, report
├── detector/          # Tier 1: YOLOv8n plate detector (notebook, models)
├── cloud/             # Tier 2: classifier training and prediction
└── myaiapp/           # Flutter app (Tier 1)
    ├── lib/           # app code
    ├── assets/models/ # detector.tflite and classifier.tflite, bundled on the phone
    └── server/        # Tier 2: FastAPI server for Render (see server/README.md)
```

## 6. Getting Started locally

### 6.1 Run the Flutter app

1. Install Flutter: https://docs.flutter.dev/install
2. Install the Flutter extension in VS Code and restart VS Code.
3. Clone this repository and open the `myaiapp` folder.
4. Run:
   ```bash
   cd myaiapp
   flutter pub get
   flutter run
   ```
5. Pick a device from the device selector at the bottom right of VS Code.

**Notes**
- If Gradle fails, wait for the package install counter at the bottom of VS Code to finish, then retry.
- Windows Security may block some executables. Allow them when prompted.
- The app calls the deployed server at `https://maclrn-project.onrender.com` (set in `myaiapp/lib/services/api_service.dart`). To test against a local server, use the commented-out `http://127.0.0.1:8000` line instead.

### 6.2 Run the server locally (Tier 2)

```bash
cd myaiapp/server
pip install -r requirements.txt
cp .env-example.txt .env        # then fill in the values (see server/README.md)
uvicorn main:app --reload
```

Open `http://127.0.0.1:8000/docs` to try the endpoints.

## 7. Deployment (Render, free tier)

Deployed as a Render web service. Settings:

| Setting | Value |
|---------|-------|
| Root Directory | `myaiapp/server` |
| Build Command | `pip install -r requirements.txt` |
| Start Command | `uvicorn main:app --host 0.0.0.0 --port $PORT` |
| Health Check Path | `/health` |
| Environment variables | `PYTHON_VERSION=3.12`, `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`, `GOOGLE_REFRESH_TOKEN`, `UPLOAD_TOKEN` |

Live URL: https://maclrn-project.onrender.com (check `/health`).

**Free-tier limits:** the service sleeps after about 15 minutes idle, so the first request can take about a minute. Open `/health` before a demo. Memory is about 512 MB, which is why the server uses ONNX Runtime rather than PyTorch. Files saved locally on the server are temporary.

Google Drive setup (OAuth refresh token, folder layout, token expiry) is in [`myaiapp/server/README.md`](myaiapp/server/README.md).

## 8. API

| Endpoint | Purpose |
|----------|---------|
| `GET /health` | Server status, whether a model is loaded, whether Drive uploads are configured |
| `POST /predict` | Plate crop in, `label` (`private` / `public` / `unknown`) and `confidence` out |
| `POST /upload` | Confirmed label plus crop, saved to Drive. Requires header `X-Upload-Token`. JPEG or PNG, max 5 MB |

`unknown` means the model is not confident enough. The app should show "Check manually." While no model file is on the server, `/predict` returns a placeholder with `"placeholder": true`.

## 9. Deliverables

- [x] Public Git repository
- [x] Project report (PDF, 5–7 pages, ACM format)
- [x] Final demonstration (15 minutes)

**App demo videos**
1. Detect and Classify via Upload: https://drive.google.com/file/d/1GMlNz7EA4So4ArPREDpVrrp3rTRQYKnM/view?usp=sharing
2. Detect and Classify via Camera Pic: https://drive.google.com/file/d/1hr9lWt-vOrUH_Ptq6kOr91UWwZc00KqS/view?usp=sharing

## 10. License

The MIT License (MIT)

Copyright (c) 2026 MAC-LRN (1T2627) Group, College of Computer Studies, De La Salle University

Permission is hereby granted, free of charge, to any person obtaining a copy 
of this software and associated documentation files (the "Software"), to deal 
in the Software without restriction, including without limitation the rights 
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell 
copies of the Software, and to permit persons to whom the Software is 
furnished to do so, subject to the following conditions: 

The above copyright notice and this permission notice shall be included in all 
copies or substantial portions of the Software. 

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR 
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, 
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE 
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER 
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, 
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE 
SOFTWARE.
