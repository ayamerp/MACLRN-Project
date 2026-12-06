# Plate Detector (Tier 1)

YOLOv8n that finds Philippine license plates in a photo. Runs on the phone; the cropped plate is sent to the cloud classifier (public/private).

## Data
"enbor-eda article 2 v3" by 2014 Series License Plate, Roboflow Universe (CC BY 4.0).
2,283 Philippine images (1,903 train / 167 val / 213 test). Classes government/private/public merged into one "plate" class (`single_cls=True`).

## Training
- Base: `yolov8n.pt` (COCO pretrained), 30 epochs, imgsz 640, batch 32, Colab T4 (~17 min)
- Notebook: `plate_detector.ipynb`

## Test results (213 images, 217 plates)
| Model | Precision | Recall | mAP50 | mAP50-95 |
|---|---|---|---|---|
| PyTorch (`best.pt`) | 0.999 | 0.991 | 0.999 | 0.913 |
| `detector.onnx` | 1.000 | 0.991 | 0.998 | 0.913 |
| `detector.tflite` | 1.000 | 0.991 | 0.998 | 0.913 |

## Using the model (`models/detector.onnx` or `models/detector.tflite`)
**Input (both):** `[1, 3, 640, 640]` float32, RGB, values 0-1 (channels first).
Resize keeping aspect ratio, pad the rest with gray (114/255) to 640x640 (letterbox).

**Output (both):** `[1, 5, 8400]` → for each of 8400 candidates: `cx, cy, w, h, conf` (in 640x640 pixels).

**Steps:**
1. Take the candidate with the highest `conf`; ignore if `conf < 0.25`.
2. Undo the letterbox (subtract padding, divide by scale) to get original-image coordinates.
3. Crop the box with ~10% extra margin on each side.
4. Send the crop to the cloud classifier.
