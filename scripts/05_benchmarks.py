from pathlib import Path
import pandas as pd

C, DOCS = Path("data/cleaned"), Path("docs")
dtc = ["order_purchase_timestamp", "order_delivered_customer_date", "order_estimated_delivery_date"]

orders    = pd.read_csv(C / "orders_clean.csv", usecols=["order_id", "customer_id", "order_status"] + dtc, parse_dates=dtc)
items     = pd.read_csv(C / "order_items_clean.csv", usecols=["order_id", "product_id", "price", "freight_value"])
products  = pd.read_csv(C / "products_clean.csv", usecols=["product_id", "product_category_name_english"])
customers = pd.read_csv(C / "customers_clean.csv", usecols=["customer_id", "customer_unique_id", "customer_state"])
reviews   = pd.read_csv(C / "order_reviews_clean.csv", usecols=["order_id", "review_score"])

# ---- one row per delivered order (aggregate items BEFORE joining) ----
agg = items.groupby("order_id").agg(price=("price", "sum"), freight=("freight_value", "sum"),
                                    n_items=("order_id", "size")).reset_index()
d = (orders[orders.order_status == "delivered"]
     .merge(agg, on="order_id", how="inner")
     .merge(customers, on="customer_id", how="left")
     .merge(reviews, on="order_id", how="left"))
assert len(d) == 96478 and d.customer_unique_id.notna().all()

d["month"] = d.order_purchase_timestamp.dt.to_period("M").dt.to_timestamp()
d["delivery_days"] = (d.order_delivered_customer_date - d.order_purchase_timestamp).dt.total_seconds() / 86400
d["days_late"] = (d.order_delivered_customer_date.dt.normalize()
                  - d.order_estimated_delivery_date.dt.normalize()).dt.days
dl = d[d.order_delivered_customer_date.notna()].copy()
dl["is_late"] = dl.days_late > 0
win = d[(d.order_purchase_timestamp >= "2017-01-01") & (d.order_purchase_timestamp < "2018-09-01")]
per = d.groupby("customer_unique_id").order_id.nunique()

# ---- KPI benchmarks ----
kpi = {
    "delivered_orders": len(d),
    "revenue": round(d.price.sum(), 2),
    "freight": round(d.freight.sum(), 2),
    "aov": round(d.price.sum() / len(d), 2),
    "window_orders": len(win),
    "window_revenue": round(win.price.sum(), 2),
    "unique_customers": len(per),
    "repeat_customers": int((per >= 2).sum()),
    "repeat_rate_pct": round((per >= 2).mean() * 100, 2),
    "orders_with_delivery_date": len(dl),
    "avg_delivery_days": round(dl.delivery_days.mean(), 2),
    "median_delivery_days": round(dl.delivery_days.median(), 2),
    "late_orders": int(dl.is_late.sum()),
    "late_pct": round(dl.is_late.mean() * 100, 2),
    "orders_with_review": int(d.review_score.notna().sum()),
    "avg_review_score": round(d.review_score.mean(), 3),
}
expected = {"delivered_orders": 96478, "revenue": 13221498.11, "freight": 2198275.64,
            "window_orders": 96211, "window_revenue": 13181027.13, "unique_customers": 93358,
            "repeat_customers": 2801, "orders_with_delivery_date": 96470, "late_pct": 6.77}
for k, v in expected.items():
    assert abs(kpi[k] - v) < 0.005, f"{k}: {kpi[k]} != {v} (Step 2.3)"
pd.Series(kpi, name="value").rename_axis("metric").to_csv(DOCS / "benchmark_kpis.csv")

# ---- monthly (window) ----
monthly = win.groupby("month").agg(orders=("order_id", "size"), revenue=("price", "sum"))
monthly["aov"] = monthly.revenue / monthly.orders
monthly.round(2).to_csv(DOCS / "benchmark_monthly.csv")

# ---- category ----
di = items.merge(d[["order_id"]], on="order_id").merge(products, on="product_id", how="left")
cat = (di.groupby("product_category_name_english")
         .agg(revenue=("price", "sum"), items=("price", "size"))
         .sort_values("revenue", ascending=False))
assert abs(cat.revenue.sum() - kpi["revenue"]) < 0.01
cat["share_pct"] = cat.revenue / cat.revenue.sum() * 100
cat.round(2).to_csv(DOCS / "benchmark_category.csv")

# ---- state ----
st = d.groupby("customer_state").agg(orders=("order_id", "size"), revenue=("price", "sum"))
st = st.join(dl.groupby("customer_state").agg(orders_with_delivery=("order_id", "size"),
                                              median_days=("delivery_days", "median"),
                                              late_orders=("is_late", "sum")))
st["late_pct"] = st.late_orders / st.orders_with_delivery * 100
assert abs(st.revenue.sum() - kpi["revenue"]) < 0.01
st.sort_values("revenue", ascending=False).round(2).to_csv(DOCS / "benchmark_state.csv")

# ---- print ----
print("=== KPI BENCHMARKS (delivered orders) ===")
for k, v in kpi.items():
    print(f"{k:<28}{v:>16,}")

print("\n=== JAN-AUG YEAR-OVER-YEAR ===")
m8 = monthly[monthly.index.month <= 8]
g = m8.groupby(m8.index.year).agg(orders=("orders", "sum"), revenue=("revenue", "sum"))
g["aov"] = g.revenue / g.orders
print(g.round(2).to_string())
print("growth 2018 vs 2017 (%):")
print(((g.loc[2018, ["orders", "revenue"]] / g.loc[2017, ["orders", "revenue"]] - 1) * 100).round(1).to_string())

print("\n=== OUTLIER / INCONSISTENCY PROBES (rows are kept) ===")
print("delivery > 60 days  :", (dl.delivery_days > 60).sum(), f"({(dl.delivery_days > 60).mean():.2%})")
print("delivery > 100 days :", (dl.delivery_days > 100).sum())
print("delivery < 1 day    :", (dl.delivery_days < 1).sum())
print("max days late       :", dl.days_late.max())
print("items per order (4 = 4 or more):")
print(d.n_items.clip(upper=4).value_counts().sort_index().to_string())
print("item price > 2,000  :", (di.price > 2000).sum(), "| top 5 prices:", di.price.nlargest(5).tolist())
print("freight > price     :", f"{(di.freight_value > di.price).mean():.2%} of items")
print("freight = 0         :", (di.freight_value == 0).sum(), "items")
print("freight / price     :", f"{di.freight_value.sum() / di.price.sum():.2%}")
print("'unknown' category  :", f"{cat.revenue.get('unknown', 0) / cat.revenue.sum():.2%} of revenue")

print("\nSaved 4 files to docs/: benchmark_kpis, benchmark_monthly, benchmark_category, benchmark_state")