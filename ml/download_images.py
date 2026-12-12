"""Download example photos for each meal into ml/dataset/raw/<meal>/.

Usage:  ml/.venv/Scripts/python.exe ml/download_images.py [--per-class 160]

Photos come from a public web image search. They belong to their owners:
use them only to train this project's model, and don't publish them.
"""

import argparse
import hashlib
import io
import time
from pathlib import Path

import imagehash
import requests
from ddgs import DDGS
from PIL import Image

from meals import MEALS

ROOT = Path(__file__).resolve().parent
RAW = ROOT / "dataset" / "raw"
HEADERS = {"User-Agent": "Mozilla/5.0 (training-data downloader)"}
MAX_BYTES = 6 * 1024 * 1024
MIN_SIDE = 160


def fetch(url: str) -> Image.Image | None:
    try:
        r = requests.get(url, headers=HEADERS, timeout=10, stream=True)
        if r.status_code != 200 or not r.headers.get("content-type", "").startswith("image/"):
            return None
        data = r.raw.read(MAX_BYTES + 1, decode_content=True)
        if len(data) > MAX_BYTES:
            return None
        img = Image.open(io.BytesIO(data))
        img.verify()  # reject broken files
        img = Image.open(io.BytesIO(data)).convert("RGB")
        if min(img.size) < MIN_SIDE:
            return None
        img.thumbnail((480, 480))
        return img
    except Exception:
        return None


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--per-class", type=int, default=160)
    ap.add_argument("--only", nargs="*", help="meal keys to download (default: all)")
    args = ap.parse_args()

    for meal in MEALS:
        if args.only and meal["key"] not in args.only:
            continue
        out = RAW / meal["key"]
        out.mkdir(parents=True, exist_ok=True)
        hashes = [imagehash.phash(Image.open(p)) for p in out.glob("*.jpg")]
        count = len(hashes)
        seen_urls: set[str] = set()
        print(f"\n== {meal['key']}: have {count}", flush=True)

        for query in meal["queries"]:
            if count >= args.per_class:
                break
            try:
                results = DDGS().images(query, max_results=120, safesearch="moderate")
            except Exception as e:  # rate limit etc.
                print(f"  search failed for {query!r}: {e}", flush=True)
                time.sleep(10)
                continue
            for res in results:
                if count >= args.per_class:
                    break
                url = res.get("image")
                if not url or url in seen_urls:
                    continue
                seen_urls.add(url)
                img = fetch(url)
                if img is None:
                    continue
                h = imagehash.phash(img)
                if any(h - old <= 6 for old in hashes):  # near-duplicate
                    continue
                hashes.append(h)
                name = hashlib.sha1(url.encode()).hexdigest()[:16] + ".jpg"
                img.save(out / name, "JPEG", quality=90)
                count += 1
            print(f"  {query!r}: now {count}", flush=True)
            time.sleep(2)


if __name__ == "__main__":
    main()
