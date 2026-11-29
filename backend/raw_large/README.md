# Large file drop zone

Drag these from Google Drive / Finder / Explorer into this folder in Cursor:

1. `reviews_image_filtered_v2.jsonl`  (Person 1 – can be ~1GB)
2. `image_features_available_v2.jsonl` (Person 3 – can be large)

Then in the terminal:

```bash
cd backend
source .venv/bin/activate
python scripts/ingest_large.py
```

Chat uploads will fail for big files — this folder is the right place.
