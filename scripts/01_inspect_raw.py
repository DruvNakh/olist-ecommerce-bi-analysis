from pathlib import Path
import pandas as pd

RAW_DIR = Path("data/raw")

expected = [
    "olist_customers_dataset.csv",
    "olist_geolocation_dataset.csv",
    "olist_order_items_dataset.csv",
    "olist_order_payments_dataset.csv",
    "olist_order_reviews_dataset.csv",
    "olist_orders_dataset.csv",
    "olist_products_dataset.csv",
    "olist_sellers_dataset.csv",
    "product_category_name_translation.csv",
]

missing = [f for f in expected if not (RAW_DIR / f).exists()]
if missing:
    print("MISSING FILES:", missing)
    raise SystemExit(1)

print(f"{'file':<45}{'rows':>10}{'cols':>6}")
print("-" * 61)
for f in expected:
    df = pd.read_csv(RAW_DIR / f)
    print(f"{f:<45}{len(df):>10,}{df.shape[1]:>6}")