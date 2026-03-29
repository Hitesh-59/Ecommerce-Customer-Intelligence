# Data dictionary

Column types use R conventions (`dbl`, `int`, `chr`, `lgl`, `date`, `dttm`).

## `data/processed/transactions_clean.csv`

| Column | Type | Description | Example |
|--------|------|-------------|---------|
| invoice_no | chr | Invoice identifier; cancellations removed | `536365` |
| stock_code | chr | Product code | `85123A` |
| description | chr | Product description | `WHITE HANGING HEART T-LIGHT HOLDER` |
| quantity | int | Units purchased | `6` |
| invoice_date | dttm | Transaction timestamp | `2010-12-01 08:26:00` |
| unit_price | dbl | Unit price | `2.55` |
| customer_id | dbl | Customer identifier | `17850` |
| country | chr | Invoice country | `United Kingdom` |
| total_price | dbl | Line total (quantity × unit price) | `15.30` |
| month | int | Calendar month | `12` |
| year | int | Calendar year | `2010` |

## `data/processed/customers_rfm.csv`

| Column | Type | Description | Example |
|--------|------|-------------|---------|
| customer_id | dbl | Customer identifier | `17850` |
| recency | dbl | Days from last purchase to snapshot date | `42` |
| frequency | int | Count of distinct invoices | `12` |
| monetary | dbl | Total spend | `1250.40` |

## `data/processed/customers_segmented.csv`

| Column | Type | Description | Example |
|--------|------|-------------|---------|
| customer_id | dbl | Customer identifier | `17850` |
| recency | dbl | RFM recency (days) | `42` |
| frequency | int | RFM frequency | `12` |
| monetary | dbl | RFM monetary value | `1250.40` |
| cluster_id | int | Hierarchical cluster id (1–5) | `2` |
| segment_label | chr | Business segment name | `Champions` |
| country | chr | Modal country for the customer | `United Kingdom` |

## `data/processed/churn_scores.csv`

| Column | Type | Description | Example |
|--------|------|-------------|---------|
| customer_id | dbl | Customer identifier | `17850` |
| last_purchase | dttm | Last purchase datetime | `2011-11-28 12:00:00` |
| time_to_event | dbl | Days from last purchase to analysis snapshot | `35` |
| churned | int | 1 if inactive longer than 90 days at snapshot | `0` |
| recency | dbl | Same as RFM recency | `35` |
| frequency | int | RFM frequency | `12` |
| monetary | dbl | RFM monetary | `1250.40` |
| segment_label | chr | Segment from Module A | `Champions` |
| avg_basket_size | dbl | Mean invoice total for the customer | `85.20` |
| churn_prob_30 | dbl | Estimated P(event) by 30 days (Cox-based) | `0.12` |
| churn_prob_60 | dbl | Estimated P(event) by 60 days | `0.28` |
| churn_prob_90 | dbl | Estimated P(event) by 90 days | `0.45` |
| risk_tier | chr | `High`, `Medium`, or `Low` from 90-day risk | `Medium` |

## `data/exports/tableau_segments.csv`

| Column | Type | Description | Example |
|--------|------|-------------|---------|
| CustomerID | dbl | Customer identifier | `17850` |
| recency | dbl | RFM recency | `42` |
| frequency | int | RFM frequency | `12` |
| monetary | dbl | RFM monetary | `1250.40` |
| segment_label | chr | Segment label | `Champions` |
| cluster_id | int | Cluster id | `2` |
| country | chr | Country | `United Kingdom` |
| avg_basket_size | dbl | Mean invoice total | `85.20` |
| churn_prob_90 | dbl | 90-day churn-related risk score | `0.45` |
| risk_tier | chr | Risk bucket | `Medium` |

## `data/exports/tableau_association_rules.csv`

| Column | Type | Description | Example |
|--------|------|-------------|---------|
| rule_id | int | Rule row id | `1` |
| lhs | chr | Antecedent item set (comma-separated) | `A, B` |
| rhs | chr | Consequent item set | `C` |
| support | dbl | Rule support | `0.015` |
| confidence | dbl | Rule confidence | `0.52` |
| lift | dbl | Rule lift | `1.8` |
| count | dbl | Transaction count supporting the rule | `220` |
| recommendation_text | chr | Human-readable recommendation | `If customer buys {A, B}, recommend {C}` |

## `data/exports/tableau_survival.csv`

| Column | Type | Description | Example |
|--------|------|-------------|---------|
| time | dbl | Time axis (days since last purchase in source KM) | `30` |
| survival_prob | dbl | Kaplan–Meier survival estimate | `0.92` |
| lower_ci | dbl | Lower 95% CI | `0.88` |
| upper_ci | dbl | Upper 95% CI | `0.95` |
| segment_label | chr | Segment stratum | `Champions` |

## `data/exports/tableau_churn_heatmap.csv`

| Column | Type | Description | Example |
|--------|------|-------------|---------|
| CustomerID | dbl | Customer identifier | `17850` |
| country | chr | Country | `United Kingdom` |
| segment_label | chr | Segment | `At-Risk` |
| risk_tier | chr | High / Medium / Low | `High` |
| churn_prob_30 | dbl | 30-day risk | `0.2` |
| churn_prob_60 | dbl | 60-day risk | `0.4` |
| churn_prob_90 | dbl | 90-day risk | `0.75` |
| last_purchase_date | date | Date of last purchase | `2011-08-01` |
| total_spend | dbl | Total historical spend (monetary) | `900` |
| frequency | int | Invoice count | `5` |
