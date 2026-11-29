#!/usr/bin/env python3
"""Persons 1–4 on the Olist public dataset (real orders + real reviews).

Olist has no customer photos, so image features are empty and image_status
is no_images. Sentiment is a documented Portuguese lexicon, not a neural model.
Sales outcome is order revenue = sum of item prices on the reviewed order.
"""

from __future__ import annotations

import csv
import hashlib
import json
import re
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path

import pandas as pd

ROOT = Path(__file__).resolve().parent
RAW = ROOT / "raw"
OUT = ROOT / "outputs"

POSITIVE = {
    "bom", "boa", "bons", "boas", "otimo", "otima", "otimos", "otimas",
    "excelente", "excelentes", "perfeito", "perfeita", "maravilhoso",
    "maravilhosa", "recomendo", "recomendado", "amei", "adorei", "gostei",
    "satisfeito", "satisfeita", "rapido", "rapida", "qualidade", "lindo",
    "linda", "top", "super", "otimo", "parabens", "feliz", "eficiente",
    "capricho", "caprichado", "antes", "antecipado", "bem", "certo",
}
NEGATIVE = {
    "ruim", "ruins", "pessimo", "pessima", "horrivel", "atraso", "atrasado",
    "atrasada", "demorou", "demora", "defeito", "defeituoso", "quebrado",
    "quebrada", "nunca", "pior", "decepcionado", "decepcionada", "problema",
    "problemas", "falta", "errado", "errada", "reembolso",
    "péssimo", "péssima", "horrível", "insatisfeito", "insatisfeita",
    "lixo", "falso", "falsa", "danificado", "danificada", "cancelar",
    "cancelado", "reclama", "reclamação", "reclamacao",
}


def fold(token: str) -> str:
    table = str.maketrans("áàâãéêíóôõúç", "aaaaeeiooouc")
    return token.translate(table)


def sentiment(text: str) -> tuple[str, float | None, float | None, float | None, int]:
    words = re.findall(r"[A-Za-zÀ-ÿ']+", text.lower())
    if not words:
        return "empty_text", None, None, None, 0
    pos = sum(1 for w in words if fold(w) in {fold(x) for x in POSITIVE} or w in POSITIVE)
    neg = sum(1 for w in words if fold(w) in {fold(x) for x in NEGATIVE} or w in NEGATIVE)
    # small prior so a single hit does not become probability 1
    pos_s, neg_s, neu_s = pos + 0.5, neg + 0.5, 1.0
    total = pos_s + neg_s + neu_s
    return "ok", neg_s / total, neu_s / total, pos_s / total, len(words)


def split_of(product_id: str) -> str:
    bucket = int(hashlib.md5(product_id.encode()).hexdigest()[:8], 16) % 100
    if bucket < 70:
        return "train"
    if bucket < 85:
        return "validation"
    return "test"


def to_ms(value: str) -> int | None:
    if not isinstance(value, str) or not value.strip():
        return None
    ts = pd.to_datetime(value, utc=True, errors="coerce")
    if pd.isna(ts):
        return None
    return int(ts.value // 1_000_000)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    reviews = pd.read_csv(RAW / "olist_order_reviews_dataset.csv")
    items = pd.read_csv(RAW / "olist_order_items_dataset.csv")
    orders = pd.read_csv(RAW / "olist_orders_dataset.csv")
    products = pd.read_csv(RAW / "olist_products_dataset.csv")
    categories = pd.read_csv(RAW / "product_category_name_translation.csv")

    sales = (
        items.groupby("order_id", as_index=False)
        .agg(
            order_revenue=("price", "sum"),
            freight_value=("freight_value", "sum"),
            units_sold=("order_item_id", "count"),
        )
    )
    # primary product = most expensive item on the order
    primary = (
        items.sort_values(["order_id", "price"], ascending=[True, False])
        .drop_duplicates("order_id")[["order_id", "product_id", "price"]]
        .rename(columns={"price": "primary_item_price"})
    )
    products = products.merge(categories, on="product_category_name", how="left")
    primary = primary.merge(
        products[["product_id", "product_category_name_english"]],
        on="product_id",
        how="left",
    )
    orders = orders[["order_id", "order_status", "order_purchase_timestamp"]]

    frame = reviews.merge(sales, on="order_id", how="inner")
    frame = frame.merge(primary, on="order_id", how="left")
    frame = frame.merge(orders, on="order_id", how="left")
    frame = frame[frame["order_revenue"].notna() & (frame["order_revenue"] > 0)].copy()

    # stable unique review id
    frame["source_review_id"] = frame["review_id"].astype(str)
    counts = frame.groupby("source_review_id").cumcount()
    frame["review_uid"] = frame["source_review_id"]
    dup = frame["source_review_id"].duplicated(keep=False)
    frame.loc[dup, "review_uid"] = (
        frame.loc[dup, "source_review_id"] + "_" + counts[dup].astype(str)
    )
    frame["product_id"] = frame["product_id"].fillna("UNKNOWN")
    frame["split"] = frame["product_id"].map(split_of)
    frame["timestamp_ms"] = frame["review_creation_date"].map(to_ms)
    frame["review_text"] = (
        frame["review_comment_title"].fillna("").astype(str).str.strip()
        + " "
        + frame["review_comment_message"].fillna("").astype(str).str.strip()
    ).str.strip()
    frame["verified_purchase"] = frame["order_status"].eq("delivered")

    text_rows = []
    review_rows = []
    joined = []
    for row in frame.itertuples(index=False):
        status, neg, neu, pos, n_words = sentiment(row.review_text)
        review_rows.append(
            {
                "review_id": row.review_uid,
                "order_id": row.order_id,
                "parent_asin": row.product_id,
                "product_category": row.product_category_name_english
                if isinstance(row.product_category_name_english, str)
                else None,
                "rating": int(row.review_score),
                "order_revenue": round(float(row.order_revenue), 2),
                "units_sold": int(row.units_sold),
                "verified_purchase": bool(row.verified_purchase),
                "timestamp_ms": row.timestamp_ms,
                "image_count": 0,
                "review_text": row.review_text,
                "split": row.split,
            }
        )
        text_rows.append(
            {
                "review_id": row.review_uid,
                "status": status,
                "sentiment_negative": None if neg is None else round(neg, 6),
                "sentiment_neutral": None if neu is None else round(neu, 6),
                "sentiment_positive": None if pos is None else round(pos, 6),
                "text_word_count": n_words,
                "error_code": None,
                "run_id": "portuguese_lexicon_v1",
            }
        )
        joined.append(
            {
                "review_id": row.review_uid,
                "order_id": row.order_id,
                "parent_asin": row.product_id,
                "product_category": review_rows[-1]["product_category"],
                "split": row.split,
                "rating": int(row.review_score),
                "order_revenue": round(float(row.order_revenue), 2),
                "units_sold": int(row.units_sold),
                "verified_purchase": bool(row.verified_purchase),
                "timestamp_ms": row.timestamp_ms,
                "image_count": 0,
                "text_word_count": n_words,
                "sentiment_negative": text_rows[-1]["sentiment_negative"],
                "sentiment_neutral": text_rows[-1]["sentiment_neutral"],
                "sentiment_positive": text_rows[-1]["sentiment_positive"],
                "text_status": status,
                "usable_image_count": 0,
                "image_status": "no_images",
                "text_image_cosine_mean": None,
                "text_image_cosine_min": None,
                "text_run_id": "portuguese_lexicon_v1",
                "image_run_id": None,
            }
        )

    def dump_jsonl(path: Path, rows: list[dict]) -> None:
        with path.open("w", encoding="utf-8") as fh:
            for item in rows:
                fh.write(json.dumps(item, ensure_ascii=False) + "\n")

    dump_jsonl(OUT / "01_reviews.jsonl", review_rows)
    dump_jsonl(OUT / "02_text_features.jsonl", text_rows)
    (OUT / "03_image_features.jsonl").write_text("", encoding="utf-8")

    fields = list(joined[0].keys())
    with (OUT / "04_review_features.jsonl").open("w", encoding="utf-8") as fh:
        for item in joined:
            fh.write(json.dumps(item, ensure_ascii=False) + "\n")
    with (OUT / "04_review_features.csv").open("w", encoding="utf-8", newline="") as fh:
        writer = csv.DictWriter(fh, fieldnames=fields)
        writer.writeheader()
        for item in joined:
            writer.writerow({k: ("" if item[k] is None else item[k]) for k in fields})

    df = pd.DataFrame(joined)
    scored = df[df["text_status"].eq("ok")].copy()
    corr_rating = scored["sentiment_positive"].corr(scored["rating"])
    corr_revenue = scored["sentiment_positive"].corr(scored["order_revenue"])
    corr_units = scored["sentiment_positive"].corr(scored["units_sold"])
    by_star = (
        scored.groupby("rating")[["sentiment_positive", "order_revenue", "units_sold"]]
        .mean()
        .round(3)
    )
    report = {
        "dataset": "olist_brazilian_ecommerce",
        "generated_at_utc": datetime.now(timezone.utc).isoformat(),
        "counts": {
            "reviews_joined": int(len(df)),
            "with_text": int((df["text_status"] == "ok").sum()),
            "empty_text": int((df["text_status"] == "empty_text").sum()),
            "products": int(df["parent_asin"].nunique()),
            "image_rows": 0,
        },
        "sales": {
            "definition": "order_revenue = sum of item prices on the reviewed order; units_sold = item count",
            "revenue_mean": round(float(df["order_revenue"].mean()), 2),
            "revenue_median": round(float(df["order_revenue"].median()), 2),
            "units_mean": round(float(df["units_sold"].mean()), 3),
        },
        "sentiment_vs_outcomes": {
            "method": "portuguese_lexicon_v1",
            "positive_vs_rating_corr": None if pd.isna(corr_rating) else round(float(corr_rating), 3),
            "positive_vs_order_revenue_corr": None if pd.isna(corr_revenue) else round(float(corr_revenue), 3),
            "positive_vs_units_corr": None if pd.isna(corr_units) else round(float(corr_units), 3),
            "mean_by_star": by_star.reset_index().to_dict(orient="records"),
        },
        "splits": df["split"].value_counts().to_dict(),
        "notes": [
            "Real Olist orders and reviews. No customer images exist, so Person 3 output is empty.",
            "helpful_vote does not exist in Olist; order_revenue is the sales outcome.",
            "Sentiment is a Portuguese word list, not the previous RoBERTa model.",
            "This does not join to the Amazon fashion review_ids.",
        ],
    }
    (OUT / "acceptance_report.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, indent=2))
    print("status", Counter(r["status"] for r in text_rows))


if __name__ == "__main__":
    main()
