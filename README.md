# Cart Abandonment Analysis | Google Merchandise Store (GA4)

**Why do 81% of shoppers who add an item to the cart not buy? Where do they leave, who are they, and what does it cost?**

**Tools:** BigQuery SQL → Python (pandas, statsmodels) → Power BI (DAX) → Excel

---

## 1. Project at a glance

| | |
|---|---|
| **Question** | Why do 81% of add-to-cart sessions end without a purchase? |
| **Data** | Google Merchandise Store GA4 sample, 1 Nov 2020 – 31 Jan 2021 ([source](https://developers.google.com/analytics/bigquery/web-ecommerce-demo-dataset)) |
| **Size** | 360,129 sessions · 270K users · 15.2K add-to-cart sessions |
| **What I built** | SQL session table, Python analysis and statistical test, 3-page Power BI dashboard, data dictionary |
| **Main result** | New visitors abandon more (87% vs 73%). Two checkout steps lose most shoppers. About $1.0M potential lost revenue. |

---

## 2. Dashboard

Download: [Power BI file](dashboard/Cart_Abandonment_Dashboard.pbix) · [PDF version](dashboard/Cart_Abandonment_Dashboard.pdf)

**Page 1: Overview**
![Overview](images/overview.png)

**Page 2: Money Impact**
![Money Impact](images/money-impact.png)

**Page 3: Solution**
![Solution](images/solution.png)

---

## 3. Key results

| Metric | Value |
|---|---|
| Abandonment rate | **81%** (12.3K of 15.2K cart sessions) |
| New visitors abandon | **87.4%** |
| Returning visitors abandon | **72.6%** |
| Gap | **14.8 points** |
| Odds ratio (new vs returning) | **2.62×** (95% CI 2.41 – 2.85, p < 0.001) |
| Purchase revenue | $362K (average order $81.45) |
| Potential lost revenue | **about $1.0M** (12.3K abandoned sessions × $81.45) |
| Recovery scenario | Every 10% recovered adds about $100K (about +28% revenue) |

---

## 4. What I found

| # | Finding | Evidence | What to do |
|---|---|---|---|
| 1 | **New visitors abandon more** | 87.4% vs 72.6%. Odds are 2.62× higher. The gap shows in every device and traffic source | Focus fixes on new visitors |
| 2 | **Biggest drop: cart → checkout** | 60% leave (15.2K → 6.0K sessions). The data can't explain why | Re-engage them (see 4) |
| 3 | **Second drop: shipping → payment** | 35% leave (6.0K → 3.9K). New visitors 52%, returning 17%. Shipping and tax show up here but aren't recorded. Only card payments appear in the data | Test more payment methods. Record shipping and tax at this step |
| 4 | **Shoppers don't leave the site** | 88% keep browsing after abandoning, 9% leave. Only 1.9% of abandoned sessions buy within 7 days (0.9% same day) | Remarketing and on-site reminders |
| 5 | **Higher-value carts abandon less** | New 94% → 81%, returning 83% → 68% from the lowest to the highest cart value tier | A discount is not an obvious fix. Test it |

Funnel (sessions): Product view 77.0K → Add to cart 15.2K → Start checkout 6.0K → Add shipping 6.0K → Add payment 3.9K → Purchased 2.8K

---

## 5. How I did it (tool → action)

| Step | Tool | Action | File |
|---|---|---|---|
| 1 | BigQuery SQL | Flatten nested GA4 events (UNNEST items and event_params) into one row per session | [01_session_table.sql](sql/01_session_table.sql) |
| 2 | BigQuery SQL | Group by device, country, source, user type, checkout step, cart value tier | [02_group_tables.sql](sql/02_group_tables.sql) |
| 3 | BigQuery SQL | Category abandonment at session level | [03_category_session_level.sql](sql/03_category_session_level.sql) |
| 4 | BigQuery SQL | Check the data: counts, quantities, cart value, missing revenue | [04_data_checks.sql](sql/04_data_checks.sql) |
| 5 | Python (pandas) | Find outliers with the IQR rule (cutoff $2,697.50), create cart value tiers | [Notebook](notebooks/GA4_Cart_Abandonment_Analysis.ipynb) |
| 6 | Python (statsmodels) | Logistic regression with user-clustered errors, Wald test | [Notebook](notebooks/GA4_Cart_Abandonment_Analysis.ipynb) |
| 7 | Power BI (DAX) | Build relationships and measures: abandonment, funnel steps, odds ratio, recovery scenario | [.pbix file](dashboard/Cart_Abandonment_Dashboard.pbix) |
| 8 | Power BI | Build 3 pages with slicers and page navigation | [PDF](dashboard/Cart_Abandonment_Dashboard.pdf) |
| 9 | Excel | Data dictionary: column definitions and a y/n importance flag | [Data_Dictionary.xlsx](docs/Data_Dictionary.xlsx) |

---

## 6. Data model

**Main table: `Session_table` (one row per session, 360,129 rows)**

| Column | Meaning |
|---|---|
| session_key | user ID + session ID |
| session_date, first_interac_time | Date and time of the first event |
| category | Device type (desktop, mobile, tablet) |
| country, medium | Country and traffic source |
| user_type | New (first session) or Returning |
| has_view_item … has_purchase | 1/0 flags for each funnel step |
| purchase_revenue | Revenue of the session (blank if no purchase) |
| total_a2c_value | Value of items added to cart |

Other tables: device, country, source, user type, checkout steps, cart value tiers, activity after abandoning, 7-day purchases.

---

## 7. Definitions

| Term | Meaning |
|---|---|
| Abandoned session | Added to cart, no purchase in the same session |
| Abandonment rate | Abandoned sessions ÷ add-to-cart sessions |
| Step drop-off | Share of sessions lost between one step and the next |
| New visitor | First session of that user |
| Average order value | Purchase revenue ÷ purchase sessions with a revenue value ($362K ÷ 4,446 = $81.45) |
| Potential lost revenue | Abandoned sessions × average order value. A potential, not guaranteed |
| Odds ratio | New visitors' odds of abandoning ÷ returning visitors' odds. 1× means no difference |

---

## 8. Statistical test

- **Question:** do new visitors abandon more, or is it chance?
- **Method:** logistic regression (abandoned yes/no ~ new visitor yes/no) on 15,188 cart sessions (8,853 new, 6,335 returning). Errors grouped by user. Wald test.
- **Result:** odds ratio **2.62** (95% CI 2.41 – 2.85), p < 0.001. New visitors' odds of abandoning are about 2.6× returning visitors'.
- **Limit:** the model has only visitor type. The gap holds inside every device and traffic source (new 85.7 – 89.2%, returning 67.7 – 75.8%), so those don't explain it. This shows association, not cause.

---

## 9. Data checks and issues

| Issue | What I found | What I did |
|---|---|---|
| Item matching failed | Only 2,510 of 14,072 purchased items (18%) had a matching add-to-cart in the same session | Used session-level matching. Category abandonment is session-level and not additive |
| Cart value too high | Cart value was a median 19× purchase revenue on 2,573 buying sessions. The best of 4 fixes was still 10×. Buyers have a median 48 add-to-cart events and there is no remove-from-cart event | Lost revenue = abandoned sessions × average order value |
| Extreme quantities | 12 item rows have quantity over 1,000 (max 2.3 billion) | Excluded from the cart value tiers with the IQR cutoff |
| Missing revenue | 402 purchase sessions (450 purchase events) have no revenue value in any field | Kept. Revenue and average order value are about 8% understated |
| Purchases without add-to-cart | 2,000 purchase sessions have no add-to-cart event | Outside the abandonment rate |
| Add-to-cart gap | Events missing in about the first 2 weeks of Nov 2020 (checked by hand) | Flagged on the trend chart |
| Cost fields | Shipping value is empty. Shipping tier and tax are recorded only at purchase. Coupons are in 0.07% of events | Can't measure cost-driven drop-off. Tracking recommended |
| Session table | 360,129 rows = 360,129 distinct sessions | No duplicates |
| Cart value tiers | Built from gross cart value | Show relative groups, not exact spend |

---

## 10. Limitations

- Observational data: shows association, not cause.
- The test only has visitor type (unadjusted for other factors).
- 3 months of data (Nov 2020 – Jan 2021, includes the holiday peak).
- Returning visitors are tracked by anonymous ID, so cross-device returns are missed.

---

## 11. Recommendations

| # | Recommendation | Why | Status |
|---|---|---|---|
| 1 | Record shipping cost, tier and tax at the shipping and payment steps | Now saved only at purchase, so their effect can't be measured | Tracking change |
| 2 | Test more payment methods for new visitors | 52% of new visitors drop at payment vs 17%. Only cards appear in the data | Needs A/B test |
| 3 | Test a discount on top-volume categories against a control group | Higher-value carts abandon less, so price may not be the cause | Needs A/B test |
| 4 | Re-engage abandoners | 88% keep browsing, only 1.9% buy within 7 days | Needs A/B test |

---

## 12. Repository

```
cart-abandonment-analysis/
├── README.md
├── images/              overview.png, money-impact.png, solution.png
├── sql/                 01_session_table.sql, 02_group_tables.sql,
│                        03_category_session_level.sql, 04_data_checks.sql
├── notebooks/           GA4_Cart_Abandonment_Analysis.ipynb
├── dashboard/           Cart_Abandonment_Dashboard.pbix, .pdf
└── docs/                Data_Dictionary.xlsx
```

**To reproduce:**
1. Run the 4 SQL files in BigQuery (replace the project and dataset name with yours).
2. Export the result tables to CSV.
3. Run the notebook (set the CSV paths).
4. Open the `.pbix` and refresh the data from your CSVs.

---

## 13. Author

**[Your Name]** · [LinkedIn](https://www.linkedin.com/in/your-profile) · [Email](mailto:your@email.com)

I worked 1.5 years in digital marketing (agency, Meta Ads and Google Ads). Shoppers who add to cart and leave are the ones that ad money was already spent on, so I picked this problem.
