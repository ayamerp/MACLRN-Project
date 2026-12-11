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

- Open-source image datasets of Philippine license plates, including both older and current formats.
- Additional images may be collected through the Tier 1 device to expand the training set.
- Large datasets are **not** stored in this repository (see `.gitignore`). Download instructions are in [`data/README.md`](data/README.md).

| Dataset | Source | Notes |
|---------|--------|-------|
| License Plate Detection and Classifier Dataset | [RoboFlow]([https://www.kaggle.com/datasets/fareselmenshawii/license-plate-dataset](https://universe.roboflow.com/2014-series-license-plate/enbor-eda-article-2-v3?fbclid=IwY2xjawWI9SxleHRuA2FlbQIxMABwZG9mBWJyaWQRMU53dEZrcHpFWFhBdFhFdTdzcnRjBmFwcF9pZBAyMjIwMzkxNzg4MjAwODkyAAEfbtr227yJZY5oQQIV2trGrTTrHochjbe32DORBqvvErDWSq3Pstz0yZDYEQ8_aem_eDoV0Bkue-yw-8HVN1bz5Q)) | _ph local_ |

## 4. System Architecture

This project integrates two computing environments:

| Tier | Environment | Responsibility |
|------|-------------|----------------|
| **Tier 1** | Edge / Mobile | Capture plate images and run a lightweight pre-trained model for real-time public/private inference. Optionally upload images for retraining. |
| **Tier 2** | Cloud / Edge server | Ingest data from Tier 1, train a more complex classification model, and store/manage trained model versions for deployment back to Tier 1. |

```
[Camera / Mobile App]  --images-->  [Server / Cloud]
   Lightweight model                  Data ingestion
   Real-time inference                Model training
        ^                             Model storage
        |------ updated model --------|
```

> _Replace with the final architectural diagram (e.g., `docs/architecture.png`)._

**Frameworks (tentative):** _e.g., TensorFlow Lite on the edge/mobile, TensorFlow/PyTorch on the cloud_

## 5. Repository Structure

```
.
├── edge/            # Tier 1: on-device inference / data collection code
├── cloud/           # Tier 2: ingestion, training, model storage
├── models/          # Model configs (large binaries excluded)
├── data/            # Dataset instructions (no raw data committed)
├── docs/            # Architecture diagram, report, screenshots
├── .gitignore
└── README.md
```

## 6. Getting Started

```bash
# Clone the repository
git clone <repo-url>
cd <repo-name>

# Install dependencies
pip install -r requirements.txt
```

**Run Tier 2 (server/cloud):**
```bash
# TODO: add command
```

**Run Tier 1 (edge/mobile):**
```bash
# TODO: add command
```

## 7. Results

| Metric | Value |
|--------|-------|
| Accuracy | _TBD_ |
| Precision / Recall | _TBD_ |
| Inference latency (Tier 1) | _TBD_ |
| Model size (Tier 1) | _TBD_ |

## 8. Deliverables

- [x] Public Git repository
- [ ] Project report (PDF, 5–7 pages, ACM format)
- [ ] Final demonstration (15 minutes)

## 9. Contribution Guidelines

- Every team member must commit at least once.
- Use meaningful commit messages.
- For shared work, credit contributors in the commit message, e.g.:
  `Co-authored-by: Member 1 Name <email>`

## 10. License

_Add a license (e.g., MIT) or state that this repository is for academic use._

## 11. Run Flutter App on your Device:

1. Install and setup Flutter on your device via this link: https://docs.flutter.dev/install ,, (no need to download android stuff)
2. Install Flutter extension on VSCode (will need to restart VSCode after)
3. Clone Repo
4. Enter myaiapp folder via CLI
5. type in CLI: flutter pub get
6. VSCode should have a device selector at the bottom right, choose Phone API
7. type in CLI: flutter run (runs app)
8. If you wish to download the app (Optional): 
    - Access myaiapp folder via CLI
    - Run: flutter build apk --release
    - Locate app-release.apk via: build\app\outputs\flutter-apk\app-release.apk 
    - Send to phone either by cloud or USB (build is only in Android so far)
    - Download into phone


### Note 1: If gradle issue pops up, flutter package installs might not be complete yet. There should be a loading counter at the bottom to indicate if package installs are complete or not

### Note 2: Some of the executables may be blocked by windows security, will need to give permission for them to execute


**App Working Demo**

1. Detect and Classify via Upload: https://drive.google.com/file/d/1GMlNz7EA4So4ArPREDpVrrp3rTRQYKnM/view?usp=sharing
2. Detect and Classify via Camera Pic: https://drive.google.com/file/d/1hr9lWt-vOrUH_Ptq6kOr91UWwZc00KqS/view?usp=sharing
