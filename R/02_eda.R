# Purpose: Exploratory data analysis plots and summary statistics.
# Inputs: data/processed/transactions_clean.csv
# Outputs: PNG figures under outputs/figures/eda/

source(here::here("R", "00_setup.R"))

tx_path <- here::here("data", "processed", "transactions_clean.csv")
transactions <- readr::read_csv(tx_path, show_col_types = FALSE) |>
  dplyr::mutate(
    invoice_date = lubridate::as_datetime(.data$invoice_date)
  )

# 1. Monthly revenue
monthly <- transactions |>
  dplyr::mutate(
    ym = lubridate::floor_date(.data$invoice_date, "month")
  ) |>
  dplyr::group_by(.data$ym) |>
  dplyr::summarise(revenue = sum(.data$total_price), .groups = "drop")

p1 <- ggplot2::ggplot(monthly, ggplot2::aes(.data$ym, .data$revenue)) +
  ggplot2::geom_col(fill = "#2E86AB") +
  ggplot2::labs(
    title = "Monthly revenue",
    x = "Month",
    y = "Revenue"
  ) +
  theme_project()
save_plot(p1, "eda/monthly_revenue.png")

# 2. Top 10 countries by revenue
by_country <- transactions |>
  dplyr::group_by(.data$country) |>
  dplyr::summarise(revenue = sum(.data$total_price), .groups = "drop") |>
  dplyr::slice_max(.data$revenue, n = 10)

p2 <- ggplot2::ggplot(
  by_country,
  ggplot2::aes(reorder(.data$country, .data$revenue), .data$revenue)
) +
  ggplot2::geom_col(fill = "#A23B72") +
  ggplot2::coord_flip() +
  ggplot2::labs(
    title = "Top 10 countries by revenue",
    x = NULL,
    y = "Revenue"
  ) +
  theme_project()
save_plot(p2, "eda/top_countries_revenue.png")

# 3. Top 20 products by quantity
by_prod <- transactions |>
  dplyr::group_by(.data$description) |>
  dplyr::summarise(qty = sum(.data$quantity), .groups = "drop") |>
  dplyr::slice_max(.data$qty, n = 20)

p3 <- ggplot2::ggplot(
  by_prod,
  ggplot2::aes(reorder(.data$description, .data$qty), .data$qty)
) +
  ggplot2::geom_col(fill = "#F18F01") +
  ggplot2::coord_flip() +
  ggplot2::labs(
    title = "Top 20 products by quantity sold",
    x = NULL,
    y = "Quantity"
  ) +
  theme_project()
save_plot(p3, "eda/top_products_qty.png")

# 4. Order size distribution (TotalPrice per invoice)
inv_tot <- transactions |>
  dplyr::group_by(.data$invoice_no) |>
  dplyr::summarise(order_total = sum(.data$total_price), .groups = "drop")

p4 <- ggplot2::ggplot(inv_tot, ggplot2::aes(.data$order_total)) +
  ggplot2::geom_histogram(bins = 50, fill = "#2E86AB", colour = "white") +
  ggplot2::scale_x_continuous(limits = c(0, stats::quantile(
    inv_tot$order_total,
    0.99,
    na.rm = TRUE
  ))) +
  ggplot2::labs(
    title = "Order size distribution (truncated at 99th pct)",
    x = "Order total",
    y = "Count"
  ) +
  theme_project()
save_plot(p4, "eda/order_size_distribution.png")

# 5. Customer purchase frequency
cust_freq <- transactions |>
  dplyr::group_by(.data$customer_id) |>
  dplyr::summarise(n_invoices = dplyr::n_distinct(.data$invoice_no),
    .groups = "drop")

p5 <- ggplot2::ggplot(cust_freq, ggplot2::aes(.data$n_invoices)) +
  ggplot2::geom_histogram(bins = 40, fill = "#6C757D", colour = "white") +
  ggplot2::labs(
    title = "Customer purchase frequency (# distinct invoices)",
    x = "Invoices per customer",
    y = "Count"
  ) +
  theme_project()
save_plot(p5, "eda/customer_frequency.png")

# 6. Day-of-week and hour heatmap
tx_h <- transactions |>
  dplyr::mutate(
    dow = lubridate::wday(.data$invoice_date, label = TRUE, week_start = 1),
    hour = lubridate::hour(.data$invoice_date)
  ) |>
  dplyr::count(.data$dow, .data$hour)

p6 <- ggplot2::ggplot(tx_h, ggplot2::aes(.data$hour, .data$dow, fill = .data$n)) +
  ggplot2::geom_tile() +
  ggplot2::scale_fill_gradient(low = "white", high = "#2E86AB") +
  ggplot2::labs(
    title = "Purchases by day of week and hour",
    x = "Hour",
    y = "Day",
    fill = "Transactions"
  ) +
  theme_project()
save_plot(p6, "eda/dow_hour_heatmap.png")

# 7. Key statistics
median_order <- stats::median(inv_tot$order_total, na.rm = TRUE)
avg_orders_per_cust <- mean(cust_freq$n_invoices, na.rm = TRUE)
# most common purchase day (weekday name)
tx_dow <- transactions |>
  dplyr::mutate(
    dow = lubridate::wday(.data$invoice_date, label = TRUE, week_start = 1)
  )
tab <- table(tx_dow$dow)
common_day <- names(tab)[which.max(tab)]

message("Median order value: ", scales::dollar(median_order))
message("Avg orders per customer: ", round(avg_orders_per_cust, 2))
message("Most common purchase day: ", as.character(common_day))
