from getpass import getpass
from pathlib import Path
import pandas as pd
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL

C = Path("data/cleaned")

url = URL.create("postgresql+psycopg2", username="postgres",
                 password=getpass("postgres password (typing is hidden): "),
                 host="localhost", port=5432, database="olist_bi")
engine = create_engine(url)

# ---------- READ ----------
# customers/sellers: everything is text (keeps zip prefixes like '01001')
customers = pd.read_csv(C / "customers_clean.csv", dtype=str)
sellers   = pd.read_csv(C / "sellers_clean.csv", dtype=str)

products = pd.read_csv(C / "products_clean.csv")
int_cols = ["product_name_length", "product_description_length", "product_photos_qty",
            "product_weight_g", "product_length_cm", "product_height_cm", "product_width_cm"]
products[int_cols] = products[int_cols].astype("Int64")   # 29.0 -> 29, NaN -> NULL

orders = pd.read_csv(C / "orders_clean.csv",
                     parse_dates=["order_purchase_timestamp", "order_approved_at",
                                  "order_delivered_carrier_date", "order_delivered_customer_date",
                                  "order_estimated_delivery_date"])
items    = pd.read_csv(C / "order_items_clean.csv", parse_dates=["shipping_limit_date"])
payments = pd.read_csv(C / "order_payments_clean.csv")
reviews  = pd.read_csv(C / "order_reviews_clean.csv",
                       parse_dates=["review_creation_date", "review_answer_timestamp"])

# parents first, children last (foreign-key order)
plan = [("customers", customers), ("sellers", sellers), ("products", products),
        ("orders", orders), ("order_items", items),
        ("order_payments", payments), ("order_reviews", reviews)]

# ---------- LOAD (single transaction) ----------
with engine.begin() as conn:
    conn.execute(text("TRUNCATE olist.order_reviews, olist.order_payments, olist.order_items, "
                      "olist.orders, olist.products, olist.sellers, olist.customers"))
    for name, df in plan:
        df.to_sql(name, conn, schema="olist", if_exists="append",
                  index=False, chunksize=5000, method="multi")
        print(f"loaded {name:<16}{len(df):>9,} rows")

# ---------- VALIDATE ----------
print("\n=== ROW COUNTS: database vs file ===")
ok = True
with engine.connect() as conn:
    for name, df in plan:
        n = conn.execute(text(f"SELECT COUNT(*) FROM olist.{name}")).scalar()
        ok &= (n == len(df))
        print(f"[{'PASS' if n == len(df) else 'FAIL'}] {name:<16}db={n:>9,}  file={len(df):>9,}")

    r = conn.execute(text("""
        SELECT COUNT(*), SUM(i.price), SUM(i.freight_value)
        FROM olist.orders o JOIN olist.order_items i ON i.order_id = o.order_id
        WHERE o.order_status = 'delivered'""")).one()
    orders_n = conn.execute(text("""
        SELECT COUNT(DISTINCT o.order_id) FROM olist.orders o
        JOIN olist.order_items i ON i.order_id = o.order_id
        WHERE o.order_status = 'delivered'""")).scalar()
    pay = conn.execute(text("SELECT SUM(payment_value) FROM olist.order_payments")).scalar()

    print("\n=== BENCHMARKS ===")
    for label, got, exp in [("delivered orders", orders_n, 96478),
                            ("revenue", round(float(r[1]), 2), 13221498.11),
                            ("freight", round(float(r[2]), 2), 2198275.64),
                            ("payments total", round(float(pay), 2), 16008872.12)]:
        good = abs(got - exp) < 0.005
        ok &= good
        print(f"[{'PASS' if good else 'FAIL'}] {label:<18}db={got:>15,}  expected={exp:>15,}")

print("\nLOAD VERIFIED" if ok else "\nVALIDATION FAILED - do not continue")