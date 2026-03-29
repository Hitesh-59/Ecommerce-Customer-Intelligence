# Purpose: Tableau-ready CSV exports (segments, rules, survival, heatmap).
# Inputs: processed CSVs, models, survival fits
# Outputs: data/exports/*.csv

source(here::here("R", "00_setup.R"))

segmented <- readr::read_csv(
  here::here("data", "processed", "customers_segmented.csv"),
  show_col_types = FALSE
)

churn <- readr::read_csv(
  here::here("data", "processed", "churn_scores.csv"),
  show_col_types = FALSE
)

rules_path <- here::here("data", "exports", "tableau_association_rules.csv")
if (file.exists(rules_path)) {
  rules_tab <- readr::read_csv(rules_path, show_col_types = FALSE)
} else {
  rules_tab <- NULL
}

# 1. tableau_segments.csv
tab_seg <- segmented |>
  dplyr::left_join(
    churn |>
      dplyr::select(
        .data$customer_id,
        .data$churn_prob_90,
        .data$risk_tier
      ),
    by = "customer_id"
  )

avg_basket <- readr::read_csv(
  here::here("data", "processed", "transactions_clean.csv"),
  show_col_types = FALSE
) |>
  dplyr::group_by(.data$customer_id, .data$invoice_no) |>
  dplyr::summarise(inv_total = sum(.data$total_price), .groups = "drop") |>
  dplyr::group_by(.data$customer_id) |>
  dplyr::summarise(
    avg_basket_size = mean(.data$inv_total, na.rm = TRUE),
    .groups = "drop"
  )

tab_seg <- tab_seg |>
  dplyr::left_join(avg_basket, by = "customer_id")

out1 <- tab_seg |>
  dplyr::transmute(
    CustomerID = .data$customer_id,
    recency = .data$recency,
    frequency = .data$frequency,
    monetary = .data$monetary,
    segment_label = .data$segment_label,
    cluster_id = .data$cluster_id,
    country = .data$country,
    avg_basket_size = .data$avg_basket_size,
    churn_prob_90 = .data$churn_prob_90,
    risk_tier = .data$risk_tier
  )

tryCatch(
  readr::write_csv(out1, here::here("data", "exports", "tableau_segments.csv")),
  error = function(e) stop("Export segments failed: ", conditionMessage(e))
)

# 2. tableau_association_rules.csv (ensure full spec columns)
if (!is.null(rules_tab)) {
  tryCatch(
    readr::write_csv(
      rules_tab,
      here::here("data", "exports", "tableau_association_rules.csv")
    ),
    error = function(e) stop("Export rules failed: ", conditionMessage(e))
  )
}

# 3. tableau_survival.csv — KM long format
transactions <- readr::read_csv(
  here::here("data", "processed", "transactions_clean.csv"),
  show_col_types = FALSE
) |>
  dplyr::mutate(invoice_date = lubridate::as_datetime(.data$invoice_date))

snapshot_date <- max(transactions$invoice_date, na.rm = TRUE)

last_purchase <- transactions |>
  dplyr::group_by(.data$customer_id) |>
  dplyr::summarise(
    last_purchase = max(.data$invoice_date, na.rm = TRUE),
    .groups = "drop"
  )

surv_df <- last_purchase |>
  dplyr::mutate(
    time_to_event = as.numeric(
      difftime(snapshot_date, .data$last_purchase, units = "days")
    ),
    churned = as.integer(.data$time_to_event > CHURN_DAYS)
  ) |>
  dplyr::left_join(
    segmented |>
      dplyr::select(.data$customer_id, .data$segment_label),
    by = "customer_id"
  ) |>
  dplyr::filter(!is.na(.data$segment_label))

fit_km_seg <- survival::survfit(
  survival::Surv(time_to_event, churned) ~ segment_label,
  data = surv_df
)

ss <- survminer::surv_summary(fit_km_seg, data = surv_df)
st <- as.character(ss$strata)
tab_surv <- data.frame(
  time = ss$time,
  survival_prob = ss$surv,
  lower_ci = ss$lower,
  upper_ci = ss$upper,
  segment_label = sub("^segment_label=", "", st),
  stringsAsFactors = FALSE
)

tryCatch(
  readr::write_csv(
    tab_surv,
    here::here("data", "exports", "tableau_survival.csv")
  ),
  error = function(e) stop("Export survival failed: ", conditionMessage(e))
)

# 4. tableau_churn_heatmap.csv
tab_heat <- churn |>
  dplyr::left_join(
    segmented |>
      dplyr::select(.data$customer_id, .data$country),
    by = "customer_id"
  ) |>
  dplyr::transmute(
    CustomerID = .data$customer_id,
    country = .data$country,
    segment_label = .data$segment_label,
    risk_tier = .data$risk_tier,
    churn_prob_30 = .data$churn_prob_30,
    churn_prob_60 = .data$churn_prob_60,
    churn_prob_90 = .data$churn_prob_90,
    last_purchase_date = as.Date(.data$last_purchase),
    total_spend = .data$monetary,
    frequency = .data$frequency
  )

tryCatch(
  readr::write_csv(
    tab_heat,
    here::here("data", "exports", "tableau_churn_heatmap.csv")
  ),
  error = function(e) stop("Export heatmap failed: ", conditionMessage(e))
)

# Summary
summarise_export <- function(path) {
  if (!file.exists(path)) {
    return(list(path = path, rows = NA, bytes = NA))
  }
  fi <- file.info(path)
  nr <- nrow(readr::read_csv(path, show_col_types = FALSE))
  list(path = path, rows = nr, bytes = fi$size)
}

paths <- c(
  here::here("data", "exports", "tableau_segments.csv"),
  here::here("data", "exports", "tableau_association_rules.csv"),
  here::here("data", "exports", "tableau_survival.csv"),
  here::here("data", "exports", "tableau_churn_heatmap.csv")
)

message("Export summary (", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "):")
for (p in paths) {
  s <- summarise_export(p)
  message(
    basename(s$path), ": rows=", s$rows,
    ", size=", s$bytes, " bytes"
  )
}

message("07_module_e_exports.R complete.")
