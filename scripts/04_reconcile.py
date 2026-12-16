from pathlib import Path
import pandas as pd

C = Path("data/cleaned")
orders = pd.read_csv(C / "orders_clean.csv", usecols=["order_id", "order_status"])
items  = pd.read_csv(C / "order_items_clean.csv", usecols=["order_id", "price", "freight_value"])
pay    = pd.read_csv(C / "order_payments_clean.csv")

# ---- aggregate each table to ONE row per order first ----
ia = items.groupby("order_id").agg(n_items=("order_id", "size"),
                                   items_price=("price", "sum"),
                                   items_freight=("freight_value", "sum")).reset_index()
ptype = (pay.groupby("order_id").payment_type
            .agg(lambda s: s.iloc[0] if s.nunique() == 1 else "mixed").rename("pay_kind"))
pa = (pay.groupby("order_id").agg(n_pay=("order_id", "size"),
                                  pay_total=("payment_value", "sum"),
                                  max_inst=("payment_installments", "max"))
         .join(ptype).reset_index())

o = orders.merge(ia, on="order_id", how="left").merge(pa, on="order_id", how="left")
o["items_total"] = o.items_price + o.items_freight
o["diff"] = o.pay_total - o.items_total

print("=== 1. INTEGRITY ===")
print("rows == orders (99,441)        :", len(o) == len(orders), f"({len(o):,})")
print("items price sum matches raw    :", round(o.items_price.sum(), 2), "vs", round(items.price.sum(), 2))
print("payments sum matches raw       :", round(o.pay_total.sum(), 2), "vs", round(pay.payment_value.sum(), 2))

print("\n=== 2. COVERAGE ===")
has_i, has_p = o.items_total.notna(), o.pay_total.notna()
print("orders with items AND payments :", (has_i & has_p).sum())
print("orders with items, no payment  :", (has_i & ~has_p).sum())
print("orders with payment, no items  :", (~has_i & has_p).sum(),
      "| payment value:", round(o.loc[~has_i & has_p, "pay_total"].sum(), 2))

b = o[has_i & has_p].copy()
b["match"] = pd.cut(b["diff"], [-1e9, -0.01, 0.01, 1e9], labels=["pay < items", "equal (+-0.01)", "pay > items"])

print("\n=== 3. PAYMENT vs ITEMS (orders with both) ===")
print(b.match.value_counts().to_string())
print("sum of positive diffs :", round(b.loc[b["diff"] > 0.01, "diff"].sum(), 2))
print("sum of negative diffs :", round(b.loc[b["diff"] < -0.01, "diff"].sum(), 2))
print("net diff (both)       :", round(b["diff"].sum(), 2))
print("overall gap           :", round(pay.payment_value.sum() - (items.price.sum() + items.freight_value.sum()), 2))

print("\n=== 4. INTEREST HYPOTHESIS (credit-card-only orders) ===")
cc = b[b.pay_kind == "credit_card"].copy()
cc["inst_bucket"] = pd.cut(cc.max_inst, [-1, 1, 6, 99], labels=["1x (or 0)", "2-6x", "7x+"])
t = cc.groupby("inst_bucket", observed=True).agg(
    orders=("order_id", "size"),
    mean_diff=("diff", "mean"),
    median_diff=("diff", "median"),
    share_pay_gt_items=("diff", lambda s: (s > 0.01).mean()))
print(t.round(3).to_string())

print("\n=== 5. DIFF BY PAYMENT KIND (orders with both) ===")
print(b.groupby("pay_kind").agg(orders=("order_id", "size"),
                                net_diff=("diff", "sum"),
                                mean_diff=("diff", "mean")).round(2).to_string())

print("\n=== 6. ORDER STATUS x REVENUE (items price) ===")
s = o.groupby("order_status").agg(orders=("order_id", "size"),
                                  with_items=("items_price", "count"),
                                  item_price=("items_price", "sum"),
                                  item_freight=("items_freight", "sum")).round(2)
print(s.to_string())
d = o.loc[o.order_status == "delivered"]
print("\ndelivered price share of all item price:",
      f"{d.items_price.sum() / o.items_price.sum():.2%}")
print("delivered orders with items            :", d.items_price.notna().sum())

print("\n=== 7. SPECIAL ORDERS ===")
print("order with no payment record:")
print(o.loc[~has_p, ["order_id", "order_status", "items_total"]].to_string(index=False))
print("\nlargest 5 |diff| (orders with both):")
print(b.reindex(b["diff"].abs().sort_values(ascending=False).index).head(5)
        [["order_id", "pay_kind", "n_items", "n_pay", "items_total", "pay_total", "diff"]]
        .round(2).to_string(index=False))