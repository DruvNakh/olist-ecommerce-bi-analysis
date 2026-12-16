from pathlib import Path
import pandas as pd

RAW = Path("data/raw")
OUT = Path("data/cleaned")
OUT.mkdir(parents=True, exist_ok=True)

def rd(name, **kw):
    return pd.read_csv(RAW / name, **kw)

# ---------- LOAD ----------
customers = rd("olist_customers_dataset.csv", dtype={"customer_zip_code_prefix": str})
orders    = rd("olist_orders_dataset.csv")
items     = rd("olist_order_items_dataset.csv")
payments  = rd("olist_order_payments_dataset.csv")
reviews   = rd("olist_order_reviews_dataset.csv")
products  = rd("olist_products_dataset.csv")
sellers   = rd("olist_sellers_dataset.csv", dtype={"seller_zip_code_prefix": str})
trans     = rd("product_category_name_translation.csv")

raw_rows = {"customers": len(customers), "orders": len(orders), "order_items": len(items),
            "order_payments": len(payments), "order_reviews": len(reviews),
            "products": len(products), "sellers": len(sellers)}

def to_dt(df, cols):
    for c in cols:
        nulls_before = df[c].isna().sum()
        df[c] = pd.to_datetime(df[c], errors="coerce")
        assert df[c].isna().sum() == nulls_before, f"{c}: conversion created new nulls"

# ---------- CUSTOMERS / SELLERS ----------
cities_before = customers.customer_city.nunique()
customers["customer_city"] = customers.customer_city.str.strip().str.lower()
customers["customer_state"] = customers.customer_state.str.strip().str.upper()
customers["customer_zip_code_prefix"] = customers.customer_zip_code_prefix.str.zfill(5)
print(f"customer cities: {cities_before} -> {customers.customer_city.nunique()} unique after standardising")

sellers["seller_city"] = sellers.seller_city.str.strip().str.lower()
sellers["seller_state"] = sellers.seller_state.str.strip().str.upper()
sellers["seller_zip_code_prefix"] = sellers.seller_zip_code_prefix.str.zfill(5)

# ---------- ORDERS / ITEMS ----------
to_dt(orders, ["order_purchase_timestamp", "order_approved_at", "order_delivered_carrier_date",
               "order_delivered_customer_date", "order_estimated_delivery_date"])
to_dt(items, ["shipping_limit_date"])

# ---------- REVIEWS: one review per order (latest answer) ----------
to_dt(reviews, ["review_creation_date", "review_answer_timestamp"])
for c in ["review_comment_title", "review_comment_message"]:
    reviews[c] = reviews[c].str.replace(r"[\r\n]+", " ", regex=True).str.strip()
reviews = (reviews.sort_values(["order_id", "review_answer_timestamp", "review_creation_date", "review_id"])
                  .drop_duplicates("order_id", keep="last")
                  .reset_index(drop=True))

# ---------- PRODUCTS ----------
products = products.rename(columns={"product_name_lenght": "product_name_length",
                                    "product_description_lenght": "product_description_length"})
trans_map = dict(zip(trans.product_category_name, trans.product_category_name_english))
trans_map.update({"pc_gamer": "pc_gamer",
                  "portateis_cozinha_e_preparadores_de_alimentos": "portable_kitchen_food_preparers"})
products["product_category_name_english"] = products.product_category_name.map(trans_map).fillna("unknown")
products["product_category_name"] = products.product_category_name.fillna("unknown")

# ---------- VALIDATION ----------
print("\n=== VALIDATION ===")
ok = True
def check(label, cond):
    global ok
    ok &= bool(cond)
    print(f"[{'PASS' if cond else 'FAIL'}] {label}")

check("orders.order_id unique", orders.order_id.is_unique)
check("customers.customer_id unique", customers.customer_id.is_unique)
check("reviews.order_id unique (1 review per order)", reviews.order_id.is_unique)
check("products.product_id unique", products.product_id.is_unique)
check("no null english category", products.product_category_name_english.notna().all())
check("orders -> customers", orders.customer_id.isin(customers.customer_id).all())
check("items -> orders", items.order_id.isin(orders.order_id).all())
check("items -> products", items.product_id.isin(products.product_id).all())
check("items -> sellers", items.seller_id.isin(sellers.seller_id).all())
check("payments -> orders", payments.order_id.isin(orders.order_id).all())
check("reviews -> orders", reviews.order_id.isin(orders.order_id).all())
check("item price > 0", (items.price > 0).all())
check("item freight >= 0", (items.freight_value >= 0).all())
check("review_score in 1..5", reviews.review_score.between(1, 5).all())
check("zip prefixes are 5 chars", customers.customer_zip_code_prefix.str.len().eq(5).all()
      and sellers.seller_zip_code_prefix.str.len().eq(5).all())

print("\n=== LOGICAL DATE CHECKS (info only, rows kept) ===")
o = orders
print("delivered orders missing delivered_customer_date :",
      ((o.order_status == "delivered") & o.order_delivered_customer_date.isna()).sum())
print("approved before purchase                         :", (o.order_approved_at < o.order_purchase_timestamp).sum())
print("carrier date before purchase                     :", (o.order_delivered_carrier_date < o.order_purchase_timestamp).sum())
print("customer delivery before carrier pickup          :", (o.order_delivered_customer_date < o.order_delivered_carrier_date).sum())
print("customer delivery before purchase                :", (o.order_delivered_customer_date < o.order_purchase_timestamp).sum())
print("estimated date before purchase                   :", (o.order_estimated_delivery_date < o.order_purchase_timestamp).sum())

print("\n=== PAYMENT ANOMALY PROBES ===")
zero = payments[payments.payment_value == 0].merge(orders[["order_id", "order_status"]], on="order_id")
print("zero-value payments by (type, order status):")
print(zero[["payment_type", "order_status"]].value_counts().to_string())
print("\norder with no payment record:")
print(orders[~orders.order_id.isin(payments.order_id)][["order_id", "order_status"]].to_string(index=False))

# ---------- EXPORT + READ-BACK ----------
outputs = {"customers": customers, "orders": orders, "order_items": items,
           "order_payments": payments, "order_reviews": reviews,
           "products": products, "sellers": sellers}

print("\n=== EXPORT SUMMARY ===")
print(f"{'table':<16}{'raw_rows':>10}{'clean_rows':>12}{'cols':>6}{'file_rows':>11}")
for name, df in outputs.items():
    path = OUT / f"{name}_clean.csv"
    df.to_csv(path, index=False, date_format="%Y-%m-%d %H:%M:%S")
    file_rows = len(pd.read_csv(path))
    ok &= (file_rows == len(df))
    print(f"{name:<16}{raw_rows[name]:>10,}{len(df):>12,}{df.shape[1]:>6}{file_rows:>11,}")

print("\nALL CHECKS PASSED" if ok else "\nSOME CHECKS FAILED - do not continue")