# Olist sales join (Persons 1–4)

Replaces the Amazon fashion pilot when the outcome is **sales**.
Source: [Olist Brazilian E-Commerce](https://github.com/olist/work-at-olist-data) public order and review files.

| Role | Output | What it is |
|------|--------|------------|
| Person 1 | `outputs/01_reviews.jsonl` | One row per review, product id, split, order revenue |
| Person 2 | `outputs/02_text_features.jsonl` | Portuguese lexicon sentiment (`portuguese_lexicon_v1`) |
| Person 3 | `outputs/03_image_features.jsonl` | Empty. Olist has no customer photos |
| Person 4 | `outputs/04_review_features.csv` | Left join. `image_status=no_images` |

Sales = sum of item `price` on the reviewed order. `helpful_vote` does not exist in this dataset.

```bash
python olist/build_olist_pipeline.py
```

See `outputs/acceptance_report.json` for counts and correlations.
