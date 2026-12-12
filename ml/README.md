# NearBuy meal model

Recognizes 10 Egyptian meals from a photo, on the phone (no server):
mahshi, koshari, molokhia, ful medames, ta'meya, fattah, macarona bechamel,
hawawshi, mesaqa'a, feteer meshaltet.

The app (`lib/pages/ai.dart`) runs `assets/models/meals.tflite` and then lists
that meal's ingredients from `lib/data/meals.dart`, matched to the Products table.

## Retrain

```powershell
python -m venv ml\.venv
ml\.venv\Scripts\python.exe -m pip install "tensorflow==2.19.*" pillow ddgs requests imagehash
cd ml
.venv\Scripts\python.exe download_images.py      # photos -> dataset/raw/<meal>/
# review the photos, copy the good ones to dataset/clean/<meal>/
.venv\Scripts\python.exe train.py                 # writes assets/models/meals.tflite + meal_labels.txt
```

- Model: MobileNetV3-Large (ImageNet) fine-tuned, input 224x224 RGB 0-255.
- First version: 903 cleaned photos, 92% accuracy on held-out photos.
- To add a meal: add it to `meals.py` and `lib/data/meals.dart`, collect photos, retrain.
- Downloaded photos belong to their owners: use them for training only, don't publish them.
