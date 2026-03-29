# Purpose: Apriori association rules, plots, Tableau export.
# Inputs: data/processed/transactions_clean.csv
# Outputs: figures, data/exports/tableau_association_rules.csv

source(here::here("R", "00_setup.R"))

transactions <- readr::read_csv(
  here::here("data", "processed", "transactions_clean.csv"),
  show_col_types = FALSE
) |>
  dplyr::mutate(
    invoice_no = as.character(.data$invoice_no),
    description = as.character(.data$description)
  ) |>
  dplyr::filter(!is.na(.data$description), nzchar(.data$description))

basket_list <- transactions |>
  dplyr::group_by(.data$invoice_no) |>
  dplyr::summarise(
    items = list(unique(.data$description)),
    .groups = "drop"
  ) |>
  dplyr::pull(.data$items)

trans <- as(basket_list, "transactions")

png(
  filename = here::here(
    "outputs", "figures", "market_basket", "item_frequency.png"
  ),
  width = 10,
  height = 7,
  units = "in",
  res = 300
)
arules::itemFrequencyPlot(
  trans,
  topN = 20,
  type = "absolute",
  main = "Top 20 items by frequency"
)
dev.off()

set.seed(SEED)
rules <- arules::apriori(
  trans,
  parameter = list(support = 0.01, confidence = 0.4, minlen = 2)
)
message("Total rules generated: ", length(rules))

rules_hi <- rules[arules::quality(rules)$lift > 1.5]
if (length(rules_hi) == 0L) {
  message("No rules with lift > 1.5; exporting top rules by lift from full set.")
  rules_hi <- rules
}
rules_sorted <- sort(rules_hi, by = "lift", decreasing = TRUE)
top_n <- min(20L, length(rules_sorted))
rules_top <- rules_sorted[seq_len(top_n)]

qual <- arules::quality(rules_top)
rd <- as(rules_top, "data.frame")
split_rule <- function(rule_str) {
  p <- strsplit(rule_str, " => ", fixed = TRUE)[[1]]
  lhs <- gsub("^\\{|\\}$", "", p[1])
  rhs <- gsub("^\\{|\\}$", "", p[2])
  c(lhs = lhs, rhs = rhs)
}
lr <- t(vapply(rd$rules, split_rule, character(2)))
lhs_chr <- lr[, 1]
rhs_chr <- lr[, 2]
export_df <- data.frame(
  rule_id = seq_len(nrow(qual)),
  lhs = lhs_chr,
  rhs = rhs_chr,
  support = qual$support,
  confidence = qual$confidence,
  lift = qual$lift,
  count = qual$count,
  recommendation_text = paste0(
    "If customer buys {", lhs_chr, "}, recommend {", rhs_chr, "}"
  ),
  stringsAsFactors = FALSE
)

out_csv <- here::here("data", "exports", "tableau_association_rules.csv")
tryCatch(
  readr::write_csv(export_df, out_csv),
  error = function(e) stop("Write association rules failed: ", conditionMessage(e))
)

png(
  filename = here::here(
    "outputs", "figures", "market_basket", "rules_scatter.png"
  ),
  width = 10,
  height = 7,
  units = "in",
  res = 300
)
plot(rules_top, method = "scatterplot", engine = "ggplot2")
dev.off()

png(
  filename = here::here(
    "outputs", "figures", "market_basket", "rules_network.png"
  ),
  width = 10,
  height = 7,
  units = "in",
  res = 300
)
plot(rules_top, method = "graph", engine = "igraph")
dev.off()

png(
  filename = here::here(
    "outputs", "figures", "market_basket", "rules_matrix.png"
  ),
  width = 10,
  height = 7,
  units = "in",
  res = 300
)
plot(rules_top, method = "matrix", engine = "ggplot2")
dev.off()

message("Business translation (top rules):")
conf_pct <- round(export_df$confidence * 100, 1)
for (i in seq_len(min(10L, nrow(export_df)))) {
  message(
    "If customer buys [", export_df$lhs[i], "], recommend [",
    export_df$rhs[i], "] (lift=",
    round(export_df$lift[i], 2), ", confidence=",
    conf_pct[i], "%)"
  )
}

message("04_module_b_market_basket.R complete.")
