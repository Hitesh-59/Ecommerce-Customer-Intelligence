# Model helper utilities for the E-Commerce Customer Intelligence Suite.

#' Compute RFM metrics per customer from transaction data.
#'
#' @param transactions_df Cleaned transactions (must include customer_id,
#'   invoice_no, invoice_date, total_price).
#' @param snapshot_date Date; recency is computed relative to this date.
#' @return Tibble with customer_id, recency, frequency, monetary.
#' @examples
#' \dontrun{
#' compute_rfm(tx, as.Date("2011-12-10"))
#' }
compute_rfm <- function(transactions_df, snapshot_date) {
  transactions_df |>
    dplyr::group_by(.data$customer_id) |>
    dplyr::summarise(
      recency = as.numeric(
        difftime(
          snapshot_date,
          max(.data$invoice_date, na.rm = TRUE),
          units = "days"
        )
      ),
      frequency = dplyr::n_distinct(.data$invoice_no),
      monetary = sum(.data$total_price, na.rm = TRUE),
      .groups = "drop"
    )
}

#' Assign business segment labels from cluster-level RFM means.
#'
#' Clusters are ranked by a composite score (low recency, high frequency,
#' high monetary) and mapped to five labels.
#'
#' @param cluster_means_df Tibble with cluster, mean recency, frequency,
#'   monetary.
#' @return Named character vector mapping cluster id (as character) to label.
#' @examples
#' \dontrun{
#' assign_segment_labels(means_df)
#' }
assign_segment_labels <- function(cluster_means_df) {
  z <- function(x) as.numeric(scale(x))
  labels <- c(
    "Champions",
    "Loyal Customers",
    "Potential Loyalists",
    "At-Risk",
    "Lost"
  )
  n <- nrow(cluster_means_df)
  if (n != length(labels)) {
    stop("assign_segment_labels expects exactly five clusters.")
  }
  df <- cluster_means_df |>
    dplyr::mutate(
      score = -z(.data$recency) +
        z(.data$frequency) +
        z(.data$monetary)
    ) |>
    dplyr::arrange(dplyr::desc(.data$score))
  stats::setNames(labels[seq_len(n)], as.character(df$cluster))
}

#' Compute area under the ROC curve.
#'
#' @param actual Binary vector (0/1).
#' @param predicted_prob Predicted probabilities.
#' @return Numeric AUC.
#' @examples
#' \dontrun{
#' compute_auc(y, p)
#' }
compute_auc <- function(actual, predicted_prob) {
  ok <- !is.na(actual) & !is.na(predicted_prob)
  if (sum(ok) < 2 || length(unique(actual[ok])) < 2) {
    return(NA_real_)
  }
  pROC::auc(pROC::roc(
    actual[ok],
    predicted_prob[ok],
    quiet = TRUE
  ))
}

#' Print a formatted hazard ratio table from a Cox model.
#'
#' @param cox_model An object of class \code{coxph}.
#' @return Invisibly returns summary \code{coef} matrix.
#' @examples
#' \dontrun{
#' print_cox_summary(fit)
#' }
print_cox_summary <- function(cox_model) {
  sm <- summary(cox_model)
  coefs <- sm$coefficients
  ci <- sm$conf.int
  tbl <- data.frame(
    term = rownames(coefs),
    hr = ci[, "exp(coef)"],
    hr_lower = ci[, "lower .95"],
    hr_upper = ci[, "upper .95"],
    p_value = coefs[, "Pr(>|z|)"],
    stringsAsFactors = FALSE
  )
  message("Cox model — hazard ratios (95% CI), p-values:")
  print(tbl, row.names = FALSE, digits = 3)
  invisible(coefs)
}
