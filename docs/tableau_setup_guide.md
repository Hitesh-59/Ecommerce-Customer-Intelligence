# Tableau setup guide

This guide assumes Tableau Desktop or Tableau Public and the four CSV files in `data/exports/`.

## 1. Connect to the CSV files

1. Open Tableau → **Connect to Data** → **Text file**.
2. Connect to `tableau_segments.csv`, `tableau_association_rules.csv`, `tableau_survival.csv`, and `tableau_churn_heatmap.csv`.
3. For each connection, use **Union** only if you split files; otherwise use **single table** per connection.
4. Prefer **Extract** for performance on larger customer tables.

## 2. Customer segment map (scatter plot)

1. Use `tableau_segments.csv` as the data source.
2. Place **recency** on Columns and **monetary** on Rows (or **frequency** on one axis).
3. Drag **segment_label** to **Colour**.
4. Drag **CustomerID** to **Detail** (or **customer_id** depending on export) for point-level view.
5. Optional: size by **frequency** or **churn_prob_90**.

## 3. Product association network

1. Use `tableau_association_rules.csv`.
2. **Nodes:** create a union of unique items from **lhs** and **rhs** (split comma-separated strings in Tableau Prep or split fields in calculated fields).
3. **Edges:** each row links antecedent item(s) to consequent item(s); use **lhs** and **rhs** as start/end for a **network** or **sankey** extension, or build a **edge list** and use a third-party network visual.
4. Colour edges by **lift** or **confidence**; filter to **lift** > 1.5.

## 4. Survival curves by segment

1. Use `tableau_survival.csv`.
2. Place **time** on Columns.
3. Place **survival_prob** on Rows.
4. Drag **segment_label** to **Colour**.
5. For confidence bands, add **lower_ci** and **upper_ci** using **Area** or dual-axis **line + band** (create calculated fields for band min/max).

## 5. Churn risk heatmap

1. Use `tableau_churn_heatmap.csv`.
2. Build a matrix: **CustomerID** on rows, **segment_label** or **country** on columns (or swap depending on story).
3. Drag **churn_prob_90** to **Colour** on **Square** marks.
4. Add **risk_tier** to **Shape** or **Label** for quick scanning.

## 6. Single dashboard

1. Create a new **Dashboard** sheet.
2. Drag each worksheet onto the canvas; resize consistently.
3. Add a **Dashboard title** and text box for methodology notes.

## 7. Global filters

1. Add **Country** (from segment or heatmap data sources) as a **filter**; apply to **all worksheets using related data** (or use **parameters** with blended data).
2. Add **segment_label**, **risk_tier**, and a **date range** (derive from **last_purchase_date** in the heatmap export) as dashboard filters.
3. Use **Actions** → **Filter** so selecting a segment on one chart filters others where data sources are joined or blended on **CustomerID**.

For blended sources, define **relationships** on **CustomerID** and **segment_label** where available.
