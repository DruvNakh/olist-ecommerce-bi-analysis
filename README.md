# E-Commerce Business Intelligence & Delivery Performance Analytics

An end-to-end data analytics and business intelligence project using the **Brazilian E-Commerce Public Dataset by Olist**. The project explores sales performance, customer purchasing behaviour, delivery efficiency, seller performance, payment patterns and customer reviews.

The workflow covers data exploration, Python-based cleaning and EDA, PostgreSQL database development, SQL business analysis, and interactive Power BI dashboards.

**Currency:** Brazilian Real (R$)

---

## Project Overview

The objective of this project is to analyse e-commerce operations and identify actionable business insights from sales, customer, delivery, seller and review data.

Key questions explored include:

- How did revenue and order volumes evolve over time?
- Which product categories and customer states contribute most to revenue?
- How frequently do customers make repeat purchases?
- How does delivery performance vary across regions?
- What is the relationship between delivery delays and customer reviews?
- How concentrated is revenue among sellers and customers?
- How did the November 2017–March 2018 delivery episode affect Rio de Janeiro?

## Technology Stack

| Area | Tools |
|---|---|
| Programming | Python |
| Data manipulation | Pandas, NumPy |
| Data visualisation | Matplotlib, Seaborn |
| Database | PostgreSQL |
| SQL environment | pgAdmin 4 |
| Business intelligence | Power BI |
| Data modelling | Star schema, Power Query |
| Calculations | DAX |
| Development | Jupyter Notebook, VS Code |
| Version control | Git, GitHub |

## Project Workflow

```text
Raw CSV Dataset
      |
      v
Python Data Exploration
      |
      v
Data Cleaning & Validation
      |
      v
Exploratory Data Analysis
      |
      v
PostgreSQL Database
      |
      v
SQL Business Analysis
      |
      v
Power BI Data Model
      |
      v
Interactive Dashboards
      |
      v
Business Insights & Recommendations
```

## Dataset

**Source:** [Brazilian E-Commerce Public Dataset by Olist – Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)

The dataset contains information about Brazilian e-commerce orders, customers, sellers, products, payments, reviews and delivery.

The project uses the nine original CSV files supplied in the dataset.

Raw data is kept unchanged. Cleaning and transformations are performed separately, with cleaned outputs stored in `data/cleaned/`.

To reproduce the project, download the dataset from Kaggle and place the original CSV files in `data/raw/`.

## Data Cleaning & Exploratory Data Analysis

Python was used to inspect, clean, validate and explore the dataset.

Key activities:

- Examined table structures, data types, missing values and duplicate records.
- Checked primary keys, foreign keys and orphan records.
- Documented cleaning decisions.
- Created seven cleaned CSV files.
- Reconciled order-level item revenue against payment values.
- Investigated the impact of joining order items directly to payments.
- Analysed monthly revenue, categories, customers, delivery performance and reviews.

A key modelling decision was to calculate revenue from delivered order-item prices rather than payment values. Joining order items directly to payments can duplicate item revenue because an order can have multiple payment records.

## PostgreSQL & SQL Analysis

PostgreSQL was used to build the analytical database `olist_bi`, under the `olist` schema.

Database development included:

- Seven relational tables.
- Primary and foreign key constraints.
- Indexes for analytical queries.
- Data loading and row-count validation.
- Six analytical views for Power BI.

SQL analysis covered:

- Revenue, order and average order value metrics.
- Monthly and year-over-year growth.
- Customer retention and repeat purchasing.
- Customer segmentation.
- State-level delivery performance.
- Seller rankings and revenue concentration.
- Freight and payment analysis.
- Review scores and delivery delays.
- Black Friday order-volume analysis.
- Regional delivery-performance comparisons.

The SQL verification work includes Q22–Q27, with Q21 treated as an optional analysis.

## Power BI Dashboard

The Power BI report uses a star-schema model with shared dimensions connected to separate order-item and payment fact tables.

### Dashboard Pages

**1. Executive Overview**

- Revenue, orders and average order value.
- Freight and delivery performance KPIs.
- Monthly revenue trend.
- Top product categories.
- Year, state and category slicers.

**2. Customer & Sales Analytics**

- Unique and repeat customers.
- Repeat purchase rate and revenue contribution.
- Customer order-frequency distribution.
- Revenue by customer state.
- Payment-method analysis.

**3. Delivery & Seller Analytics**

- Average delivery time and late-delivery rate.
- State-level delivery performance.
- Monthly late-delivery trends.
- Review scores by delivery-delay category.
- Top sellers by revenue.

### Dashboard Screenshots

**Executive Overview**

![Executive Overview](images/dashboard_01_executive_overview.png)

**Customer & Sales Analytics**

![Customer and Sales Analytics](images/dashboard_02_customer_sales.png)

**Delivery & Seller Analytics**

![Delivery and Seller Analytics](images/dashboard_03_delivery_sellers.png)

**Power BI Data Model**

![Power BI Data Model](images/powerbi_model_view.png)

## Key Business Insights

The analysis produced the following findings:

1. **Delivery delays are strongly associated with poor reviews.** Average review scores decline from 4.29 for on-time or early deliveries to 1.70 for deliveries at least eight days late.

2. **Growth was primarily volume-driven.** Comparing January–August 2018 with the same period in 2017, orders increased by approximately 139.9% and revenue by 141.1%, while average order value remained broadly stable.

3. **Black Friday generated an exceptional order spike.** On 24 November 2017, the platform recorded 1,147 orders, approximately 7.75 times the median daily order volume.

4. **Observed repeat purchasing was limited.** Approximately 3.00% of unique customers placed two or more delivered orders, contributing 5.51% of revenue.

5. **Revenue was concentrated.** São Paulo contributed approximately 38.3% of revenue, while the top ten product categories contributed 62.43%.

6. **Rio de Janeiro experienced an episodic delivery problem.** Its overall late-delivery rate was 12.11%, with a substantially higher rate during the November 2017–March 2018 episode. Approximately 76.92% of RJ's late orders occurred during that episode.

7. **Delivery estimates were substantially longer than actual delivery times.** Average estimated delivery time was 23.74 days compared with 12.56 actual days. Approximately 78.93% of orders with delivery dates arrived at least seven days earlier than estimated.

These findings describe observed patterns and associations. They do not establish causation.

## Key Verified Metrics

| Metric | Result |
|---|---:|
| Delivered orders | 96,478 |
| Revenue | R$13,221,498.11 |
| Freight | R$2,198,275.64 |
| Average order value | R$137.04 |
| Unique customers | 93,358 |
| Repeat customers | 2,801 |
| Repeat purchase rate | 3.00% |
| Orders with delivery dates | 96,470 |
| Late orders | 6,534 |
| Late-delivery rate | 6.77% |
| Average delivery time | 12.56 days |
| Average review score | 4.156 |

Metrics were cross-checked across Python, SQL and Power BI where applicable.

## Repository Structure

```text
olist-bi-project/
│
├── README.md
├── PROJECT_TRACKER.md
├── .gitignore
├── requirements.txt
│
├── data/
│   ├── raw/
│   └── cleaned/
│
├── notebooks/
│   ├── 01_initial_exploration.ipynb
│   └── 02_eda.ipynb
│
├── scripts/
│   ├── 01_inspect_raw.py
│   ├── 02_explore_raw.py
│   ├── 03_clean_data.py
│   ├── 04_reconcile.py
│   ├── 05_benchmarks.py
│   └── 06_load_postgres.py
│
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
│   ├── 10_insight_verification.sql
│   └── README.md
│
├── powerbi/
│   └── olist_dashboard.pbix
│
├── docs/
│   ├── data_dictionary.md
│   ├── cleaning_decisions.md
│   ├── insights_draft.md
│   ├── final_insights.md
│   ├── dax_measures.md
│   └── benchmark_*.csv
│
└── images/
    ├── dashboard_01_executive_overview.png
    ├── dashboard_02_customer_sales.png
    ├── dashboard_03_delivery_sellers.png
    ├── powerbi_model_view.png
    └── eda_monthly_revenue.png
```

## Reproducibility

1. Download the dataset from Kaggle and place the original CSV files in `data/raw/`.
2. Set up a Python environment and install dependencies:

   ```bash
   pip install -r requirements.txt
   ```

3. Run the notebooks and Python scripts in the documented sequence.
4. Create the PostgreSQL database and schema using the SQL scripts.
5. Load the cleaned data into PostgreSQL.
6. Execute the SQL analysis queries.
7. Open `powerbi/olist_dashboard.pbix` in Power BI Desktop and configure the PostgreSQL connection for your environment.

Database credentials and local connection settings are not included in the repository.

## Author

**Dhruv Vinayak Nakhawa**

Data Analytics | Python | SQL | PostgreSQL | Power BI

---

*This project was developed as an end-to-end portfolio project to demonstrate practical data cleaning, exploratory analysis, relational database development, SQL analytics, data modelling, dashboard development and business interpretation.*
