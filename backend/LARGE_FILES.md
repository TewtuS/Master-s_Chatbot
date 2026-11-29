# Handling large teammate files

Do **not** upload multi‑GB JSONL through chat. Put files on disk, then subset.

## Drop zone

```
backend/raw_large/     # put huge source files here (gitignored)
backend/inputs/        # small handoff files used by the join
```

Expected large sources (from Drive):

| Put in `raw_large/` | Becomes |
|---------------------|---------|
| `reviews_image_filtered_v2.jsonl` | `inputs/01_reviews.jsonl` (subset) |
| `image_features_available_v2.jsonl` | `inputs/03_image_features.jsonl` (subset) |
| (already have) text features | `inputs/02_text_features.jsonl` |

## One command

From `backend/`:

```bash
source .venv/bin/activate

python scripts/ingest_large.py \
  --text inputs/02_text_features.jsonl \
  --reviews raw_large/reviews_image_filtered_v2.jsonl \
  --images raw_large/image_features_available_v2.jsonl
```

This streams the big files (does not load them all into RAM), keeps only the `review_id`s from the text file, writes `inputs/01_reviews.jsonl` + `inputs/03_image_features.jsonl`, then runs the join into `outputs/`.

## If files are still on Google Drive

1. Download them to your computer (or use Drive for desktop sync).
2. Copy/paste into this project’s `backend/raw_large/` in the Cursor file tree.
3. Run the command above in the terminal.
