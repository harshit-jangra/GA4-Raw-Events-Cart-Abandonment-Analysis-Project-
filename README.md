# Cart Abandonment Analysis | Google Merchandise Store

**Why do 4 in 5 shoppers who add an item to the cart leave without buying, and what does it cost the store?**

- **Tools:** BigQuery SQL · Python (pandas, statsmodels) · Power BI (DAX) · Excel
- **Data:** Google Merchandise Store GA4 sample data, 1 Nov 2020 – 31 Jan 2021 ([source](https://developers.google.com/analytics/bigquery/web-ecommerce-demo-dataset))
- **Size:** 360,129 visits (sessions) · 270K users · 15.2K visits with an item added to the cart

---

## Index

| # | Section | What's inside |
|---|---|---|
| 1 | [Business Problem](#1-business-problem) | The problem, the numbers, the questions to answer |
| 2 | [Approach](#2-approach) | Steps, tools, definitions, how lost revenue is estimated |
| 3 | [Limitations of Data](#3-limitations-of-data) | What the data can and can't tell us |
| 4 | [Findings](#4-findings) | Key numbers and what I found |
| 5 | [Recommendations](#5-recommendations) | What the business should do next |
| 6 | [Dashboard](#6-dashboard) | 3 dashboard pages and downloads |
| 7 | [Repository Structure](#7-repository-structure) | Which file is where |
| 8 | [How to Reproduce](#8-how-to-reproduce) | Run it yourself |
| 9 | [Author](#9-author) | About me |

---

## 1. Business Problem

### Problem statement

- Shoppers who add an item to the cart are the closest to buying, yet **about 4 in 5 leave without buying**.
- Marketing money was already spent to bring them to the store. When they leave, that spend and the sale are both lost.
- The store does not know **who** leaves, **at which step** they leave, or **how much money** is at stake.
- **Goal:** find where and who, size the money at stake, and suggest what to test first.

### The problem in numbers

| What | Number |
|---|---|
| Cart visits that end without a purchase | **81.23%** (12,325 of 15,173) |
| Potential revenue left on the table | **$1.00M** (vs $362.11K actual revenue) |
| New shoppers vs returning shoppers who leave | **87.41%** vs **72.59%** |
| Abandoned carts that buy within 7 days | **1.9%** |

### Business questions to answer

| # | Question | Answered in |
|---|---|---|
| 1 | How many shoppers with items in the cart leave without buying? | [Findings](#4-findings) |
| 2 | Who leaves most: new or returning, which device, country, traffic source? | [Findings](#4-findings) |
| 3 | At which checkout step do we lose them? | [Findings](#4-findings) |
| 4 | What do they do after leaving? Do they come back? | [Findings](#4-findings) |
| 5 | How much revenue is at stake? | [Findings](#4-findings) |
| 6 | Is the new vs returning gap real, or just chance? | [Statistical test](#24-statistical-test) |
| 7 | What should the business do next? | [Recommendations](#5-recommendations) |

---

## 2. Approach

### 2.1 Workflow

| Step | Tool | What I did | File |
|---|---|---|---|
| 1 | Excel | Listed all 108 raw columns (including nested arrays), marked important ones y/n, listed unique event names and event parameters | [GA4_Fields_Definitions.xlsx](Excel/GA4_Fields_Definitions.xlsx) |
| 2 | BigQuery SQL | Flattened nested event data into one row per visit | [Session Table Query.sql](SQL/Session%20Table%20Query.sql) |
| 3 | BigQuery SQL | Counted visits and users at each shopping step | [Session Counts](SQL/Session%20Counts%20by%20each%20shopping%20step.sql) · [Users Count](SQL/Users%20count%20by%20each%20shopping%20step.sql) |
| 4 | BigQuery SQL | Abandonment rate by category, country, device, traffic source and visitor type | [Group Analysis Queries](SQL/Group%20Analysis%20Queries) (7 files) |
| 5 | BigQuery SQL | Checkout drop-off, behaviour after abandoning, buy-back in 1/3/7 days, weekly trend, hourly rate | [Checkout Steps](SQL/Checkout%20Steps%20Analysis%20by%20Visitor%20Type.sql) · [Behaviour](SQL/Behaviour%20check%20after%20Add%20to%20cart.sql) · [Buy-back](SQL/If%20purchased%20within%20%201%2C%203%20%26%207%20days.sql) · [Weekly](SQL/Weekly%20Analysis%20Query.sql) · [Hourly](SQL/Abandonment%20Rate%20by%20Hour.sql) |
| 6 | BigQuery SQL | Handled blank values and validated the data | [Null Handling](SQL/Null%20Handling.sql) · [Data Validation](SQL/Helper%20-%20Data%20Validation%20Queries.sql) |
| 7 | Python (pandas) | Removed extreme cart values with the IQR rule (cutoff $2,697.50), built 4 cart-value tiers | [Notebook](Python%20Notebooks/GA4_Cart_Abandonment_Analysis%20%281%29.ipynb) |
| 8 | Python (statsmodels) | Logistic regression with user-level errors, Wald test | [Notebook](Python%20Notebooks/GA4_Cart_Abandonment_Analysis%20%281%29.ipynb) |
| 9 | Power BI (DAX) | Built a 3-page dashboard with slicers, page navigation and a recovery slider | [.pbix file](Dashboard%20Files/Cart%20Abandonment%20Analysis%20Dashboard.pbix) |
| 10 | Power BI | Added findings, limitations and recommendations to the Solution page | [PDF version](Dashboard%20Files/Cart%20Abandonment%20Analysis%20Dashboard.pdf) |

### 2.2 Key definitions

| Term | Meaning |
|---|---|
| Visit (session) | One shopping visit by a user to the store |
| Abandoned cart visit | Item added to the cart, no purchase in the same visit |
| Abandonment rate | Abandoned visits ÷ visits with an item added (12,325 ÷ 15,173 = 81.23%) |
| Step drop-off | Share of visits lost between one step and the next |
| New / Returning visitor | First visit of that user / any later visit |
| Average order value (AOV) | Purchase revenue ÷ purchases with a revenue value ($362.11K ÷ 4,446 = $81.45) |
| Potential lost revenue | Abandoned visits × AOV. A potential, not a guaranteed loss |
| Odds ratio | New visitors' odds of abandoning ÷ returning visitors' odds. 1× = no difference |

### 2.3 How potential lost revenue is estimated

- **Formula:** abandoned visits × AOV = 12,325 × $81.45 ≈ **$1.00M**
- **Why not add up the cart values?**
  - Cart value was a median **19×** purchase revenue on 2,573 buying visits
  - The best of 4 fixes was still **10×**
  - Buyers have a median of 48 add-to-cart events and there is no remove-from-cart event
- **Recovery slider (dashboard):** default 8% recovered = **+$80.31K** (total revenue $442.42K)
- **Rule of thumb:** every 10% recovered ≈ **+$100K** (about +28% revenue)

### 2.4 Statistical test

| | |
|---|---|
| **Question** | Do new visitors abandon more, or is it chance? |
| **Method** | Logistic regression (abandoned yes/no ~ new visitor yes/no), errors grouped by user, Wald test |
| **Data** | About 15.2K cart visits (new and returning) |
| **Result** | Odds ratio **2.62×**, 95% CI **2.41 – 2.85**, **p < 0.001** |
| **Reading** | New visitors' odds of abandoning are about 2.6× returning visitors' (odds, not probability) |
| **Limit** | Only visitor type is in the model. The gap holds inside every device and traffic source (new 85.7 – 89.2%, returning 67.7 – 75.8%), so those don't explain it. Shows association, not cause |

### 2.5 Main data table

One row per visit · 360,129 rows

| Column group | Columns |
|---|---|
| ID and time | session_key, user_pseudo_id, session_date, first_interac_time |
| Who | user_type (New / Returning), country, medium (traffic source), category (device type) |
| Funnel flags (1/0) | has_view_item, has_add_to_cart, has_begin_checkout, has_add_shipping_info, has_add_payment_info, has_purchase |
| Money | purchase_revenue (blank if no purchase), total_a2c_value (value of items added) |

---

## 3. Limitations of Data

### 3.1 Data issues

| # | Issue | What I found | What I did / impact |
|---|---|---|---|
| 1 | Cost fields not tracked | Shipping value is empty. Shipping tier and tax are saved only at purchase. Coupons appear in 0.07% of events | Can't measure if cost causes drop-off |
| 2 | Cart value not reliable | Median 19× purchase revenue. No remove-from-cart event | Lost revenue = abandoned visits × AOV |
| 3 | Missing revenue | 402 purchase visits (450 events) have no revenue value in any field | Kept. Revenue and AOV are about 8% understated |
| 4 | Purchases without add-to-cart | 2,000 purchase visits have no add-to-cart event | Left out of the abandonment rate |
| 5 | Add-to-cart gap | Events missing in about the first 2 weeks of Nov 2020 (checked by hand) | Flagged on the weekly trend chart |
| 6 | Extreme quantities | 12 item rows have quantity over 1,000 (max 2.3 billion) | IQR rule removed 1,516 carts (about 10%) above $2,697.50 from cart-value tiers |
| 7 | Item matching failed | Only 2,510 of 14,072 purchased items (18%) had a matching add-to-cart in the same visit | Category analysis is at visit level, not additive |
| 8 | Two steps have the same count | Start checkout and add shipping both have 6.0K visits | Shows 0% drop-off between them |

### 3.2 Analysis limits

| # | Limit | Meaning |
|---|---|---|
| 1 | Observational data | Shows association, not cause |
| 2 | Test uses visitor type only | Not adjusted for other factors |
| 3 | 3 months of data | Includes the holiday peak |
| 4 | Returning visitors tracked by anonymous ID | Cross-device returns are missed |
| 5 | Cart-value tiers use gross cart value | Show relative groups, not exact spend |

---

## 4. Findings

### 4.1 Key numbers

| Metric | Value |
|---|---|
| Visits / users | 360.13K / 270.15K |
| Visits with an item added to cart | 15,173 |
| Purchases after add-to-cart | 2,848 |
| Abandoned cart visits | 12,325 |
| **Abandonment rate** | **81.23%** |
| New visitors abandon | **87.41%** |
| Returning visitors abandon | **72.59%** |
| Gap | **+14.8 points** |
| Odds ratio (new vs returning) | **2.62×** (95% CI 2.41 – 2.85, p < 0.001) |
| Purchase revenue | $362.11K (402 purchases have no value) |
| Average order value | $81.45 |
| **Potential lost revenue** | **$1.00M** (about 2.8× actual revenue) |

### 4.2 What I found

| # | Finding | Evidence | Check it in |
|---|---|---|---|
| 1 | **New visitors abandon more** | 87.41% vs 72.59%, odds 2.62×. Same pattern in every country (e.g. Italy 92.04% vs 76.53%), device and traffic source | [Notebook](Python%20Notebooks/GA4_Cart_Abandonment_Analysis%20%281%29.ipynb) · [By visitor type](SQL/Group%20Analysis%20Queries/Abandonment%20Rate%20by%20Visitor%20Type.sql) |
| 2 | **Device is not the cause** | Desktop 81.71%, tablet 80.69%, mobile 80.57% | [By device](SQL/Group%20Analysis%20Queries/Abandonment%20Rate%20by%20Devices.sql) · [Device × visitor type](SQL/Group%20Analysis%20Queries/Abandonment%20Rate%20of%20Devices%20by%20Visitor%20Type.sql) |
| 3 | **Biggest drop: cart → checkout** | 60% leave (15.2K → 6.0K visits). The data can't explain why. 88% stay on the site, so some may be comparing products (hypothesis) | [Session counts](SQL/Session%20Counts%20by%20each%20shopping%20step.sql) |
| 4 | **Second drop: shipping → payment** | 35% leave (6.0K → 3.9K). New 52% vs returning 17%. Shipping and tax are not in the data and only card payments appear (hypothesis) | [Checkout steps](SQL/Checkout%20Steps%20Analysis%20by%20Visitor%20Type.sql) |
| 5 | **Shoppers don't leave the site** | 88% keep browsing after abandoning (48% engage, 40% browse products). Only 9% leave | [Behaviour after add-to-cart](SQL/Behaviour%20check%20after%20Add%20to%20cart.sql) |
| 6 | **Very few come back and buy** | Only 1.9% of abandoned visits buy within 7 days | [Buy-back in 1, 3, 7 days](SQL/If%20purchased%20within%20%201%2C%203%20%26%207%20days.sql) |
| 7 | **Higher-value carts abandon less** | New 94% → 81%, returning 83% → 68% from the lowest to the highest cart-value tier | [Notebook](Python%20Notebooks/GA4_Cart_Abandonment_Analysis%20%281%29.ipynb) |
| 8 | **Category abandonment varies** | Top 10 categories range from 58% (Drinkware) to 87% (Hats). Home/Apparel 81%, Home/New 78% | [By category](SQL/Group%20Analysis%20Queries/Abandonment%20Rate%20by%20Categories.sql) |
| 9 | **Lost revenue follows traffic** | Desktop $0.59M, mobile $0.39M, tablet $0.02M | [Dashboard page 2](#6-dashboard) |
| 10 | **Holiday peak** | Weekly purchases (with add-to-cart) peak at 580 in December and fall to a low of 96 afterwards | [Weekly trend](SQL/Weekly%20Analysis%20Query.sql) |

**Funnel (visits):** Product view 77.0K → Add to cart 15.2K → Start checkout 6.0K → Add shipping 6.0K → Add payment 3.9K → Purchased 2.8K

---

## 5. Recommendations

| # | Recommendation | Why | Type |
|---|---|---|---|
| 1 | Record shipping cost, tier and tax at the shipping and payment steps | Now saved only at purchase, so their effect can't be measured | Tracking change |
| 2 | Test more payment methods for new visitors | 52% of new visitors drop at payment vs 17% of returning. Only cards appear in the data | **A/B test** |
| 3 | Test a discount on top-volume categories against a control group | Higher-value carts abandon less, so price may not be the cause | **A/B test** |
| 4 | Re-engage abandoners with UI/UX changes, on-site reminders and remarketing | 88% keep browsing, yet only 1.9% buy within 7 days | UI/UX change |

- **Potential impact:** every 10% of abandoned value recovered ≈ **+$100K** (about +28% revenue)
- **Before rollout:** recommendations 2 and 3 must be validated by A/B tests

---

## 6. Dashboard

**Download:** [Power BI file (.pbix)](Dashboard%20Files/Cart%20Abandonment%20Analysis%20Dashboard.pbix) · [PDF version](Dashboard%20Files/Cart%20Abandonment%20Analysis%20Dashboard.pdf)

**Page 1: Overview** (KPIs, shopping steps, weekly trend, abandonment by group)

![Page 1 Overview](Images/Screenshot%20-%20Page%201%20%28%20Overview%20%29.png)

**Page 2: Money Impact** (lost revenue, recovery slider, buy-back in 7 days, cart-value tiers)

![Page 2 Money Impact](Images/Screenshot%20-%20Page%202%20%28%20Money%20Impact%20%29.png)

**Page 3: Solution** (statistical test, user activity, checkout drop-off, categories, limitations, recommendations)

![Page 3 Solution](Images/Screenshot%20-%20Page%203%20%28%20Solution%20%29.png)

---

## 7. Repository Structure

```
GA4-Raw-Events-Cart-Abandonment-Analysis-Project-/
├── README.md
├── Dashboard Files/
│   ├── Cart Abandonment Analysis Dashboard.pbix
│   └── Cart Abandonment Analysis Dashboard.pdf
├── Excel/
│   └── GA4_Fields_Definitions.xlsx
├── Images/
│   ├── Screenshot - Page 1 ( Overview ).png
│   ├── Screenshot - Page 2 ( Money Impact ).png
│   └── Screenshot - Page 3 ( Solution ).png
├── Python Notebooks/
│   └── GA4_Cart_Abandonment_Analysis (1).ipynb
└── SQL/
    ├── Abandonment Rate by Hour.sql
    ├── Behaviour check after Add to cart.sql
    ├── Checkout Steps Analysis by Visitor Type.sql
    ├── Helper - Data Validation Queries.sql
    ├── If purchased within  1, 3 & 7 days.sql
    ├── Null Handling.sql
    ├── Session Counts by each shopping step.sql
    ├── Session Table Query.sql
    ├── Users count by each shopping step.sql
    ├── Weekly Analysis Query.sql
    └── Group Analysis Queries/
        ├── Abandonment Rate by Categories.sql
        ├── Abandonment Rate by Country.sql
        ├── Abandonment Rate by Devices.sql
        ├── Abandonment Rate by Traffic Source.sql
        ├── Abandonment Rate by Visitor Type.sql
        ├── Abandonment Rate of Devices by Visitor Type.sql
        └── Abandonment Rate of Traffic Sources by Visitor Type.sql
```

### What is in each folder

| Folder | File | What it is |
|---|---|---|
| [Dashboard Files](Dashboard%20Files) | [Cart Abandonment Analysis Dashboard.pbix](Dashboard%20Files/Cart%20Abandonment%20Analysis%20Dashboard.pbix) | Power BI dashboard (open in Power BI Desktop) |
| | [Cart Abandonment Analysis Dashboard.pdf](Dashboard%20Files/Cart%20Abandonment%20Analysis%20Dashboard.pdf) | Same dashboard as a PDF |
| [Excel](Excel) | [GA4_Fields_Definitions.xlsx](Excel/GA4_Fields_Definitions.xlsx) | All raw fields, y/n importance flag, unique event names and parameters |
| [Images](Images) | [Page 1 Overview](Images/Screenshot%20-%20Page%201%20%28%20Overview%20%29.png) · [Page 2 Money Impact](Images/Screenshot%20-%20Page%202%20%28%20Money%20Impact%20%29.png) · [Page 3 Solution](Images/Screenshot%20-%20Page%203%20%28%20Solution%20%29.png) | Dashboard screenshots |
| [Python Notebooks](Python%20Notebooks) | [GA4_Cart_Abandonment_Analysis (1).ipynb](Python%20Notebooks/GA4_Cart_Abandonment_Analysis%20%281%29.ipynb) | Outlier removal, cart-value tiers, logistic regression, Wald test |

### SQL files

| File | What it does |
|---|---|
| [Session Table Query.sql](SQL/Session%20Table%20Query.sql) | Main table: one row per visit with funnel flags, revenue and cart value |
| [Session Counts by each shopping step.sql](SQL/Session%20Counts%20by%20each%20shopping%20step.sql) | Visits at each shopping step (funnel) |
| [Users count by each shopping step.sql](SQL/Users%20count%20by%20each%20shopping%20step.sql) | Unique users at each shopping step |
| [Checkout Steps Analysis by Visitor Type.sql](SQL/Checkout%20Steps%20Analysis%20by%20Visitor%20Type.sql) | Drop-off at each checkout step, new vs returning |
| [Behaviour check after Add to cart.sql](SQL/Behaviour%20check%20after%20Add%20to%20cart.sql) | What shoppers do after abandoning the cart |
| [If purchased within  1, 3 & 7 days.sql](SQL/If%20purchased%20within%20%201%2C%203%20%26%207%20days.sql) | Do abandoners buy within 1, 3 and 7 days? |
| [Weekly Analysis Query.sql](SQL/Weekly%20Analysis%20Query.sql) | Weekly trend |
| [Abandonment Rate by Hour.sql](SQL/Abandonment%20Rate%20by%20Hour.sql) | Abandonment rate by hour of day |
| [Null Handling.sql](SQL/Null%20Handling.sql) | Handles blank values |
| [Helper - Data Validation Queries.sql](SQL/Helper%20-%20Data%20Validation%20Queries.sql) | Data checks: counts, quantities, missing revenue |

### SQL: [Group Analysis Queries](SQL/Group%20Analysis%20Queries)

| File | Abandonment rate by |
|---|---|
| [Abandonment Rate by Categories.sql](SQL/Group%20Analysis%20Queries/Abandonment%20Rate%20by%20Categories.sql) | Product category |
| [Abandonment Rate by Country.sql](SQL/Group%20Analysis%20Queries/Abandonment%20Rate%20by%20Country.sql) | Country |
| [Abandonment Rate by Devices.sql](SQL/Group%20Analysis%20Queries/Abandonment%20Rate%20by%20Devices.sql) | Device |
| [Abandonment Rate by Traffic Source.sql](SQL/Group%20Analysis%20Queries/Abandonment%20Rate%20by%20Traffic%20Source.sql) | Traffic source |
| [Abandonment Rate by Visitor Type.sql](SQL/Group%20Analysis%20Queries/Abandonment%20Rate%20by%20Visitor%20Type.sql) | New vs returning |
| [Abandonment Rate of Devices by Visitor Type.sql](SQL/Group%20Analysis%20Queries/Abandonment%20Rate%20of%20Devices%20by%20Visitor%20Type.sql) | Device, split by new vs returning |
| [Abandonment Rate of Traffic Sources by Visitor Type.sql](SQL/Group%20Analysis%20Queries/Abandonment%20Rate%20of%20Traffic%20Sources%20by%20Visitor%20Type.sql) | Traffic source, split by new vs returning |

---

## 8. How to Reproduce

1. Run the [SQL files](SQL) in BigQuery (replace the project and dataset name with yours).
2. Export the result tables to CSV.
3. Open the [notebook](Python%20Notebooks/GA4_Cart_Abandonment_Analysis%20%281%29.ipynb) and set the CSV paths.
4. Open the [.pbix file](Dashboard%20Files/Cart%20Abandonment%20Analysis%20Dashboard.pbix) and refresh the data from your CSVs.

---

## 9. Author

**Harshit Jangra** · [GitHub](https://github.com/harshit-jangra) · [LinkedIn](https://www.linkedin.com/in/your-profile) · [Email](mailto:your@email.com)

- 1.5 years in digital marketing (agency, Meta Ads and Google Ads).
- Shoppers who add to cart and leave are the ones that ad money was already spent on, so I picked this problem.
