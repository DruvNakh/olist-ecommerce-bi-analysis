# Insights Log (working log)

This is the running log of every finding, kept for traceability. The final, merged deliverable is `final_insights.md`.
Status key: PY = Python, SQL = PostgreSQL query (Q number), PBI = Power BI. "Pending" means not yet reproduced.

| # | Finding | Evidence | Verified in |
|---|---|---|---|
| 1 | Late delivery is strongly associated with bad reviews | Avg score 4.29 on time vs 1.70 at 8+ days late; among reviewed orders 1-star share 6.62% / 25.11% / 58.58% / 69.83% across the four delay buckets | PY, SQL (Q16), PBI; association, not proven causal |
| 2 | Volume-driven growth, then a 2018 plateau | Jan-Aug 2018 vs 2017: orders +139.9% (21,998 to 52,783), revenue +141.1% (R$2.99M to R$7.22M); AOV flat (R$136.08 to R$136.75); 2018 monthly revenue stayed in R$826k-978k | PY, SQL (Q2, Q3), PBI |
| 3 | Black Friday 2017 | 1,147 orders on 24 Nov 2017, 7.75 times the median day (148); next busiest day 487 orders (3.29 times); Nov 2017 revenue R$987,765.37 (+52.37% MoM), then -26.50% in Dec | PY, SQL (Q2, Q25), PBI |
| 4 | Weak observed repeat purchasing | 2,801 of 93,358 customers (3.00%) ordered 2+ times and give 5.51% of revenue; repeat AOV R$123.02 vs R$137.96 one-time; later orders no larger than first (R$122.89 vs R$123.17); average 79.2 days between orders. Low observed rate, partly because late-acquired customers had little time to return | PY, SQL (Q5-Q7), PBI |
| 5 | Revenue concentration | SP 38.33% of revenue; SP+RJ+MG 63.4%; top 10 categories 62.43%; top 25% of customers 62.53% | PY, SQL (Q4, Q8, Q13), PBI |
| 6 | RJ delivery problem is episodic | RJ late 12.11% overall (1,495 orders). RJ late rate was 25.99% / 23.99% / 13.06% / 34.02% / 34.49% in Nov 2017-Mar 2018 vs 1.27%-6.88% in the other months; about 77% of RJ late orders fall in those 5 months (approximate, from rounded rates). Non-RJ also elevated then (10.21% / 4.87% / 4.70% / 11.05% / 16.78%). SP-seller to RJ lane: 8,158 orders (66% of RJ), 14.12% late vs 5.28% SP to MG and 4.71% RJ to RJ | PY, SQL (Q9, Q10, Q17b, Q18), PBI; Q21 not run (optional); exact 77% pending (Q26); cause not established |
| 7 | Padded delivery estimates | Mean estimate 23.74 days vs mean actual 12.56; median order arrives 11.9 days before the promised date; 78.93% arrive 7+ days early | PY, SQL (Q22) |
| 8 | Freight punishes cheap items | Freight = 47.07% of price under R$50 vs 5.12% at R$500+; freight > price on 10.18% of sub-R$50 items; those items are 34.7% of items but 9.1% of revenue | SQL (Q14) |
| 9 | Freight burden is regional | MA 26.32% of price vs SP 13.85%; PB highest freight per order (R$48.84 vs R$17.33 in SP); the six highest-burden states all exceed the 6.77% platform late rate | SQL (Q13); state-level association |
| 10 | Category quality varies | Among 32 categories with 300+ orders: office_furniture 3.64 (17.2% 1-star) vs books_general_interest 4.53; bed_bath_table (3rd by revenue) 4.00 vs 4.156 platform | SQL (Q19); cause not tested |
| 11 | Worst established sellers are late, but lateness is not the whole story | 5 sellers (69-184 orders), scores 2.39-3.14, late 10.87-28.99% vs 6.77% platform; highest late rate does not have the lowest score | SQL (Q20); small samples |
| 12 | Seller revenue is concentrated | 2,970 sellers with delivered sales; top 10% (297) earn 67.11% of revenue; top seller 1.72%, top 10 sellers 13.27% (9 of the 10 are in SP) | SQL (Q11, Q12) |
| 13 | Lateness concentrated in 3 months | Nov 2017 12.40%, Feb 2018 14.13%, Mar 2018 18.96%: 48.4% of late orders on 21.7% of orders; all other months 4.48%. Nov 2017 coincides with the Black Friday peak; Feb-Mar 2018 volume was normal | SQL (Q18), PBI |
| 14 | RJ customers rate lower, partly but not only because of lateness | RJ avg score 3.965 vs 4.184 elsewhere; 1-star 14.75% vs 9.03%; 8+ days late on 7.05% of RJ orders vs 2.37% elsewhere (871 orders = 30.4% of all 8+ late orders from 12.8% of orders). RJ scores are lower than the rest in every delay bucket | SQL (Q24, Q27), PBI |

## Open items
- Q26: exact share of RJ late orders in Nov 2017-Mar 2018 (replaces the approximate 77%).
- Q21 was skipped (optional).
