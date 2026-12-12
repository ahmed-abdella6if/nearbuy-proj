"""Train the 10-meal classifier and export it for the app.

Usage:  ml/.venv/Scripts/python.exe ml/train.py

Reads photos from ml/dataset/clean/<meal>/ (or ml/dataset/raw/ if there is no
clean folder), fine-tunes MobileNetV3 (pretrained on ImageNet), and writes:
  assets/models/meals.tflite      - the model the app runs on the phone
  assets/models/meal_labels.txt   - one meal key per line, in output order

Model input: 224x224 RGB, float32 pixel values 0-255 (no scaling needed).
Model output: 10 probabilities (softmax).
"""

from pathlib import Path

import numpy as np
import tensorflow as tf

from meals import MEALS

ROOT = Path(__file__).resolve().parent
PROJECT = ROOT.parent
DATA = ROOT / "dataset" / "clean"
if not DATA.exists():
    DATA = ROOT / "dataset" / "raw"
OUT = ROOT / "out"
ASSETS = PROJECT / "assets" / "models"
IMG = 224
BATCH = 32
SEED = 42
CLASSES = [m["key"] for m in MEALS]


def load():
    common = dict(
        labels="inferred",
        label_mode="int",
        class_names=CLASSES,
        image_size=(IMG, IMG),
        crop_to_aspect_ratio=True,  # center-crop like the app does
        batch_size=BATCH,
        validation_split=0.2,
        seed=SEED,
    )
    train = tf.keras.utils.image_dataset_from_directory(DATA, subset="training", **common)
    val = tf.keras.utils.image_dataset_from_directory(DATA, subset="validation", **common)
    return train, val


augment = tf.keras.Sequential(
    [
        tf.keras.layers.RandomFlip("horizontal"),
        tf.keras.layers.RandomRotation(0.08),
        tf.keras.layers.RandomZoom(0.15),
        tf.keras.layers.RandomTranslation(0.08, 0.08),
        tf.keras.layers.RandomContrast(0.15),
        tf.keras.layers.RandomBrightness(0.15, value_range=(0, 255)),
    ],
    name="augment",
)


def build():
    base = tf.keras.applications.MobileNetV3Large(
        input_shape=(IMG, IMG, 3),
        include_top=False,
        weights="imagenet",
        pooling="avg",
        include_preprocessing=True,  # takes raw 0-255 pixels
    )
    base.trainable = False
    inputs = tf.keras.Input((IMG, IMG, 3))
    x = base(inputs, training=False)
    x = tf.keras.layers.Dropout(0.3)(x)
    outputs = tf.keras.layers.Dense(len(CLASSES), activation="softmax")(x)
    return tf.keras.Model(inputs, outputs), base


def report(model, val):
    y_true, y_pred = [], []
    for xb, yb in val:
        y_true.extend(yb.numpy())
        y_pred.extend(np.argmax(model.predict(xb, verbose=0), axis=1))
    y_true, y_pred = np.array(y_true), np.array(y_pred)
    print(f"\nValidation accuracy: {np.mean(y_true == y_pred):.1%} on {len(y_true)} photos")
    for i, c in enumerate(CLASSES):
        mask = y_true == i
        if mask.any():
            wrong = {CLASSES[j]: int(np.sum(y_pred[mask] == j)) for j in range(len(CLASSES)) if j != i and np.sum(y_pred[mask] == j)}
            print(f"  {c:18s} {np.mean(y_pred[mask] == i):6.1%}  ({mask.sum()} photos)  confused with: {wrong or '-'}")
    return float(np.mean(y_true == y_pred))


def main():
    print("Photos from:", DATA)
    train, val = load()
    train = train.map(lambda x, y: (augment(x, training=True), y), num_parallel_calls=tf.data.AUTOTUNE)
    train = train.prefetch(tf.data.AUTOTUNE)
    val = val.cache().prefetch(tf.data.AUTOTUNE)

    model, base = build()
    stop = tf.keras.callbacks.EarlyStopping(monitor="val_accuracy", patience=4, restore_best_weights=True)

    print("\n-- Stage 1: train the new head --")
    model.compile(tf.keras.optimizers.Adam(1e-3), "sparse_categorical_crossentropy", metrics=["accuracy"])
    model.fit(train, validation_data=val, epochs=15, callbacks=[stop])

    print("\n-- Stage 2: fine-tune the top of MobileNetV3 --")
    base.trainable = True
    for layer in base.layers[:-50]:
        layer.trainable = False
    for layer in base.layers:
        if isinstance(layer, tf.keras.layers.BatchNormalization):
            layer.trainable = False
    model.compile(tf.keras.optimizers.Adam(1e-5), "sparse_categorical_crossentropy", metrics=["accuracy"])
    model.fit(train, validation_data=val, epochs=12, callbacks=[stop])

    acc = report(model, val)

    OUT.mkdir(exist_ok=True)
    model.save(OUT / "meals.keras")

    converter = tf.lite.TFLiteConverter.from_keras_model(model)
    converter.optimizations = [tf.lite.Optimize.DEFAULT]  # ~4x smaller, same accuracy in practice
    tflite = converter.convert()
    ASSETS.mkdir(parents=True, exist_ok=True)
    (ASSETS / "meals.tflite").write_bytes(tflite)
    (ASSETS / "meal_labels.txt").write_text("\n".join(CLASSES) + "\n", encoding="utf-8")
    print(f"\nWrote {ASSETS / 'meals.tflite'} ({len(tflite) / 1e6:.1f} MB), accuracy {acc:.1%}")

    # Check the exported model gives the same answers as the Keras one.
    interp = tf.lite.Interpreter(model_content=tflite)
    interp.allocate_tensors()
    inp, out = interp.get_input_details()[0], interp.get_output_details()[0]
    agree = total = 0
    for xb, _ in val.take(3):
        keras_pred = np.argmax(model.predict(xb, verbose=0), axis=1)
        for i in range(xb.shape[0]):
            interp.set_tensor(inp["index"], xb[i : i + 1].numpy().astype(np.float32))
            interp.invoke()
            agree += int(np.argmax(interp.get_tensor(out["index"])) == keras_pred[i])
            total += 1
    print(f"TFLite agrees with Keras on {agree}/{total} validation photos")


if __name__ == "__main__":
    main()
