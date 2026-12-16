# Business Insights and Recommendations (Draft for Step 6.3 verification)

Olist Brazilian E-Commerce, Sep 2016 to Oct 2018. Scope: delivered orders with items (96,478 orders, R$13,221,498.11 revenue). Amounts in R$.
Trend window: Jan 2017 to Aug 2018. Late = delivered date after estimated date (date part), on 96,470 orders with a delivery date.

**How to read the status lines.** "Verified" means the number was reproduced in the sources listed. "To verify (6.3)" means it is still derived from rounded figures or from Python only. Recommendations are proposals; none has been tested, and the dataset has no conversion, cost or carrier data.

---

## Insight 1: Severe late delivery is the clearest driver of bad reviews

| Delivery vs promised date | Orders | Avg score | 1-star (reviewed orders) |
|---|---|---|---|
| On time / early | 89,936 | 4.29 | 6.62% |
| 1-3 days late | 1,870 | 3.29 | 25.11% |
| 4-7 days late | 1,802 | 2.10 | 58.58% |
| 8+ days late | 2,862 | 1.70 | 69.83% |

- 6.77% of orders are late (6,534). The 8+ day group is only 2.97% of orders but scores 1.70.
- Promises are conservative: mean estimate 23.74 days vs mean actual 12.56; the median order arrives 11.9 days before the promised date, and 78.93% arrive 7 or more days early. On-time is the norm, so the damage comes from the late tail.
- Platform review profile: average 4.156, 59.22% five-star, 9.76% one-star.
- **Recommendation:** track "% of orders 8+ days late" as a headline KPI; contact customers proactively when an order is at risk; calibrate promised dates by state instead of one padded estimate (shorter promises may lift conversion but would raise the late rate, so test before rolling out).
- **Caveat:** an association, not proven causal. Even on-time orders get 1 star 6.62% of the time.
- **Status:** verified in Python, SQL (Q16, Q22, Q23) and Power BI (page 3). Dashboard: page 3.

## Insight 2: Lateness is episodic, concentrated in three months

- Late rate by month: Nov 2017 12.40%, Feb 2018 14.13%, Mar 2018 18.96%. Together they hold 3,158 of 6,531 late orders in the window (48.4%) on 20,846 of 96,203 orders (21.7%).
- All other months combined: 3,373 late of 75,357 orders (4.48%).
- Nov 2017 coincides with the Black Friday volume peak (7,288 orders). Feb and Mar 2018 had ordinary volume (6,555 and 7,003 vs 7,069 in Jan and 6,798 in Apr), so volume alone does not explain them.
- **Recommendation:** investigate Feb-Mar 2018 operations (carrier and seller handoff data are not in this dataset); plan logistics capacity ahead of promotional peaks; alert when the monthly late rate passes a set threshold (for example 8%).
- **Caveat:** the cause is not established.
- **Status:** verified in SQL (Q18) and Power BI (page 3 monthly chart). The 4.48% is exact arithmetic from the Q18 counts. Dashboard: page 3.

## Insight 3: Rio de Janeiro (RJ) is the delivery hotspot, and its reviews suffer

- RJ is 12,350 orders (12.8% of delivered orders) with 1,495 late (12.11%), against 4.49% in SP and 4.57% in MG.
- The SP-seller to RJ-customer lane is 8,158 orders (66% of RJ) and 14.12% late. RJ-seller to RJ-customer is 4.71% late.
- Mostly one episode: RJ late rates in Nov 2017 to Mar 2018 were 25.99%, 23.99%, 13.06%, 34.02% and 34.49%, against 1.27–6.86% in most other months.
- **76.92% of RJ's late orders occurred during this five-month episode** (1,150 of 1,495).
- Severe delays: 7.05% of RJ orders arrive 8+ days late vs 2.37% in the rest of Brazil (871 of 12,350 vs 1,991 of 84,120).
- Reviews: RJ average score 3.965 vs 4.184 elsewhere; 1-star 14.75% vs 9.03%.
- Within every delivery-delay bucket, RJ has a lower average review score and a higher one-star share than the rest of Brazil.
- **Recommendation:** review carrier performance on the SP to RJ lane; set RJ-specific delivery promises; monitor RJ separately in the monthly report.
- **Caveat:** delivery delays do not fully explain RJ's review gap. The comparison shows an association, not its underlying cause.
- **Status:** verified in SQL (Q9, Q10, Q17b, Q18, Q24, Q26, Q27) and Power BI. Dashboard: page 3, click the RJ column.

## Insight 4: Growth was volume-driven and flattened in 2018

- Jan-Aug 2018 vs Jan-Aug 2017: orders +139.9% (21,998 to 52,783), revenue +141.1% (R$2.99M to R$7.22M). AOV was flat: R$136.08 to R$136.75.
- Monthly revenue stayed between R$826k and R$978k throughout 2018.
- Black Friday 2017: 1,147 orders on 24 Nov (about 7.75 times the median day). November revenue was R$987,765.37 (+52.37% on October), then fell 26.50% in December.
- **Recommendation:** with basket size flat, test basket-building (bundles, free-shipping thresholds, cross-sell); plan promotions together with logistics capacity (see Insight 2).
- **Caveat:** the window ends Aug 2018, so "plateau" describes eight months only.
- **Status:** verified in SQL (Q2, Q3) and Power BI (page 1). The Black Friday day figures are Python only; to verify (6.3).

## Insight 5: Customers rarely come back

- Only 2,801 of 93,358 customers (3.00%) ordered more than once, and they bring 5.51% of revenue.
- Repeat customers' average order is smaller (R$123.02 vs R$137.96), and their later orders are no larger than their first (R$122.89 vs R$123.17). The average gap between orders is 79.2 days.
- **Recommendation:** build a post-purchase campaign timed around the typical 2-3 month return window; track repeat rate by acquisition month.
- **Caveat:** customers acquired late had little time to return, so 3.00% is a low observed rate, not a final one. We have not tested whether a bad first delivery reduces repeat purchases.
- **Status:** verified in Python, SQL (Q5-Q7) and Power BI (page 2).

## Insight 6: Freight punishes cheap items and distant states

- Freight is 16.63% of item revenue overall, but 47.07% of price on items under R$50, falling to 5.12% on items of R$500 or more.
- On 10.18% of sub-R$50 items, freight exceeds the item price. These items are 34.7% of items but only 9.1% of revenue.
- Freight burden by state: MA 26.32% of price (PB highest per order at R$48.84), against 13.85% in SP (R$17.33 per order). The six highest-burden states (MA, PE, PB, PA, CE, BA) all have late rates above the 6.77% platform rate.
- **Recommendation:** test free-shipping thresholds or freight subsidies on low-price items; evaluate regional fulfilment for the North and Northeast.
- **Caveat:** no conversion or cart data, so the effect of freight on demand is untested. The state link with lateness is an association.
- **Status:** verified in SQL (Q13, Q14).

## Insight 7: Revenue is concentrated, and some big sellers and categories under-deliver on quality

- By customer state: SP 38.33% of revenue; SP, RJ and MG together 63.4%.
- Top 10 categories: 62.43%. Top 25% of customers: 62.53%. Top 10% of the 2,970 selling sellers: 67.11%; the top seller alone is 1.72%.
- Quality gaps: bed_bath_table is the 3rd-largest category by revenue (R$1,023,434.76, 9,272 orders) but scores 4.00 vs 4.156 platform; office_furniture scores 3.64 (17.2% 1-star). Five of the top 10 sellers are late more often than the 6.77% platform rate (7.91-10.50%).
- The worst established sellers (50+ orders) score 2.39 to 3.14 and are late 10.87-28.99% of the time, though lateness alone does not explain their scores.
- **Recommendation:** introduce a seller scorecard (late %, average score) for the top sellers; targeted quality review for bed_bath_table and office_furniture; track dependence on the SP-RJ-MG region.
- **Caveat:** the worst-seller group is small (69 to 184 orders each); category causes are untested.
- **Status:** verified in SQL (Q4, Q8, Q11, Q12, Q19, Q20) and Power BI (pages 1-3).

---

## To verify in Step 6.3
1. Black Friday day figures and the median daily orders (Insight 4).
2. Exact share of RJ late orders in Nov 2017 to Mar 2018 (Insight 3).
3. RJ vs rest review score within each delay bucket (Insight 3, Q27).
