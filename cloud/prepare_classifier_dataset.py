#!/usr/bin/env python3
"""Convert a YOLO detection dataset into cropped PUBLIC/PRIVATE classification images.

Expected input layout (Roboflow YOLOv8 export):
  dataset_root/data.yaml
  dataset_root/train/images, dataset_root/train/labels
  dataset_root/valid/images, dataset_root/valid/labels
  dataset_root/test/images,  dataset_root/test/labels

Government plates are skipped. Original split membership is preserved.
"""
from pathlib import Path
import argparse
import csv
import sys

import cv2
import yaml

IMAGE_EXTS = {".jpg", ".jpeg", ".png", ".bmp", ".webp", ".tif", ".tiff"}
SPLITS = ("train", "valid", "test")
KEEP = {"private": "private", "public": "public"}


def class_map_from_yaml(data):
    names = data.get("names")
    if isinstance(names, list):
        return {i: str(name).strip().lower() for i, name in enumerate(names)}
    if isinstance(names, dict):
        return {int(i): str(name).strip().lower() for i, name in names.items()}
    raise ValueError("data.yaml must contain 'names' as a list or numeric-keyed mapping.")


def find_label_file(labels_dir: Path, image_path: Path):
    return labels_dir / f"{image_path.stem}.txt"



def crop_box(image, coordinates, margin):
    """
    Crop an image using normalized YOLO coordinates.

    Supports:
      - YOLO detection: x_center, y_center, width, height
      - YOLO segmentation: x1, y1, x2, y2, ... polygon points
    """
    h, w = image.shape[:2]

    if len(coordinates) == 4:
        # Standard YOLO bounding box
        xc, yc, bw, bh = coordinates

        x1 = (xc - bw / 2) * w
        y1 = (yc - bh / 2) * h
        x2 = (xc + bw / 2) * w
        y2 = (yc + bh / 2) * h

    elif len(coordinates) >= 6 and len(coordinates) % 2 == 0:
        # YOLO segmentation polygon
        points = [
            (coordinates[i] * w, coordinates[i + 1] * h)
            for i in range(0, len(coordinates), 2)
        ]

        xs = [point[0] for point in points]
        ys = [point[1] for point in points]

        x1 = min(xs)
        y1 = min(ys)
        x2 = max(xs)
        y2 = max(ys)

    else:
        return None

    # Add margin around the crop
    dx = (x2 - x1) * margin
    dy = (y2 - y1) * margin

    x1 = max(0, int(round(x1 - dx)))
    y1 = max(0, int(round(y1 - dy)))
    x2 = min(w, int(round(x2 + dx)))
    y2 = min(h, int(round(y2 + dy)))

    if x2 <= x1 or y2 <= y1:
        return None

    return image[y1:y2, x1:x2]



def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("dataset_root", type=Path, help="Folder containing data.yaml and YOLO split folders")
    parser.add_argument("--output", type=Path, default=Path("classification_dataset"))
    parser.add_argument("--margin", type=float, default=0.10, help="Extra crop margin as a fraction of box size (default: 0.10)")
    args = parser.parse_args()

    root = args.dataset_root.expanduser().resolve()
    output = args.output.expanduser().resolve()
    yaml_path = root / "data.yaml"
    if not yaml_path.is_file():
        sys.exit(f"ERROR: Cannot find {yaml_path}. Pass the folder containing data.yaml.")
    if args.margin < 0 or args.margin > 1:
        sys.exit("ERROR: --margin must be between 0 and 1.")

    with yaml_path.open("r", encoding="utf-8") as f:
        data = yaml.safe_load(f) or {}
    class_names = class_map_from_yaml(data)
    print("Class IDs found in data.yaml:")
    for class_id, name in sorted(class_names.items()):
        print(f"  {class_id}: {name}")

    private_ids = {i for i, name in class_names.items() if name == "private"}
    public_ids = {i for i, name in class_names.items() if name == "public"}
    government_ids = {i for i, name in class_names.items() if "government" in name}
    if not private_ids or not public_ids:
        sys.exit("ERROR: Could not identify both 'private' and 'public' classes in data.yaml. Do not guess class IDs; check the names above.")

    counts = {split: {"private": 0, "public": 0, "government_skipped": 0, "other_skipped": 0, "missing_labels": 0, "bad_rows": 0} for split in SPLITS}
    manifest_path = output / "manifest.csv"
    output.mkdir(parents=True, exist_ok=True)

    with manifest_path.open("w", newline="", encoding="utf-8") as csvfile:
        writer = csv.DictWriter(csvfile, fieldnames=["split", "class_name", "output_image", "source_image", "class_id"])
        writer.writeheader()

        for split in SPLITS:
            images_dir = root / split / "images"
            labels_dir = root / split / "labels"
            # Roboflow's conventional validation directory is named 'valid'.
            if split == "valid" and not images_dir.exists():
                images_dir = root / "val" / "images"
                labels_dir = root / "val" / "labels"
            if not images_dir.is_dir():
                print(f"WARNING: Missing {images_dir}; skipping this split.")
                continue
            if not labels_dir.is_dir():
                print(f"WARNING: Missing {labels_dir}; skipping this split.")
                continue

            for image_path in sorted(p for p in images_dir.iterdir() if p.suffix.lower() in IMAGE_EXTS):
                label_path = find_label_file(labels_dir, image_path)
                if not label_path.is_file():
                    counts[split]["missing_labels"] += 1
                    continue
                image = cv2.imread(str(image_path))
                if image is None:
                    print(f"WARNING: Could not read image: {image_path}")
                    counts[split]["bad_rows"] += 1
                    continue

                try:
                    lines = label_path.read_text(encoding="utf-8").splitlines()
                except OSError:
                    counts[split]["bad_rows"] += 1
                    continue

                object_index = 0
                for line_number, line in enumerate(lines, start=1):
                    parts = line.strip().split()
                    if not parts:
                        continue
                    
                    if len(parts) < 5:
                        counts[split]["bad_rows"] += 1
                        continue

                    try:
                        class_id = int(float(parts[0]))
                        coordinates = list(map(float, parts[1:]))
                    except ValueError:
                        counts[split]["bad_rows"] += 1
                        continue
                    if class_id in government_ids:
                        counts[split]["government_skipped"] += 1
                        continue
                    if class_id in private_ids:
                        class_name = "private"
                    elif class_id in public_ids:
                        class_name = "public"
                    else:
                        counts[split]["other_skipped"] += 1
                        continue
                    if (
                        len(coordinates) < 4
                        or len(coordinates) % 2 != 0
                        or not all(0 <= value <= 1 for value in coordinates)
                    ):
                        counts[split]["bad_rows"] += 1
                        continue

                    crop = crop_box(image, coordinates, args.margin)

                    if crop is None or crop.size == 0:
                        counts[split]["bad_rows"] += 1
                        continue

                    object_index += 1
                    out_dir = output / split / class_name
                    out_dir.mkdir(parents=True, exist_ok=True)
                    out_name = f"{image_path.stem}_obj{object_index:03d}.jpg"
                    out_path = out_dir / out_name
                    if not cv2.imwrite(str(out_path), crop):
                        counts[split]["bad_rows"] += 1
                        continue
                    counts[split][class_name] += 1
                    writer.writerow({
                        "split": split,
                        "class_name": class_name,
                        "output_image": str(out_path.relative_to(output)),
                        "source_image": str(image_path.relative_to(root)),
                        "class_id": class_id,
                    })

    print("\nDataset preparation summary (number of cropped plates):")
    total = {"private": 0, "public": 0}
    for split in SPLITS:
        c = counts[split]
        print(f"{split:>5}: private={c['private']}, public={c['public']}, government skipped={c['government_skipped']}, other skipped={c['other_skipped']}, missing labels={c['missing_labels']}, malformed={c['bad_rows']}")
        total["private"] += c["private"]
        total["public"] += c["public"]
    print(f"TOTAL: private={total['private']}, public={total['public']}")
    print(f"\nOutput: {output}")
    print(f"Manifest: {manifest_path}")
    if not total["private"] or not total["public"]:
        print("WARNING: One class has no crops. Check data.yaml class names and annotation files before training.")
    print("Note: original train/valid/test splits were preserved; no images were randomly reassigned.")


if __name__ == "__main__":
    main()
