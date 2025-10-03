import os
import numpy as np
from tensorflow.keras.preprocessing.image import ImageDataGenerator, load_img, img_to_array
from tensorflow.keras.models import load_model
from sklearn.metrics import classification_report, confusion_matrix
import json

IMG_SIZE = (224, 224)
MODEL_PATH = 'model_mobilenet/best_model.h5'
LABEL_MAP_PATH = 'model_mobilenet/label_map.json'
TEST_DIR = 'test'  

print("[INFO] Memuat model...")
model = load_model(MODEL_PATH)

print("[INFO] Memuat label map...")
with open(LABEL_MAP_PATH, 'r') as f:
    label_map = json.load(f)
class_names = list(label_map.keys())

def evaluate_model():
    print("\n[INFO] Evaluasi model pada folder test...")

    test_datagen = ImageDataGenerator(rescale=1./255)
    test_generator = test_datagen.flow_from_directory(
        TEST_DIR,
        target_size=IMG_SIZE,
        batch_size=1,
        class_mode='categorical',
        shuffle=False
    )

    y_true = test_generator.classes
    Y_pred = model.predict(test_generator)
    y_pred = np.argmax(Y_pred, axis=1)

    print("\nClassification Report:")
    print(classification_report(y_true, y_pred, target_names=class_names))

    print("Confusion Matrix:")
    print(confusion_matrix(y_true, y_pred))

def predict_single_image(img_path):
    print(f"\n[INFO] Memprediksi gambar: {img_path}")

    img = load_img(img_path, target_size=IMG_SIZE)
    img_array = img_to_array(img) / 255.0
    img_array = np.expand_dims(img_array, axis=0)

    prediction = model.predict(img_array)
    predicted_index = np.argmax(prediction)
    predicted_label = class_names[predicted_index]
    confidence = prediction[0][predicted_index]

    print(f"Prediksi: {predicted_label} ({confidence*100:.2f}%)")
    print("Detail probabilitas setiap kelas:")
    for i, prob in enumerate(prediction[0]):
        print(f" - {class_names[i]}: {prob*100:.2f}%")

if __name__ == '__main__':
    evaluate_model()
