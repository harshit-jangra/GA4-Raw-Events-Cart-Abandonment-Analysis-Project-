# Cart Abandonment Analysis | Google Merchandise Store

> **Manager:** Why do shoppers abandon carts and leave without buying, and what does it cost us? What should we investigate, and what are the recommendations to improve this?

- **Tools:** BigQuery SQL · Python (pandas, statsmodels) · Power BI (DAX) · Excel
- **Data:** Google Merchandise Store GA4 (Google Analytics 4) sample data, 1 Nov 2020 – 31 Jan 2021 ([source](https://developers.google.com/analytics/bigquery/web-ecommerce-demo-dataset))
- **Size:** 4.2 million raw events · 360,129 visits (sessions) · 270K users · 3 months of data

---

## Index

| # | Section | What's inside |
|---|---|---|
| 1 | [Business Problem](#1-business-problem) | The problem and what was asked |
| 2 | [Dashboard](#7-dashboard) | 3 dashboard pages and downloads |
| 3 | [Approach](#2-approach) | Questions I investigated, steps, tools, statistical test |
| 4 | [Key Definitions](#3-key-definitions) | Terms defined the way I used them (some differ from the usual meaning) |
| 5 | [Limitations of Data](#4-limitations-of-data) | Data issues, why cart value was not used, analysis limits |
| 6 | [Findings](#5-findings) | Key numbers and what I found |
| 7 | [Recommendations](#6-recommendations) | What to do next, and who needs to act |
| 8 | [Repository Structure](#8-repository-structure) | Which file is where |
| 9 | [About me ](#10-author) | Who am i & what i do  |

---

## 1. Business Problem

### Problem statement

- Shoppers who add an item to the cart are the closest to buying, yet **most leave without buying**.
- Marketing money was already spent to bring them to the store. When they leave, that spend and the sale are both lost.

### What was asked

- Understand **why shoppers leave** after adding to the cart
- Decide **what to investigate** (where they leave, who leaves, how much money is at stake)
- Recommend **what to do** about it

---

## 2. Dashboard

**Download:** [Power BI file (.pbix)](Dashboard%20Files/Cart%20Abandonment%20Analysis%20Dashboard.pbix) · [PDF version](Dashboard%20Files/Cart%20Abandonment%20Analysis%20Dashboard.pdf)

**Page 1: Overview** (KPIs, shopping steps, weekly trend, abandonment by group)

![Page 1 Overview](Images/Screenshot%20-%20Page%201%20%28%20Overview%20%29.png)

**Page 2: Money Impact** (lost revenue, recovery slider, buy-back in 7 days, cart-value tiers)

![Page 2 Money Impact](Images/Screenshot%20-%20Page%202%20%28%20Money%20Impact%20%29.png)

**Page 3: Solution** (statistical test, user activity, checkout drop-off, categories, limitations, recommendations)

![Page 3 Solution](Images/Screenshot%20-%20Page%203%20%28%20Solution%20%29.png)

---

## 3. Approach

### 3.1 Questions I investigated

- The brief was short, so I broke it into these questions myself.

| # | Question | Answered in |
|---|---|---|
| 1 | How many shoppers with items in the cart leave without buying? | [Findings](#5-findings) |
| 2 | Who leaves most: new or returning, which device, country, traffic source? | [Findings](#5-findings) |
| 3 | At which checkout step do we lose them? | [Findings](#5-findings) |
| 4 | What do they do after leaving? Do they come back? | [Findings](#5-findings) |
| 5 | How much revenue is at stake? | [Findings](#5-findings) |
| 6 | Is the new vs returning gap real, or just chance? | [Statistical test](#24-statistical-test) |
| 7 | What should the business do next? | [Recommendations](#6-recommendations) |

### 3.2 Workflow

| Step | Tool | What I did | File |
|---|---|---|---|
| 1 | Excel | Listed all 108 raw columns (including nested array columns), marked important ones y/n, listed unique event names and event parameters | [GA4_Fields_Definitions.xlsx](Excel/GA4_Fields_Definitions.xlsx) |
| 2 | BigQuery SQL | Flattened the nested array columns (event parameters, items) and turned 4.2M event rows into one row per visit (session) | [Session Table Query.sql](SQL/Session%20Table%20Query.sql) |
| 3 | BigQuery SQL | Counted visits and users at each shopping step | [Session Counts](SQL/Session%20Counts%20by%20each%20shopping%20step.sql) · [Users Count](SQL/Users%20count%20by%20each%20shopping%20step.sql) |
| 4 | BigQuery SQL | Abandonment rate by category, country, device, traffic source and visitor type | [Group Analysis Queries](SQL/Group%20Analysis%20Queries) (7 files) |
| 5 | BigQuery SQL | Checkout drop-off, behaviour after the last add-to-cart event, buy-back within 1/3/7 days, weekly trend, hourly trend | [Checkout Steps](SQL/Checkout%20Steps%20Analysis%20by%20Visitor%20Type.sql) · [Behaviour](SQL/Behaviour%20check%20after%20Add%20to%20cart.sql) · [Buy-back](SQL/If%20purchased%20within%20%201%2C%203%20%26%207%20days.sql) · [Weekly](SQL/Weekly%20Analysis%20Query.sql) · [Hourly](SQL/Abandonment%20Rate%20by%20Hour.sql) |
| 6 | BigQuery SQL | Handled null (blank) values in price and quantity, and validated the data | [Null Handling](SQL/Null%20Handling.sql) · [Data Validation](SQL/Helper%20-%20Data%20Validation%20Queries.sql) |
| 7 | Python (pandas) | Removed extreme cart values with the IQR rule (cutoff $2,697.50) and built 4 cart-value tiers | [Notebook](Python%20Notebooks/GA4_Cart_Abandonment_Analysis%20%281%29.ipynb) |
| 8 | Python (statsmodels) | Logistic regression with user-level errors, Wald test | [Notebook](Python%20Notebooks/GA4_Cart_Abandonment_Analysis%20%281%29.ipynb) |
| 9 | Power BI (DAX) | Built a 3-page dashboard with slicers, page navigation and a recovery slider | [.pbix file](Dashboard%20Files/Cart%20Abandonment%20Analysis%20Dashboard.pbix) |
| 10 | Power BI | Added findings, limitations and recommendations to the Solution page | [PDF version](Dashboard%20Files/Cart%20Abandonment%20Analysis%20Dashboard.pdf) |

### 3.3 Lost revenue and recovery scenario

- **Potential lost revenue** = abandoned visits × average order value = 12,325 × $81.45 ≈ **$1.00M**
- **Why not use cart value?** It is not realistic. See [Why cart value was not used](#42-why-cart-value-was-not-used)
- **Recovery slider (dashboard):** default 8% recovered = **+$80.31K** (total revenue $442.42K)
- **Rule of thumb:** every 10% recovered ≈ **+$100K** (about +28% revenue)

### 3.4 Statistical test

| | |
|---|---|
| **Question** | Do new visitors abandon more, or is it chance? |
| **Method** | Logistic regression (abandoned yes/no ~ new visitor yes/no), errors grouped by user, Wald test |
| **Data** | About 15.2K add-to-cart visits (new and returning) |
| **Result** | Odds ratio **2.62×**, 95% CI **2.41 – 2.85**, **p < 0.001** |
| **Reading** | New visitors' odds of abandoning are about 2.6× returning visitors' (odds, not probability) |
| **Limit** | Only visitor type is in the model. The gap holds inside every device and traffic source (new 85.7 – 89.2%, returning 67.7 – 75.8%), so those don't explain it. Shows association, not cause |

### 3.5 Main data table

One row per visit · 360,129 rows

| Column group | Columns |
|---|---|
| ID and time | session_key, user_pseudo_id, session_date, first_interac_time |
| Who | user_type (New / Returning), country, medium (traffic source), category (device type) |
| Funnel flags (1/0) | has_view_item, has_add_to_cart, has_begin_checkout, has_add_shipping_info, has_add_payment_info, has_purchase |
| Money | purchase_revenue (blank if no purchase), total_a2c_value (value of items added to cart) |

---

## 4. Key Definitions

Some of these differ from the usual market meaning or have data issues, so read them before the findings.

| Term | How it is defined here | Watch out |
|---|---|---|
| **Visit (session)** | One unique pair of user ID + session ID (`session_key`) | The session ID alone repeats across users, so both are needed |
| **New / Returning visitor** | New = the user's first visit. Returning = any later visit | Users are tracked by an anonymous browser ID, so the same person on another device or browser counts as new |
| **Add-to-cart visit** | A visit with at least one add-to-cart event (15,173 visits). This is the base for the abandonment rate | Visits that only viewed products are not counted |
| **Abandoned cart visit** | An add-to-cart visit with **no purchase in the same visit** (12,325 visits) | Someone who buys in a later visit still counts as abandoned here. Buy-back is measured separately |
| **Abandonment rate** | Abandoned visits ÷ add-to-cart visits = 12,325 ÷ 15,173 = **81.23%** | The 2,000 purchase visits with no add-to-cart event are not in this calculation |
| **Total purchases (2,848)** | Purchase visits that **also** had an add-to-cart event | There are 4,848 purchase visits in total. The other 2,000 have no add-to-cart event, so they are left out of this number |
| **Purchase revenue ($362.11K)** | Revenue from every purchase visit that has a revenue value (4,446 visits) | It **includes** the 2,000 purchases without add-to-cart. 402 purchase visits have blank revenue, so total revenue is understated |
| **Average order value (AOV)** | Purchase revenue ÷ purchase visits with a revenue value = $362.11K ÷ 4,446 = **$81.45** | Per purchase visit. The 402 purchases with blank revenue are not in it |
| **Cart value** | Total value of all items added to the cart in a visit (price × quantity of every add-to-cart event) | **Not realistic**, even after removing outliers. Used only to build cart-value tiers, never for lost revenue. See [why](#42-why-cart-value-was-not-used) |
| **Cart-value tiers** | Low, Medium-Low, Medium-High, High: four groups cut from the quartiles of cart value (after removing outliers) | Relative groups, not exact spend |
| **Potential lost revenue** | Abandoned visits × AOV = 12,325 × $81.45 = **$1.00M** | A potential, not a guaranteed loss. Not based on cart value |
| **Checkout steps** | Start checkout → Add shipping info → Add payment info → Purchase | On the website, checkout starts with adding shipping info, so "Start checkout" and "Add shipping info" have the same count (6.0K) and 0% drop-off between them |
| **After add-to-cart (behaviour)** | What the shopper did after the visit's **last** add-to-cart event | A shopper can add items several times, so I used the last add-to-cart event as the starting point |
| **Buy-back (1, 3, 7 days)** | Share of abandoned visits where the user bought within 1, 3 or 7 days | Only 1.9% buy within 7 days |
| **Category abandonment** | A visit counts in every category it added items from | Categories overlap: the top 10 categories alone add up to 18.9K visits, more than the 15.2K total |
| **Odds ratio** | New visitors' odds of abandoning ÷ returning visitors' odds. 1× = no difference | Odds, not probability: 2.62× the odds does not mean 2.62× as likely |

---

## 5. Limitations of Data

### 5.1 Data issues

| # | Issue | What I found | What I did / impact |
|---|---|---|---|
| 1 | Shipping and tax not recorded at the right step | The **website** shows shipping cost and tier right after the shopper adds shipping info. In the **database**, shipping tier and tax appear only at the purchase event, and the shipping cost column is empty (null) | This is a **data tracking issue, not a website issue**. Can't measure whether shipping cost or tax makes shoppers leave |
| 2 | Cart value is not realistic | Removed items are never recorded and buyers add items many times | Not used for lost revenue. Details in [4.2](#42-why-cart-value-was-not-used) |
| 3 | Extreme quantities | 12 item rows have quantity over 1,000 (max 2.3 billion) | IQR rule removed 1,516 carts (about 10% of add-to-cart visits) above the $2,697.50 cutoff from the cart-value analysis only. Abandonment rate, revenue and the statistical test use all visits |
| 4 | Missing revenue | 402 purchase visits have no revenue value in any field | Kept in purchase counts. Total revenue is understated. AOV uses only the 4,446 purchases that have a value |
| 5 | Purchases without add-to-cart | 2,000 of 4,848 purchase visits have no add-to-cart event | Left out of the abandonment rate and Total Purchases (2,848). Their revenue is still in Purchase Revenue |
| 6 | Add-to-cart events missing early on | Events are missing for about the first 2 weeks of Nov 2020 | Flagged on the weekly trend chart |
| 7 | Item matching failed | Only 2,510 of 14,072 purchased items (18%) had a matching add-to-cart in the same visit | Category analysis is done per visit, not per item, so categories overlap |
| 8 | Coupons barely recorded | Coupons appear in only about 3K of the 4.2M events (0.07%) | Not analysed. Can't tell whether discounts help |

### 5.2 Why cart value was not used

| Step | Number |
|---|---|
| Cart value before removing outliers | Mean $18.67M, median $520 (max $282 billion) |
| After removing outliers (IQR rule, cutoff $2,697.50) | Mean **$674.70**, median $462 |
| Average order value (what shoppers actually pay) | **$81.45** (carts are about 8× bigger) |
| Abandoned carts added up | **$7.19M** (about 20× actual revenue) |
| Cart value of buyers vs what they paid | Median **19×**; the best of 4 fixes I tried was still **10×** |

**Why the number is not realistic:**

- Every add-to-cart is recorded, but **removing an item from the cart creates no event**. Removed items still count.
- Shoppers add items again and again (buyers have a median of 48 add-to-cart events), so values pile up.
- Removing outliers fixes extreme rows, but it cannot fix these two problems.

**What I did instead:** potential lost revenue = abandoned visits × AOV = **$1.00M**.

### 5.3 Analysis limits

| # | Limit | Meaning |
|---|---|---|
| 1 | Observational data | Shows association, not cause |
| 2 | Test uses visitor type only | Not adjusted for other factors |
| 3 | 3 months of data | Includes the holiday peak |
| 4 | Returning visitors tracked by anonymous ID | Cross-device returns are missed |
| 5 | Cart-value tiers use gross cart value | Show relative groups, not exact spend |

---

## 6. Findings

### 6.1 Key numbers

| Metric | Value |
|---|---|
| Visits / users | 360.13K / 270.15K |
| Add-to-cart visits | 15,173 |
| Total purchases (with add-to-cart) | 2,848 (of 4,848 purchase visits) |
| Abandoned cart visits | 12,325 |
| **Abandonment rate** | **81.23%** |
| New visitors abandon | **87.41%** |
| Returning visitors abandon | **72.59%** |
| Gap | **+14.8 points** |
| Odds ratio (new vs returning) | **2.62×** (95% CI 2.41 – 2.85, p < 0.001) |
| Purchase revenue | $362.11K (402 purchases have no value) |
| Average order value | $81.45 |
| **Potential lost revenue** | **$1.00M** (about 2.8× actual revenue) |

### 6.2 What I found

| # | Finding | Evidence | Check it in |
|---|---|---|---|
| 1 | **New visitors abandon more** | 87.41% vs 72.59%, odds 2.62×. Same pattern in every country (e.g. Italy 92.04% vs 76.53%), device and traffic source | [Notebook](Python%20Notebooks/GA4_Cart_Abandonment_Analysis%20%281%29.ipynb) · [By visitor type](SQL/Group%20Analysis%20Queries/Abandonment%20Rate%20by%20Visitor%20Type.sql) |
| 2 | **Device is not the cause** | Desktop 81.71%, tablet 80.69%, mobile 80.57% | [By device](SQL/Group%20Analysis%20Queries/Abandonment%20Rate%20by%20Devices.sql) · [Device × visitor type](SQL/Group%20Analysis%20Queries/Abandonment%20Rate%20of%20Devices%20by%20Visitor%20Type.sql) |
| 3 | **Biggest drop: cart → start checkout** | 60% leave (15.2K → 6.0K visits). The data can't explain why. 88% stay on the site, so some may be comparing products (hypothesis) | [Session counts](SQL/Session%20Counts%20by%20each%20shopping%20step.sql) |
| 4 | **Second drop: shipping → payment** | 35% leave (6.0K → 3.9K). New 52% vs returning 17%. Shoppers see shipping cost and tier on the website at this step, but the database doesn't record them, and only card payments appear in the data. Either may put off first-time buyers (hypothesis) | [Checkout steps](SQL/Checkout%20Steps%20Analysis%20by%20Visitor%20Type.sql) |
| 5 | **Shoppers don't leave the site** | After their last add-to-cart event, 88% keep browsing (48% engage, 40% browse products). Only 9% leave | [Behaviour after add-to-cart](SQL/Behaviour%20check%20after%20Add%20to%20cart.sql) |
| 6 | **Very few come back and buy** | Only 1.9% of abandoned visits buy within 7 days | [Buy-back in 1, 3, 7 days](SQL/If%20purchased%20within%20%201%2C%203%20%26%207%20days.sql) |
| 7 | **Higher-value carts abandon less** | New 94% → 81%, returning 83% → 68% from the lowest to the highest cart-value tier (relative groups) | [Notebook](Python%20Notebooks/GA4_Cart_Abandonment_Analysis%20%281%29.ipynb) |
| 8 | **Category abandonment varies** | Top 10 categories (by add-to-cart visits) range from 58% (Drinkware) to 87% (Hats). Home/Apparel 81%, Home/New 78% | [By category](SQL/Group%20Analysis%20Queries/Abandonment%20Rate%20by%20Categories.sql) |
| 9 | **Lost revenue follows traffic** | Desktop $0.59M, mobile $0.39M, tablet $0.02M | [Dashboard page 2](#7-dashboard) |
| 10 | **Holiday peak** | Weekly purchases (with add-to-cart) peak at 580 in December and fall to a low of 96 afterwards | [Weekly trend](SQL/Weekly%20Analysis%20Query.sql) |

**Funnel (visits):** Product view 77.0K → Add to cart 15.2K → Start checkout 6.0K → Add shipping info 6.0K → Add payment info 3.9K → Purchased 2.8K

---

## 7. Recommendations

| # | Recommendation | Why | Type |
|---|---|---|---|
| 1 | Record shipping cost, tier and tax at the shipping and payment steps | The website shows shipping cost and tier after shipping info is added, but the database records them only at purchase (cost is empty), so their effect can't be measured | **Tracking fix** |
| 2 | Test more payment methods for new visitors | 52% of new visitors drop at payment vs 17% of returning. Only card payments appear in the data | **Website change**, validate with an **A/B test** |
| 3 | Test a discount on top-volume categories against a control group | Higher-value carts abandon less, so price may not be the main reason | **A/B test** |
| 4 | Email shoppers who abandoned a cart with a discount to win them back (where the email is known) | Only 1.9% buy within 7 days on their own | **Marketing action** |
| 5 | Remind shoppers of the products they added, for example show them on the site or in a pop-up after some time | 88% keep browsing after abandoning instead of leaving | **Website change** (UI/UX) |

- **Type tells who needs to act:** Tracking fix = data/analytics team · Website change = product/dev team · Marketing action = marketing team
- **Before rollout:** recommendations 2 and 3 must be validated by A/B tests
- **Potential impact:** every 10% of abandoned value recovered ≈ **+$100K** (about +28% revenue)


---

## 8. Repository Structure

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
| [Behaviour check after Add to cart.sql](SQL/Behaviour%20check%20after%20Add%20to%20cart.sql) | What shoppers do after their last add-to-cart event |
| [If purchased within  1, 3 & 7 days.sql](SQL/If%20purchased%20within%20%201%2C%203%20%26%207%20days.sql) | Do abandoners buy within 1, 3 and 7 days? |
| [Weekly Analysis Query.sql](SQL/Weekly%20Analysis%20Query.sql) | Weekly trend |
| [Abandonment Rate by Hour.sql](SQL/Abandonment%20Rate%20by%20Hour.sql) | Hourly trend (by hour of day) |
| [Null Handling.sql](SQL/Null%20Handling.sql) | Handles null (blank) values in price and quantity |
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

## 9. About me

**Harshit Jangra** · [GitHub](https://github.com/harshit-jangra) · [LinkedIn](https://www.linkedin.com/in/your-profile) · [Email](mailto:your@email.com)

- 1.5 years in digital marketing (agency, Meta Ads and Google Ads).
- Shoppers who add to cart and leave are the ones that ad money was already spent on, so I picked this problem.

- 1.5 years in digital marketing (agency, Meta Ads, social media, Google Ads, Instamart Ads).
- I want to switch from management/ marketing side to Analyst ( tech ) side, because in my 1.5 yrs of Corporate experience the only i enjoyed was doing competitor research analyzing what are they doing, creating and discussing strategies with the leaders ( clients, VPs and founders ) 
