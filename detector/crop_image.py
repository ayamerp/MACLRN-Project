import cv2
import numpy as np
import onnxruntime as ort


class NoPlateDetectedError(Exception):
    """Raised when no license plate is found with sufficient confidence."""


def letterbox(img: np.ndarray, new_shape=(640, 640), color=(114, 114, 114)):
    """Resize image with aspect ratio preserved and padding."""
    shape = img.shape[:2]  # (height, width)
    scale = min(new_shape[0] / shape[0], new_shape[1] / shape[1])
    new_unpad = (int(round(shape[1] * scale)), int(round(shape[0] * scale)))

    dw = (new_shape[1] - new_unpad[0]) / 2
    dh = (new_shape[0] - new_unpad[1]) / 2

    if shape[::-1] != new_unpad:
        img = cv2.resize(img, new_unpad, interpolation=cv2.INTER_LINEAR)

    top, bottom = int(round(dh - 0.1)), int(round(dh + 0.1))
    left, right = int(round(dw - 0.1)), int(round(dw + 0.1))
    img = cv2.copyMakeBorder(img, top, bottom, left, right, cv2.BORDER_CONSTANT, value=color)
    return img, scale, left, top


def crop_license_plate(
    image_path: str,
    session: ort.InferenceSession,
    conf_threshold: float = 0.4,
    iou_threshold: float = 0.5,
    pad_ratio: float = 0.05,
) -> np.ndarray:
    orig = cv2.imread(image_path)
    if orig is None:
        raise ValueError("Could not read image. Please provide a valid photo.")

    orig_h, orig_w = orig.shape[:2]
    input_name = session.get_inputs()[0].name
    _, _, in_h, in_w = session.get_inputs()[0].shape
    in_h = in_h if isinstance(in_h, int) else 640
    in_w = in_w if isinstance(in_w, int) else 640

    # Preprocess
    padded, scale, pad_x, pad_y = letterbox(orig, (in_h, in_w))
    rgb = cv2.cvtColor(padded, cv2.COLOR_BGR2RGB)
    blob = rgb.transpose(2, 0, 1)[None].astype(np.float32) / 255.0

    # Inference -> typical YOLOv8/v11 output shape: (1, 4 + num_classes, N)
    preds = session.run(None, {input_name: blob})[0]
    preds = np.squeeze(preds, axis=0).T  # (N, 4 + num_classes)

    if preds.size == 0:
        raise NoPlateDetectedError("No license plate detected. Please take a clearer photo.")

    boxes_cxcywh = preds[:, :4]
    class_scores = preds[:, 4:]
    max_scores = np.max(class_scores, axis=1)

    mask = max_scores >= conf_threshold
    boxes_cxcywh = boxes_cxcywh[mask]
    scores = max_scores[mask]

    if len(boxes_cxcywh) == 0:
        raise NoPlateDetectedError("No license plate detected. Please upload a new photo.")

    # Convert (cx, cy, w, h) -> (x1, y1, w, h) for NMSBoxes
    x1 = boxes_cxcywh[:, 0] - boxes_cxcywh[:, 2] / 2
    y1 = boxes_cxcywh[:, 1] - boxes_cxcywh[:, 3] / 2
    w = boxes_cxcywh[:, 2]
    h = boxes_cxcywh[:, 3]
    boxes_xywh = np.stack([x1, y1, w, h], axis=1).tolist()

    indices = cv2.dnn.NMSBoxes(boxes_xywh, scores.tolist(), conf_threshold, iou_threshold)
    if len(indices) == 0:
        raise NoPlateDetectedError("No license plate detected. Please try another photo.")

    # Pick highest-confidence box after NMS
    best_idx = int(indices.flatten()[0])
    bx, by, bw, bh = boxes_xywh[best_idx]

    # Map back from letterboxed input space to original image coordinates
    x_min = (bx - pad_x) / scale
    y_min = (by - pad_y) / scale
    x_max = (bx + bw - pad_x) / scale
    y_max = (by + bh - pad_y) / scale

    # Optional margin so plate edges/characters aren't clipped
    box_w = x_max - x_min
    box_h = y_max - y_min
    x_min = max(0, int(round(x_min - box_w * pad_ratio)))
    y_min = max(0, int(round(y_min - box_h * pad_ratio)))
    x_max = min(orig_w, int(round(x_max + box_w * pad_ratio)))
    y_max = min(orig_h, int(round(y_max + box_h * pad_ratio)))

    if x_max <= x_min or y_max <= y_min:
        raise NoPlateDetectedError("Detected region is invalid. Please provide a new photo.")

    return orig[y_min:y_max, x_min:x_max]