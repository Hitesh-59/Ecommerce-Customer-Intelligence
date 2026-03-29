# Purpose: Logistic regression churn classifier, ROC, profit curve, model compare.
# Inputs: transactions_clean, churn_scores (optional baseline)
# Outputs: logistic_model.rds, figures

source(here::here("R", "00_setup.R"))

transactions <- readr::read_csv(
  here::here("data", "processed", "transactions_clean.csv"),
  show_col_types = FALSE
) |>
  dplyr::mutate(
    invoice_date = lubridate::as_datetime(.data$invoice_date)
  )

snapshot_date <- max(transactions$invoice_date, na.rm = TRUE)

inv_tot <- transactions |>
  dplyr::group_by(.data$customer_id, .data$invoice_no) |>
  dplyr::summarise(inv_total = sum(.data$total_price), .groups = "drop")

avg_inv <- inv_tot |>
  dplyr::group_by(.data$customer_id) |>
  dplyr::summarise(
    avg_basket_size = mean(.data$inv_total, na.rm = TRUE),
    .groups = "drop"
  )

cust_stats <- transactions |>
  dplyr::group_by(.data$customer_id) |>
  dplyr::summarise(
    first_purchase = min(.data$invoice_date, na.rm = TRUE),
    last_purchase = max(.data$invoice_date, na.rm = TRUE),
    recency = as.numeric(
      difftime(snapshot_date, .data$last_purchase, units = "days")
    ),
    frequency = dplyr::n_distinct(.data$invoice_no),
    monetary = sum(.data$total_price, na.rm = TRUE),
    unique_products_bought = dplyr::n_distinct(.data$stock_code),
    .groups = "drop"
  ) |>
  dplyr::left_join(avg_inv, by = "customer_id") |>
  dplyr::mutate(
    days_as_customer = as.numeric(
      difftime(.data$last_purchase, .data$first_purchase, units = "days")
    ),
    churned_60 = as.integer(.data$recency > 60)
  ) |>
  dplyr::filter(
    !is.na(.data$avg_basket_size),
    !is.na(.data$recency)
  )

set.seed(SEED)
train_idx <- caret::createDataPartition(
  cust_stats$churned_60,
  p = TRAIN_SPLIT,
  list = FALSE
)

train_data <- cust_stats[train_idx, , drop = FALSE]
test_data <- cust_stats[-train_idx, , drop = FALSE]

# Omit recency: churned_60 is 1 iff recency > 60 (perfect separation if included).
train_model <- train_data |>
  dplyr::select(
    .data$churned_60,
    .data$frequency,
    .data$monetary,
    .data$avg_basket_size,
    .data$days_as_customer,
    .data$unique_products_bought
  )

test_model <- test_data |>
  dplyr::select(
    .data$churned_60,
    .data$frequency,
    .data$monetary,
    .data$avg_basket_size,
    .data$days_as_customer,
    .data$unique_products_bought
  )

glm_fit <- stats::glm(
  churned_60 ~ .,
  family = stats::binomial(),
  data = train_model
)

tryCatch(
  saveRDS(glm_fit, here::here("outputs", "models", "logistic_model.rds")),
  error = function(e) stop("Save glm failed: ", conditionMessage(e))
)

message("Logistic regression summary (coefficients = log-odds):")
print(summary(glm_fit))
message("Odds ratios:")
print(exp(stats::coef(glm_fit)))

pred_test <- stats::predict(glm_fit, newdata = test_model, type = "response")
pred_class <- as.integer(pred_test >= 0.5)
cm <- caret::confusionMatrix(
  factor(pred_class, levels = c(0, 1)),
  factor(test_model$churned_60, levels = c(0, 1)),
  positive = "1"
)
message("Confusion matrix @ 0.5:")
print(cm)
if (!is.null(cm$byClass) && length(cm$byClass) > 1) {
  message(
    "Accuracy: ", round(cm$overall["Accuracy"], 4),
    " Precision: ", round(cm$byClass["Pos Pred Value"], 4),
    " Recall: ", round(cm$byClass["Sensitivity"], 4),
    " F1: ", round(cm$byClass["F1"], 4),
    " Specificity: ", round(cm$byClass["Specificity"], 4)
  )
} else if (!is.null(cm$byClass)) {
  message(
    "Accuracy: ", round(cm$overall["Accuracy"], 4),
    " Precision: ", round(cm$byClass["Pos Pred Value"], 4),
    " Recall: ", round(cm$byClass["Sensitivity"], 4),
    " F1: ", round(cm$byClass["F1"], 4),
    " Specificity: ", round(cm$byClass["Specificity"], 4)
  )
}

roc_obj <- pROC::roc(
  test_model$churned_60,
  pred_test,
  quiet = TRUE
)
auc_val <- as.numeric(pROC::auc(roc_obj))
message("AUC (logistic): ", round(auc_val, 4))

p_roc <- pROC::ggroc(roc_obj) +
  ggplot2::labs(
    title = "ROC curve — logistic churn (60-day)",
    subtitle = paste0("AUC = ", round(auc_val, 3))
  ) +
  theme_project()
save_plot(p_roc, "churn/roc_curve.png")

# Cost-benefit threshold search
thresholds <- seq(0.1, 0.9, by = 0.01)
tp_val <- 50
fp_cost <- -10
fn_cost <- -100
tn_val <- 0

profit_vec <- vapply(thresholds, function(th) {
  pc <- as.integer(pred_test >= th)
  act <- test_model$churned_60
  tp <- sum(pc == 1 & act == 1)
  fp <- sum(pc == 1 & act == 0)
  fn <- sum(pc == 0 & act == 1)
  tn <- sum(pc == 0 & act == 0)
  tp * tp_val + fp * fp_cost + fn * fn_cost + tn * tn_val
}, numeric(1))

opt_idx <- which.max(profit_vec)
opt_th <- thresholds[opt_idx]
message("Optimal profit threshold: ", round(opt_th, 3))

p_prof <- ggplot2::ggplot(
  data.frame(threshold = thresholds, profit = profit_vec),
  ggplot2::aes(.data$threshold, .data$profit)
) +
  ggplot2::geom_line(colour = "#2E86AB") +
  ggplot2::geom_vline(xintercept = opt_th, linetype = 2) +
  ggplot2::labs(
    title = "Expected profit vs classification threshold",
    x = "Threshold",
    y = "Expected profit ($)"
  ) +
  theme_project()
save_plot(p_prof, "churn/profit_curve.png")

pred_opt <- as.integer(pred_test >= opt_th)
cm_opt <- caret::confusionMatrix(
  factor(pred_opt, levels = c(0, 1)),
  factor(test_model$churned_60, levels = c(0, 1)),
  positive = "1"
)
message("Confusion matrix @ optimal threshold:")
print(cm_opt)
if (!is.null(cm_opt$byClass) && length(cm_opt$byClass) > 1) {
  message(
    "Accuracy: ", round(cm_opt$overall["Accuracy"], 4),
    " F1: ", round(cm_opt$byClass["F1"], 4)
  )
}

cox_path <- here::here("outputs", "models", "cox_model.rds")
if (file.exists(cox_path)) {
  cox_fit <- readRDS(cox_path)
  c_idx <- survival::concordance(cox_fit)$concordance
} else {
  c_idx <- NA_real_
}

cmp <- data.frame(
  model = c("Logistic (AUC)", "Cox (C-index)"),
  metric = c(auc_val, c_idx)
)
message("Model comparison:")
print(cmp)

message("06_module_d_logistic.R complete.")
