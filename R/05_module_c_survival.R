# Purpose: Survival analysis, KM curves, Cox model, churn scores.
# Inputs: transactions_clean, customers_segmented
# Outputs: cox_model.rds, churn_scores.csv, figures

source(here::here("R", "00_setup.R"))

transactions <- readr::read_csv(
  here::here("data", "processed", "transactions_clean.csv"),
  show_col_types = FALSE
) |>
  dplyr::mutate(
    invoice_date = lubridate::as_datetime(.data$invoice_date)
  )

segmented <- readr::read_csv(
  here::here("data", "processed", "customers_segmented.csv"),
  show_col_types = FALSE
)

snapshot_date <- max(transactions$invoice_date, na.rm = TRUE)

last_purchase <- transactions |>
  dplyr::group_by(.data$customer_id) |>
  dplyr::summarise(
    last_purchase = max(.data$invoice_date, na.rm = TRUE),
    .groups = "drop"
  )

avg_basket <- transactions |>
  dplyr::group_by(.data$customer_id, .data$invoice_no) |>
  dplyr::summarise(inv_total = sum(.data$total_price), .groups = "drop") |>
  dplyr::group_by(.data$customer_id) |>
  dplyr::summarise(
    avg_basket_size = mean(.data$inv_total, na.rm = TRUE),
    .groups = "drop"
  )

survival_data <- last_purchase |>
  dplyr::mutate(
    time_to_event = as.numeric(
      difftime(snapshot_date, .data$last_purchase, units = "days")
    ),
    churned = as.integer(.data$time_to_event > CHURN_DAYS)
  ) |>
  dplyr::left_join(
    segmented |>
      dplyr::select(
        .data$customer_id,
        .data$recency,
        .data$frequency,
        .data$monetary,
        .data$segment_label
      ),
    by = "customer_id"
  ) |>
  dplyr::left_join(avg_basket, by = "customer_id")

survival_data <- survival_data |>
  dplyr::filter(
    !is.na(.data$recency),
    !is.na(.data$frequency),
    !is.na(.data$monetary),
    !is.na(.data$avg_basket_size)
  )

fit_km_seg <- survival::survfit(
  survival::Surv(time_to_event, churned) ~ segment_label,
  data = survival_data
)

lr_test <- survival::survdiff(
  survival::Surv(time_to_event, churned) ~ segment_label,
  data = survival_data
)
message(
  "Log-rank test chi^2 = ",
  round(as.numeric(lr_test$chisq), 4),
  " (groups = ", length(lr_test$n), ")"
)

seg_cols <- segment_colors()
pal <- unname(seg_cols[as.character(unique(survival_data$segment_label))])
pal <- pal[!is.na(pal)]
gg_args <- list(
  fit_km_seg,
  data = survival_data,
  conf.int = TRUE,
  risk.table = TRUE,
  pval = TRUE,
  legend.title = "Segment",
  ggtheme = theme_project()
)
if (length(pal) >= dplyr::n_distinct(survival_data$segment_label)) {
  gg_args$palette <- pal
}
p_km <- do.call(survminer::ggsurvplot, gg_args)

comb <- gridExtra::arrangeGrob(
  p_km$plot,
  p_km$table,
  nrow = 2,
  heights = c(3, 1)
)
ggplot2::ggsave(
  filename = here::here(
    "outputs", "figures", "churn", "km_curves_by_segment.png"
  ),
  plot = comb,
  width = 10,
  height = 9,
  dpi = 300
)

# Note: recency equals survival time; omit recency to avoid degenerate fit.
cox_fit <- survival::coxph(
  survival::Surv(time_to_event, churned) ~ frequency + monetary +
    avg_basket_size,
  data = survival_data
)

tryCatch(
  saveRDS(cox_fit, here::here("outputs", "models", "cox_model.rds")),
  error = function(e) stop("Save Cox model failed: ", conditionMessage(e))
)

print(summary(cox_fit))
print_cox_summary(cox_fit)

p_forest <- survminer::ggforest(cox_fit, data = survival_data)
ggplot2::ggsave(
  filename = here::here("outputs", "figures", "churn", "cox_forest_plot.png"),
  plot = p_forest,
  width = 10,
  height = 7,
  dpi = 300
)

zph <- survival::cox.zph(cox_fit)
message("cox.zph:")
print(zph)

nd <- survival_data |>
  dplyr::select(
    .data$frequency,
    .data$monetary,
    .data$avg_basket_size
  )

sf <- survival::survfit(cox_fit, newdata = nd)
summ <- summary(sf, times = c(30, 60, 90), extend = TRUE)
sv <- summ$surv

extract_churn <- function(surv_mat, k) {
  if (is.null(dim(surv_mat))) {
    return(pmax(0, pmin(1, 1 - surv_mat[k])))
  }
  nr <- nrow(surv_mat)
  nc <- ncol(surv_mat)
  if (nr == 3L) {
    return(pmax(0, pmin(1, 1 - surv_mat[k, ])))
  }
  if (nc == 3L) {
    return(pmax(0, pmin(1, 1 - surv_mat[, k])))
  }
  rep(NA_real_, nrow(nd))
}

churn_prob_30 <- extract_churn(sv, 1L)
churn_prob_60 <- extract_churn(sv, 2L)
churn_prob_90 <- extract_churn(sv, 3L)

risk_tier <- dplyr::case_when(
  churn_prob_90 > 0.7 ~ "High",
  churn_prob_90 >= 0.4 & churn_prob_90 <= 0.7 ~ "Medium",
  churn_prob_90 < 0.4 ~ "Low",
  TRUE ~ "Low"
)

churn_scores <- survival_data |>
  dplyr::mutate(
    churn_prob_30 = churn_prob_30,
    churn_prob_60 = churn_prob_60,
    churn_prob_90 = churn_prob_90,
    risk_tier = risk_tier
  )

tryCatch(
  readr::write_csv(
    churn_scores,
    here::here("data", "processed", "churn_scores.csv")
  ),
  error = function(e) stop("Write churn_scores failed: ", conditionMessage(e))
)

message("05_module_c_survival.R complete.")
