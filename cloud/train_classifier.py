
import os
import torch
import torch.nn as nn
import torch.optim as optim

from torchvision import datasets, transforms, models
from torch.utils.data import DataLoader, WeightedRandomSampler
from sklearn.metrics import classification_report, confusion_matrix
from sklearn.utils.class_weight import compute_class_weight
import numpy as np

# -----------------------------
# 1. CONFIGURATION
# -----------------------------

DATA_DIR = "classification_dataset"
MODEL_DIR = "models"

EPOCHS = 15
BATCH_SIZE = 32
LEARNING_RATE = 0.0001

os.makedirs(MODEL_DIR, exist_ok=True)

# -----------------------------
# 2. DEVICE SELECTION
# -----------------------------

if torch.backends.mps.is_available():
    device = torch.device("mps")
elif torch.cuda.is_available():
    device = torch.device("cuda")
else:
    device = torch.device("cpu")

print("Using device:", device)

# -----------------------------
# 3. IMAGE TRANSFORMS
# -----------------------------

normalize = transforms.Normalize(
    mean=[0.485, 0.456, 0.406],
    std=[0.229, 0.224, 0.225]
)

train_transforms = transforms.Compose([
    transforms.Resize((256, 256)),
    transforms.RandomCrop(224),
    transforms.RandomRotation(5),
    transforms.ColorJitter(
        brightness=0.15,
        contrast=0.15,
        saturation=0.10
    ),
    transforms.ToTensor(),
    normalize
])

eval_transforms = transforms.Compose([
    transforms.Resize((224, 224)),
    transforms.ToTensor(),
    normalize
])

# -----------------------------
# 4. LOAD DATASETS
# -----------------------------

train_dataset = datasets.ImageFolder(
    os.path.join(DATA_DIR, "train"),
    transform=train_transforms
)

valid_dataset = datasets.ImageFolder(
    os.path.join(DATA_DIR, "valid"),
    transform=eval_transforms
)

test_dataset = datasets.ImageFolder(
    os.path.join(DATA_DIR, "test"),
    transform=eval_transforms
)

print("Classes:", train_dataset.classes)
print("Training images:", len(train_dataset))
print("Validation images:", len(valid_dataset))
print("Testing images:", len(test_dataset))

# Ensure every split uses the same class order
assert train_dataset.class_to_idx == valid_dataset.class_to_idx
assert train_dataset.class_to_idx == test_dataset.class_to_idx

# -----------------------------
# 5. HANDLE CLASS IMBALANCE
# -----------------------------

class_weights = compute_class_weight(
    class_weight="balanced",
    classes=np.unique(train_dataset.targets),
    y=train_dataset.targets
)

class_weights = torch.tensor(
    class_weights,
    dtype=torch.float32
).to(device)

# -----------------------------
# 6. DATA LOADERS
# -----------------------------

train_loader = DataLoader(
    train_dataset,
    batch_size=BATCH_SIZE,
    shuffle=True,
    num_workers=0
)

valid_loader = DataLoader(
    valid_dataset,
    batch_size=BATCH_SIZE,
    shuffle=False,
    num_workers=0
)

test_loader = DataLoader(
    test_dataset,
    batch_size=BATCH_SIZE,
    shuffle=False,
    num_workers=0
)

# -----------------------------
# 7. LOAD RESNET18
# -----------------------------

weights = models.ResNet18_Weights.DEFAULT

model = models.resnet18(weights=weights)

# Replace original 1000-class output layer
model.fc = nn.Linear(
    model.fc.in_features,
    2
)

model = model.to(device)

criterion = nn.CrossEntropyLoss(
    weight=class_weights
)

optimizer = optim.Adam(
    model.parameters(),
    lr=LEARNING_RATE
)

# -----------------------------
# 8. TRAINING FUNCTION
# -----------------------------

def train_one_epoch():
    model.train()

    running_loss = 0.0
    correct = 0
    total = 0

    for images, labels in train_loader:
        images = images.to(device)
        labels = labels.to(device)

        optimizer.zero_grad()

        outputs = model(images)
        loss = criterion(outputs, labels)

        loss.backward()
        optimizer.step()

        running_loss += loss.item() * images.size(0)

        predictions = outputs.argmax(dim=1)
        correct += (predictions == labels).sum().item()
        total += labels.size(0)

    return running_loss / total, correct / total


# -----------------------------
# 9. VALIDATION FUNCTION
# -----------------------------

def validate():
    model.eval()

    running_loss = 0.0
    correct = 0
    total = 0

    with torch.no_grad():
        for images, labels in valid_loader:
            images = images.to(device)
            labels = labels.to(device)

            outputs = model(images)
            loss = criterion(outputs, labels)

            running_loss += loss.item() * images.size(0)

            predictions = outputs.argmax(dim=1)
            correct += (predictions == labels).sum().item()
            total += labels.size(0)

    return running_loss / total, correct / total


# -----------------------------
# 10. TRAINING LOOP
# -----------------------------

best_accuracy = -1.0
best_model_path = os.path.join(
    MODEL_DIR,
    "best_model.pth"
)

for epoch in range(EPOCHS):

    train_loss, train_accuracy = train_one_epoch()
    valid_loss, valid_accuracy = validate()

    print(
        f"Epoch [{epoch + 1}/{EPOCHS}] "
        f"Train Loss: {train_loss:.4f} "
        f"Train Acc: {train_accuracy:.4f} "
        f"Valid Loss: {valid_loss:.4f} "
        f"Valid Acc: {valid_accuracy:.4f}"
    )

    if valid_accuracy > best_accuracy:
        best_accuracy = valid_accuracy

        torch.save({
            "model_state_dict": model.state_dict(),
            "class_names": train_dataset.classes,
            "class_to_idx": train_dataset.class_to_idx,
            "image_size": 224
        }, best_model_path)

        print("Best model saved!")

print("\nTraining complete.")
print("Best validation accuracy:", best_accuracy)

# -----------------------------
# 11. TEST BEST MODEL
# -----------------------------

checkpoint = torch.load(
    best_model_path,
    map_location=device,
    weights_only=True
)

model.load_state_dict(checkpoint["model_state_dict"])
model.eval()

all_predictions = []
all_labels = []

with torch.no_grad():
    for images, labels in test_loader:

        images = images.to(device)

        outputs = model(images)
        predictions = outputs.argmax(dim=1)

        all_predictions.extend(predictions.cpu().numpy())
        all_labels.extend(labels.numpy())

print("\nClassification Report:")
print(classification_report(
    all_labels,
    all_predictions,
    target_names=train_dataset.classes,
    zero_division=0
))

print("Confusion Matrix:")
print(confusion_matrix(all_labels, all_predictions))
