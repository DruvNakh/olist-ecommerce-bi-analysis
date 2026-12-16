from pathlib import Path
import pandas as pd

RAW = Path("data/raw")
rd = lambda f: pd.read_csv(RAW / f)

customers = rd("olist_customers_dataset.csv")
orders    = rd("olist_orders_dataset.csv")
items     = rd("olist_order_items_dataset.csv")
payments  = rd("olist_order_payments_dataset.csv")
reviews   = rd("olist_order_reviews_dataset.csv")
products  = rd("olist_products_dataset.csv")
sellers   = rd("olist_sellers_dataset.csv")
trans     = rd("product_category_name_translation.csv")

def section(t): print(f"\n{'='*70}\n{t}\n{'='*70}")

section("1. NULL COUNTS (only columns with nulls)")
for name, df in [("customers", customers), ("orders", orders), ("items", items),
                 ("payments", payments), ("reviews", reviews),
                 ("products", products), ("sellers", sellers)]:
    n = df.isnull().sum()
    n = n[n > 0]
    print(f"\n[{name}]", "no nulls" if n.empty else "")
    if not n.empty:
        print(n.to_string())

section("2. KEY UNIQUENESS / GRAIN")
print("orders rows / unique order_id        :", len(orders), "/", orders.order_id.nunique())
print("customers rows / unique customer_id  :", len(customers), "/", customers.customer_id.nunique())
print("customers unique customer_unique_id  :", customers.customer_unique_id.nunique())
print("items rows / unique order_id         :", len(items), "/", items.order_id.nunique())
print("items duplicate (order_id,item_id)   :", items.duplicated(["order_id", "order_item_id"]).sum())
print("payments rows / unique order_id      :", len(payments), "/", payments.order_id.nunique())
print("reviews rows / unique review_id      :", len(reviews), "/", reviews.review_id.nunique())
print("reviews unique order_id              :", reviews.order_id.nunique())
print("products rows / unique product_id    :", len(products), "/", products.product_id.nunique())
print("sellers rows / unique seller_id      :", len(sellers), "/", sellers.seller_id.nunique())

section("3. ORPHAN (FOREIGN KEY) CHECKS - expect 0 unless noted")
print("orders w/o customer          :", (~orders.customer_id.isin(customers.customer_id)).sum())
print("items w/o order              :", (~items.order_id.isin(orders.order_id)).sum())
print("items w/o product            :", (~items.product_id.isin(products.product_id)).sum())
print("items w/o seller             :", (~items.seller_id.isin(sellers.seller_id)).sum())
print("payments w/o order           :", (~payments.order_id.isin(orders.order_id)).sum())
print("reviews w/o order            :", (~reviews.order_id.isin(orders.order_id)).sum())
print("orders with no items         :", (~orders.order_id.isin(items.order_id)).sum())
print("orders with no payments      :", (~orders.order_id.isin(payments.order_id)).sum())
print("orders with no reviews       :", (~orders.order_id.isin(reviews.order_id)).sum())
cats = set(products.product_category_name.dropna())
print("categories missing translation:", len(cats - set(trans.product_category_name)))

section("4. ORDER STATUS")
print(orders.order_status.value_counts().to_string())

section("5. DATE RANGE (purchase timestamp)")
ts = pd.to_datetime(orders.order_purchase_timestamp)
print("min:", ts.min(), "| max:", ts.max())
print("\nOrders per month:")
print(ts.dt.to_period("M").value_counts().sort_index().to_string())

section("6. NUMERIC SUMMARY")
print(items[["price", "freight_value"]].describe().round(2).to_string())
print()
print(payments[["payment_installments", "payment_value"]].describe().round(2).to_string())
print("\nPayment types:")
print(payments.payment_type.value_counts().to_string())
print("\nReview scores:")
print(reviews.review_score.value_counts().sort_index().to_string())