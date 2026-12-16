# E-Commerce Business Intelligence & Delivery Performance Analytics

End-to-end Data Analytics + Business Intelligence project on the Olist Brazilian E-Commerce dataset.
Currency is Brazilian reais (R$).

**Workflow:** Raw CSV → Python cleaning and EDA → PostgreSQL → SQL analysis → Power BI dashboards → Business insights

**Tech stack:** Python (Pandas, NumPy, Matplotlib, Seaborn), PostgreSQL (pgAdmin 4), SQL, Power BI (DAX, Power Query, data modelling), Jupyter, GitHub

**Dataset:** https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce

---

## 1. Progress Overview

| Stage | Description | Status |
|---|---|---|
| 1 | Environment & dataset exploration | ✅ Complete |
| 2 | Data cleaning & Python EDA | ✅ Complete |
| 3 | PostgreSQL database development | ✅ Complete |
| 4 | SQL business analysis (Q1-Q20 + Q17b) | ✅ Complete |
| 5 | Power BI development (3 pages) | ✅ Complete |
| 6 | Business insights (5-8 verified findings) | 🔄 In progress (Step 6.3) |
| 7 | GitHub & resume preparation | ⏳ Not started |

---

## 2. Step-by-Step Log

### Stage 1: Environment & Dataset Exploration ✅
| Step | Description | Status |
|---|---|---|
| 1.1 | Project folders, venv, packages, dataset download, file/row-count check | ✅ |
| 1.2 | Data dictionary, grain of each table, null / key / orphan checks | ✅ |
| 1.3 | Visual exploration notebook; proof that items-to-payments join inflates revenue (+4.54%); anomaly probes | ✅ |

### Stage 2: Data Cleaning & Python EDA ✅
| Step | Description | Status |
|---|---|---|
| 2.1 | Cleaning decisions log and `03_clean_data.py` (15 checks passed, 7 cleaned CSVs) | ✅ |
| 2.2 | Order-level reconciliation of items vs payments; revenue definition locked | ✅ |
| 2.3 | EDA: monthly trend, categories, customers, delivery, delay vs reviews | ✅ |
| 2.4 | Benchmark files, outlier probes, insights log started | ✅ |

### Stage 3: PostgreSQL Database Development ✅
| Step | Description | Status |
|---|---|---|
| 3.1 | `olist_bi` database, schema `olist`, 7 tables, 7 primary keys, 6 foreign keys, indexes | ✅ |
| 3.2 | Loaded all 7 tables in one transaction; row counts and benchmarks verified | ✅ |

### Stage 4: SQL Business Analysis ✅
| Step | Queries | Topic | Status |
|---|---|---|---|
| 4.1 | Q1-Q4 | KPIs, monthly growth (LAG), YoY, category share | ✅ |
| 4.2 | Q5-Q8 | Repeat purchasing, first vs later orders, NTILE customer segments | ✅ |
| 4.3 | Q9-Q12 | Delivery by state, RJ lane test, top sellers (DENSE_RANK), seller concentration | ✅ |
| 4.4 | Q13-Q17 | Freight burden, payments, reviews vs delay, RJ estimate test | ✅ |
| 4.5 | Q17b, Q18-Q20 | RJ tail test, monthly late rate, category quality, worst sellers | ✅ |
| 4.6 | KPI reference | One-row KPI query for Power BI validation | ✅ |

### Stage 5: Power BI Development ✅
| Step | Description | Status |
|---|---|---|
| 5.1 | Star-schema views in PostgreSQL; 6 views imported; row counts and revenue card verified | ✅ |
| 5.2 | 6 relationships, date table, month sorting, `_Measures`, base measures; verified by cards, SP, RJ, 2017-11 | ✅ |
| 5.3 | Order-level DAX (late %, delivery days, review score, customers); `Unique Customers` bug found (96,096) and fixed (93,358) | ✅ |
| 5.4 | Page 1: Executive Overview | ✅ |
| 5.5 | Page 2: Customer & Sales Analytics | ✅ |
| 5.6 | Page 3: Delivery & Seller Analytics (17-state column chart, seller table, review-by-delay) | ✅ |
| 5.7 | QA page checked unfiltered, year 2017 and RJ against SQL / Python; navigation added | ✅ |

**Housekeeping:** All three dashboard screenshots and the Power BI model screenshot saved in `images/`. `dax_measures.md` saved in `docs/`. QA page removed, slicers cleared, final page fixes completed, and `.pbix` saved (3.17 MB).

### Stage 6: Business Insights 🔄
| Step | Description | Status |
|---|---|---|
| 6.1 | Close verification gaps in SQL (Q22-Q24: delivery estimates, overall review profile, RJ review gap) | ✅ |
| 6.2 | Trim the draft findings to 5-8 final insights, quantified, with recommendations | ✅ 7 insights in `docs/final_insights.md` |
| 6.3 | Final re-verification (Q25-Q27: Black Friday day figures, RJ episode share, RJ vs rest by delay bucket) | ✅ |

### Stage 7: GitHub & Resume Preparation 🔄

| Step | Description | Status |
|---|---|---|
| 7.1 | Organise project folder structure | ✅ |
| 7.2 | Create `.gitignore` | ✅ |
| 7.3 | Prepare project README | ✅ |
| 7.4 | Screenshots and documentation audit | ✅ |
| 7.5 | Final code and repository review | ✅ |
| 7.6 | Publish repository to GitHub | ⏳ |

## 3. Key Decisions and Definitions

| Topic | Decision |
|---|---|
| Revenue | `SUM(order_items.price)` for **delivered** orders; freight reported separately |
| AOV | Revenue / delivered orders with items (item price basis) |
| Payments | Never used for revenue; never joined to items. 98.4% of the payments-vs-items gap is payments on 775 orders with no items |
| Late delivery | Delivered date (date part) after estimated date (date part), on orders with a delivery date |
| Trend window | Jan 2017 to Aug 2018 (all data stays in the database) |
| Repeat customers | Use `customer_unique_id`, not `customer_id`. With a year slicer, "repeat" means 2+ orders inside that year |
| Reviews | One per order (latest by answer timestamp); `review_id` is not unique |
| Geolocation table | Excluded (about 1M rows, many per zip) |
| Raw data | Never modified; all cleaning goes to `data/cleaned/` |
| Power BI scope | Both fact views hold delivered orders only |
| Star schema | Each fact connects only to shared dimensions; no link between the two facts |
| Per-order measures | Delivery days and review score averaged per order (`AVERAGEX` over order IDs), not per item row |

---

## 4. Verified Benchmarks (Python = SQL = Power BI)

| Metric | Value | Python | SQL | Power BI |
|---|---|---|---|---|
| Delivered orders | 96,478 | ✅ | ✅ | ✅ |
| Revenue | R$13,221,498.11 | ✅ | ✅ | ✅ |
| Freight | R$2,198,275.64 | ✅ | ✅ | ✅ |
| AOV | R$137.04 | ✅ | ✅ | ✅ |
| Payments total (delivered) | R$15,422,461.77 | - | ✅ | ✅ |
| SP orders / revenue | 40,501 / R$5,067,633.16 | ✅ | ✅ | ✅ |
| RJ orders / revenue | 12,350 / R$1,759,651.13 | ✅ | ✅ | ✅ |
| Nov 2017 orders / revenue | 7,289 / R$987,765.37 | ✅ | ✅ | ✅ |
| Year 2017 orders / revenue | 43,428 / R$5,962,902.01 | ✅ | ✅ | ✅ |
| Unique customers (delivered) | 93,358 | ✅ | ✅ | ✅ |
| Repeat customers / rate | 2,801 / 3.00% | ✅ | ✅ | ✅ |
| Orders per customer (1 / 2 / 3 / 4+) | 90,557 / 2,573 / 181 / 47 | ✅ | ✅ | ✅ |
| Orders with delivery date | 96,470 | ✅ | ✅ | ✅ |
| Late orders / late % | 6,534 / 6.77% | ✅ | ✅ | ✅ |
| RJ late orders / late % | 1,495 / 12.11% | ✅ | ✅ | ✅ |
| Avg delivery days | 12.56 | ✅ | ✅ | ✅ |
| Avg review score | 4.156 | ✅ | ✅ | ✅ |
| Payment mix (credit card / boleto / voucher / debit) | 78.46% / 17.96% / 2.22% / 1.35% | - | ✅ | ✅ |

---

## 5. Database and Power BI Objects

**PostgreSQL** (`olist_bi`, port 5432, schema `olist`)
- Tables: `customers`, `sellers`, `products`, `orders`, `order_items`, `order_payments`, `order_reviews`
- Views (loaded into Power BI): `vw_dim_date`, `vw_dim_customer`, `vw_dim_product`, `vw_dim_seller`, `vw_fact_order_items`, `vw_fact_payments`

**Power BI tables:** `dim_date` (1,096), `dim_customer` (99,441), `dim_product` (32,951), `dim_seller` (3,095), `fact_order_items` (110,197), `fact_payments` (100,756), plus helper `Order Buckets` and `_Measures`.

**Report pages:** Executive Overview, Customer & Sales, Delivery & Sellers (page navigator and synced year slicer).

All measures are documented in `docs/dax_measures.md`.

---

## 6. Project Files
olist-bi-project/
├── README.md                  (Stage 7)
├── PROJECT_TRACKER.md         
├── requirements.txt
├── data/
│   ├── raw/                   9 original CSVs
│   └── cleaned/               7 *_clean.csv files
├── notebooks/
│   ├── 01_initial_exploration.ipynb
│   └── 02_eda.ipynb
├── scripts/
│   ├── 01_inspect_raw.py
│   ├── 02_explore_raw.py
│   ├── 03_clean_data.py
│   ├── 04_reconcile.py
│   ├── 05_benchmarks.py
│   └── 06_load_postgres.py
├── sql/
│   ├── 01_create_schema.sql
│   ├── 02_validate_load.sql
│   ├── 03_revenue_queries.sql
│   ├── 04_customer_queries.sql
│   ├── 05_delivery_seller_queries.sql
│   ├── 06_freight_payment_review_queries.sql
│   ├── 07_trend_category_seller_queries.sql
│   ├── 08_kpi_reference.sql
│   ├── 09_powerbi_views.sql
│   ├── 10_insight_verification.sql   (after Step 6.1)
│   └── README.md
├── powerbi/
│   └── olist_dashboard.pbix
├── docs/
│   ├── data_dictionary.md
│   ├── cleaning_decisions.md
│   ├── insights_draft.md
│   ├── dax_measures.md
│   ├── benchmark_kpis.csv
│   ├── benchmark_monthly.csv
│   ├── benchmark_category.csv
│   └── benchmark_state.csv
└── images/
    ├── dashboard_01_executive_overview.png
    ├── dashboard_02_customer_sales.png
    ├── dashboard_03_delivery_sellers.png
    ├── powerbi_model_view.png
    ├── eda_monthly_revenue.png
    └── (optional) dashboard_03_rj_filtered.png, postgres_schema.png
---

## 7. Findings So Far (draft, to be trimmed to 5-8 in Step 6.2)

| # | Finding | Key evidence | Verified in |
|---|---|---|---|
| 1 | Late delivery is strongly associated with bad reviews | Avg score 4.29 on time vs 1.70 at 8+ days late; 1-star share (reviewed) 6.62% to 69.83% | Python, SQL, Power BI |
| 2 | Volume-driven growth, then a 2018 plateau | Jan-Aug 2018 vs 2017: orders +139.9%, revenue +141.1%; AOV flat at about R$136 | Python, SQL |
| 3 | Black Friday 2017 | 1,147 orders on 24 Nov 2017, about 7.75x the median day | Python, SQL (monthly) |
| 4 | Weak observed repeat purchasing | 3.00% of customers ordered 2+ times, 5.51% of revenue; repeat AOV R$123.02 vs R$137.96 | Python, SQL, Power BI |
| 5 | Revenue concentration | SP 38.3%; top 10 categories 62.43%; top 25% of customers 62.53% | Python, SQL, Power BI |
| 6 | RJ delivery problem is episodic | RJ late 12.11% overall; 24-34% in Nov 2017 to Mar 2018 vs 2.4-6.9% in other months; cause not established | Python, SQL, Power BI (overall) |
| 7 | Padded delivery estimates | Mean estimate 23.74 days vs mean actual 12.56; 78.93% arrive 7+ days early | Python, SQL (Q22) |
| 8 | Freight punishes cheap items | Freight 47.07% of price under R$50 vs 5.12% at R$500+ | SQL |
| 9 | Freight burden is regional | MA 26.32% of price vs SP 13.85% | SQL |
| 10 | Category quality varies | office_furniture 3.64 vs books_general_interest 4.53 | SQL |
| 11 | Worst established sellers are late, but lateness is not the whole story | 5 sellers, scores 2.39-3.14, late 10.87-28.99% | SQL |
| 12 | Seller revenue is concentrated | Top 10% of 2,970 sellers earn 67.11% | SQL |
| 13 | Lateness concentrated in 3 months | Nov 2017, Feb 2018, Mar 2018 hold 48.4% of late orders on 21.7% of orders | SQL |
| 14 | RJ customers rate lower (candidate) | RJ avg score 3.965 vs 4.156 overall; 1-star 14.75% vs 9.76%; 871 RJ orders are 8+ days late (30.4% of all 8+ late orders on 12.8% of orders) | SQL (Q23, Q24), Power BI |

Findings 1, 6, 10, 11 and 14 are associations; causes have not been tested.

---
