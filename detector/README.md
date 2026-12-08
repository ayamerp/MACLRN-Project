# Plate Detector (Tier 1): HOG + linear SVM

Classical machine-learning detector (no deep learning) that finds Philippine license plates in a photo. Runs on the phone; the cropped plate is sent to the cloud classifier (public/private).

## Data
- Training: "enbor-eda article 2 v3" by 2014 Series License Plate, Roboflow Universe (CC BY 4.0). 2,283 Philippine images (1,903 train / 167 val / 213 test). Classes government/private/public merged into one "plate" class.
- External check: "Philippine license plates" by University of Southeastern Philippines, Roboflow Universe (63 images, never used in training).

## Method
1. **Features:** HOG (Histogram of Oriented Gradients): 8x8-pixel cells, 9 orientation bins, 2x2-cell blocks, L2-normalized.
2. **Two window shapes**, each with its own linear SVM: 96x32 (wide car plates) and 64x40 (motorcycle / angled plates).
3. **Sliding window** over 22 image scales (plates from 3.8% up to 100% of photo width, so close-ups are covered); photo resized to 640 px wide.
4. **Hard-negative mining:** 2 rounds.
5. **Re-ranker:** a second linear SVM re-scores the top 10 boxes per shape using HOG (64x32 crop) + HSV color histogram (12 hue, 4 saturation, 4 value bins) + first-stage score + box aspect ratio. Highest score = the plate.

## Results
| Test set | Images | Precision | Recall | mAP50 | Top-1 correct |
|---|---|---|---|---|---|
| PH test | 213 | 0.361 | 0.770 | 0.649 | 0.676 |
| USEP external | 63 | 0.304 | 0.567 | 0.476 | 0.508 |

- **Top-1 correct:** share of photos where the single best box is the plate (IoU >= 0.5). This is what the app uses.
- Precision / recall are counted at re-ranker score > 0.

### Where it misses (PH test, 213 photos)
| Group | Photos | Hit rate |
|---|---|---|
| Plate < 5% of photo width | 26 | 0.62 |
| Plate 5-10% | 72 | 0.61 |
| Plate 10-25% | 110 | 0.73 |
| Plate > 25% (close-up) | 5 | 0.80 |
| Squarish plate (ratio < 1.6) | 56 | 0.66 |
| Wide plate (ratio >= 1.6) | 157 | 0.68 |

- Most misses land on other text-like rectangles: jeepney decorations and signage, taxi roof signs, store signs.
- Best-box score averages 1.75 on hits vs 0.68 on misses, so a low score can trigger "not sure, retake photo".

## Model file: `models/detector_svm.json` (~31 KB)
| Key | Meaning |
|---|---|
| `img_w` | photo width before scanning (640) |
| `cell`, `bins` | HOG cell size (8) and orientation bins (9) |
| `scales` | image scales to scan |
| `shapes` | window sizes `[w, h]` |
| `filters` | one `{w, b}` per shape; `w` is `(h/8-1) x (w/8-1) x 36`, row-major |
| `proposals_per_shape`, `nms_iou` | 10 boxes per shape, NMS overlap 0.3 |
| `rerank` | `{size, color_size, w, b}` for the re-ranker |

## Using it in the app
1. Resize the photo to 640 px wide and convert to grayscale.
2. For each scale: resize, compute HOG blocks, slide both filters (score = w . blocks + b).
3. Keep the top 10 boxes per shape after NMS (IoU 0.3).
4. Re-score each box with the re-ranker; pick the highest.
5. Map the box back to the original photo, crop with ~10% margin, send the crop to the cloud classifier.

Reference implementation: `hog_blocks`, `scan`, `rfeat`, `predict` in `plate_detector_hog.ipynb`.

## Limitations
- Weaker on small or distant plates, and confused by plate-like signs and decorations.
- About 1 second per photo on a CPU.
