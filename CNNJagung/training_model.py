import os
import numpy as np
import tensorflow as tf
from tensorflow.keras.preprocessing.image import ImageDataGenerator
from tensorflow.keras.models import Sequential
from tensorflow.keras.layers import Dense, Dropout, GlobalAveragePooling2D
from tensorflow.keras.optimizers import Adam
from tensorflow.keras.callbacks import EarlyStopping, ModelCheckpoint, ReduceLROnPlateau
from tensorflow.keras.applications import MobileNetV2
from tensorflow.keras.models import load_model
import json

data_dir = 'data'
model_save_dir = 'model_mobilenet'

if not os.path.exists(data_dir):
    raise FileNotFoundError(f"Folder dataset '{data_dir}' tidak ditemukan!")

IMG_SIZE = (224, 224)
BATCH_SIZE = 32
LEARNING_RATE = 0.001
EPOCHS = 50
VALIDATION_SPLIT = 0.2

datagen = ImageDataGenerator(
    rescale=1./255,
    rotation_range=30,
    zoom_range=0.2,
    width_shift_range=0.2,
    height_shift_range=0.2,
    horizontal_flip=True,
    brightness_range=[0.8, 1.2],
    shear_range=0.15,
    fill_mode='nearest',
    validation_split=VALIDATION_SPLIT
)

train_generator = datagen.flow_from_directory(
    data_dir,
    target_size=IMG_SIZE,
    batch_size=BATCH_SIZE,
    class_mode='categorical',
    shuffle=True,
    subset='training'
)

validation_generator = datagen.flow_from_directory(
    data_dir,
    target_size=IMG_SIZE,
    batch_size=BATCH_SIZE,
    class_mode='categorical',
    shuffle=False,
    subset='validation'
)

num_classes = len(train_generator.class_indices)
class_names = list(train_generator.class_indices.keys())
print(f"Ditemukan {num_classes} kelas:", class_names)

os.makedirs(model_save_dir, exist_ok=True)
with open(os.path.join(model_save_dir, "label_map.json"), "w") as f:
    json.dump(train_generator.class_indices, f, indent=4)

base_model = MobileNetV2(weights='imagenet', include_top=False, input_shape=(IMG_SIZE[0], IMG_SIZE[1], 3))
base_model.trainable = False  
model = Sequential([
    base_model,
    GlobalAveragePooling2D(),
    Dense(256, activation='relu'),
    Dropout(0.5),
    Dense(num_classes, activation='softmax')
])

model.compile(optimizer=Adam(learning_rate=LEARNING_RATE),
              loss='categorical_crossentropy',
              metrics=['accuracy'])

model.summary()

model_checkpoint_path = os.path.join(model_save_dir, 'best_model.h5')

callbacks = [
    ModelCheckpoint(filepath=model_checkpoint_path, save_best_only=True, monitor='val_accuracy', mode='max', verbose=1),
    EarlyStopping(monitor='val_loss', patience=8, restore_best_weights=True, verbose=1),
    ReduceLROnPlateau(monitor='val_loss', factor=0.2, patience=4, min_lr=1e-6, verbose=1)
]

print("\n[INFO] Memulai Pelatihan Model...")
history = model.fit(
    train_generator,
    validation_data=validation_generator,
    epochs=EPOCHS,
    callbacks=callbacks
)

print("\n[INFO] Evaluasi Model...")
best_model = load_model(model_checkpoint_path)
test_loss, test_accuracy = best_model.evaluate(validation_generator)

print(f"\n=============================================")
print(f"Hasil Evaluasi (Validation Set):")
print(f"   - Test Loss     : {test_loss:.4f}")
print(f"   - Test Accuracy : {test_accuracy * 100:.2f}%")
print(f"=============================================")
print(f"Model disimpan di: {model_checkpoint_path}")
