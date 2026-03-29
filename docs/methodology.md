# Methodology

This document summarises the analytical methods used in the suite. Formulas use standard statistical notation.

## RFM analysis

**Recency (R)** is the elapsed time since the customer’s last purchase relative to a chosen snapshot date. **Frequency (F)** is the number of distinct purchase occasions (e.g. invoices). **Monetary (M)** is the total revenue from the customer in the observation window. RFM turns raw transactions into comparable customer-level features for segmentation and downstream modelling.

## Hierarchical clustering with Ward linkage

Let observations be \(\mathbf{x}_1,\ldots,\mathbf{x}_n\) with Euclidean distance
\(d_{ij} = \|\mathbf{x}_i - \mathbf{x}_j\|\). Agglomerative clustering merges clusters to minimise **Ward’s criterion** (equivalent to minimising within-cluster variance at each merge). The **Ward.D2** method in R corresponds to this criterion on squared Euclidean distances. The dendrogram guides choice of \(k\); clusters are obtained by **cutting** the tree at height corresponding to \(k\) groups. **Within-cluster sum of squares** and **average silhouette width** support choosing \(k\).

## Apriori algorithm and association rule metrics

Let itemsets \(X\) (antecedent) and \(Y\) (consequent) form a rule \(X \Rightarrow Y\). With transaction database \(D\):

- **Support:**
  \[
  \mathrm{supp}(X \Rightarrow Y) = P(X \cup Y) = \frac{\text{\# transactions containing } X \cup Y}{|D|}
  \]

- **Confidence:**
  \[
  \mathrm{conf}(X \Rightarrow Y) = P(Y \mid X) = \frac{\mathrm{supp}(X \cup Y)}{\mathrm{supp}(X)}
  \]

- **Lift:**
  \[
  \mathrm{lift}(X \Rightarrow Y) = \frac{\mathrm{conf}(X \Rightarrow Y)}{P(Y)} = \frac{P(Y \mid X)}{P(Y)}
  \]

The **Apriori** algorithm prunes infrequent itemsets using the anti-monotonicity of support, then builds rules meeting minimum support and confidence.

## Kaplan–Meier estimator and log-rank test

Let \(t_1 < t_2 < \cdots\) be distinct event times. The **Kaplan–Meier** estimator of the survival function is

\[
\hat{S}(t) = \prod_{t_i \le t} \left(1 - \frac{d_i}{n_i}\right),
\]

where \(n_i\) is the number at risk just before \(t_i\) and \(d_i\) is the number of events at \(t_i\).

The **log-rank test** compares survival curves between groups (e.g. segments) by summing observed minus expected events across times; under the null of identical survival, the test statistic is approximately \(\chi^2\) with \(G-1\) degrees of freedom for \(G\) groups.

## Cox proportional hazards model

The hazard for customer \(i\) at time \(t\) is

\[
h_i(t \mid \mathbf{z}_i) = h_0(t) \exp(\boldsymbol{\beta}' \mathbf{z}_i),
\]

where \(h_0(t)\) is an unspecified baseline hazard and \(\mathbf{z}_i\) are covariates. In this project, **recency is not used as a Cox covariate** because it equals the survival time (days from last purchase to the snapshot); including it would make the fit degenerate. The implementation uses **frequency**, **monetary**, and **avg_basket_size**. **Hazard ratios** are \(\exp(\beta_j)\). The **proportional hazards** assumption can be checked with **scaled Schoenfeld residuals** (`cox.zph`).

## Logistic regression and threshold optimisation

For binary outcome \(Y \in \{0,1\}\) and features \(\mathbf{x}\),

\[
P(Y=1 \mid \mathbf{x}) = \frac{1}{1 + \exp(-(\beta_0 + \boldsymbol{\beta}'\mathbf{x}))}.
\]

The binary target **churned_60** is 1 when the customer has been inactive more than 60 days at the snapshot, which is **deterministic in recency**. Therefore **recency is excluded** from the logistic predictors to avoid perfect separation; the model uses **frequency**, **monetary**, **avg_basket_size**, **days_as_customer**, and **unique_products_bought**. **Odds ratios** are \(\exp(\beta_j)\). On a hold-out set, **ROC** and **AUC** summarise discrimination. A **cost–benefit matrix** assigns dollar values to true/false positives and negatives; **expected profit** at threshold \(\tau\) is computed over the confusion matrix at \(\hat{p} \ge \tau\), and the **optimal threshold** maximises that expectation.
