#!/usr/bin/env python3
"""Stream large teammate JSONL files → subset into inputs/ → optional join.

Designed for GB-scale files. Never loads the full file into memory.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

BACKEND = Path(__file__).resolve().parent.parent
if str(BACKEND) not in sys.path:
    sys.path.insert(0, str(BACKEND))

from app.join import run_join
from app.report import format_validation_summary


def load_ids(path: Path) -> set[str]:
    ids: set[str] = set()
    with path.open("r", encoding="utf-8") as fh:
        for line in fh:
            if line.strip():
                ids.add(json.loads(line)["review_id"])
    return ids


def filter_jsonl(src: Path, dest: Path, ids: set[str]) -> tuple[int, int]:
    kept = 0
    seen = 0
    dest.parent.mkdir(parents=True, exist_ok=True)
    with src.open("r", encoding="utf-8") as inn, dest.open("w", encoding="utf-8") as out:
        for line in inn:
            if not line.strip():
                continue
            seen += 1
            if seen % 200_000 == 0:
                print(f"  …scanned {seen:,} lines, kept {kept:,}", flush=True)
            row = json.loads(line)
            if row.get("review_id") in ids:
                out.write(json.dumps(row, ensure_ascii=False) + "\n")
                kept += 1
    return kept, seen


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--text",
        type=Path,
        default=BACKEND / "inputs" / "02_text_features.jsonl",
        help="Small text-features JSONL that defines which review_ids to keep",
    )
    parser.add_argument(
        "--reviews",
        type=Path,
        default=BACKEND / "raw_large" / "reviews_image_filtered_v2.jsonl",
    )
    parser.add_argument(
        "--images",
        type=Path,
        default=BACKEND / "raw_large" / "image_features_available_v2.jsonl",
    )
    parser.add_argument(
        "--reviews-out",
        type=Path,
        default=BACKEND / "inputs" / "01_reviews.jsonl",
    )
    parser.add_argument(
        "--images-out",
        type=Path,
        default=BACKEND / "inputs" / "03_image_features.jsonl",
    )
    parser.add_argument(
        "--skip-join",
        action="store_true",
        help="Only subset; do not run Person-4 join afterward",
    )
    args = parser.parse_args(argv)

    for label, path in (
        ("text", args.text),
        ("reviews", args.reviews),
        ("images", args.images),
    ):
        if not path.exists():
            print(f"Missing {label}: {path}", file=sys.stderr)
            print(
                "Copy the large file into backend/raw_large/ (do not upload via chat).",
                file=sys.stderr,
            )
            return 2

    ids = load_ids(args.text)
    print(f"Target review_ids from text file: {len(ids)}")

    print(f"Subsetting reviews from {args.reviews} …")
    n_rev, scanned_rev = filter_jsonl(args.reviews, args.reviews_out, ids)
    print(f"  kept {n_rev} / scanned {scanned_rev:,} → {args.reviews_out}")

    print(f"Subsetting images from {args.images} …")
    n_img, scanned_img = filter_jsonl(args.images, args.images_out, ids)
    print(f"  kept {n_img} / scanned {scanned_img:,} → {args.images_out}")

    missing = len(ids) - n_rev
    if missing:
        print(f"WARNING: {missing} text review_ids not found in reviews file", file=sys.stderr)

    if args.skip_join:
        return 0 if missing == 0 else 1

    print("Running Person-4 join …")
    result, _ = run_join(args.reviews_out, args.text, args.images_out)
    print(format_validation_summary(result.validation))
    if result.ok:
        print(f"Joined {result.row_count} rows")
        print(f"  JSONL: {result.output_jsonl}")
        print(f"  CSV:   {result.output_csv}")
        return 0
    print("Join failed validation.", file=sys.stderr)
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
