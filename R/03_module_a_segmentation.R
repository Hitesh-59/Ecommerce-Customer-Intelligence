# Purpose: RFM, hierarchical clustering (Ward.D2), segment labels, figures.
# Inputs: data/processed/transactions_clean.csv
# Outputs: customers_rfm.csv, customers_segmented.csv, hclust_model.rds, PNGs

source(here::here("R", "00_setup.R"))

transactions <- readr::read_csv(
  here::here("data", "processed", "transactions_clean.csv"),
  show_col_types = FALSE
) |>
  dplyr::mutate(
    invoice_date = lubridate::as_datetime(.data$invoice_date)
  )

snapshot_date <- max(transactions$invoice_date, na.rm = TRUE) +
  lubridate::days(1)

rfm <- compute_rfm(transactions, as.Date(snapshot_date))

tryCatch(
  readr::write_csv(rfm, here::here("data", "processed", "customers_rfm.csv")),
  error = function(e) stop("Write customers_rfm failed: ", conditionMessage(e))
)

rfm_mat <- rfm |>
  dplyr::mutate(
    log_frequency = log1p(.data$frequency),
    log_monetary = log1p(.data$monetary)
  )

rfm_scaled <- as.data.frame(scale(rfm_mat |>
  dplyr::select(
    .data$recency,
    .data$log_frequency,
    .data$log_monetary
  )))
rownames(rfm_scaled) <- rfm$customer_id

d <- stats::dist(rfm_scaled, method = "euclidean")
hc <- stats::hclust(d, method = "ward.D2")

tryCatch(
  saveRDS(hc, here::here("outputs", "models", "hclust_model.rds")),
  error = function(e) stop("Save hclust failed: ", conditionMessage(e))
)

png(
  filename = here::here("outputs", "figures", "segmentation", "dendrogram.png"),
  width = 10,
  height = 7,
  units = "in",
  res = 300
)
plot(hc, labels = FALSE, main = "Hierarchical clustering (Ward.D2)")
dev.off()

# Elbow (WSS) and silhouette for k = 2:10
k_seq <- 2:10
wss <- vapply(k_seq, function(k) {
  cl <- stats::cutree(hc, k = k)
  sum(vapply(unique(cl), function(cc) {
    rows <- rfm_scaled[cl == cc, , drop = FALSE]
    sum(scale(rows, scale = FALSE)^2)
  }, numeric(1)))
}, numeric(1))

elbow_df <- data.frame(k = k_seq, wss = wss)
p_elbow <- ggplot2::ggplot(elbow_df, ggplot2::aes(.data$k, .data$wss)) +
  ggplot2::geom_line() +
  ggplot2::geom_point() +
  ggplot2::labs(title = "Elbow: within-cluster sum of squares", x = "k", y = "WSS") +
  theme_project()
save_plot(p_elbow, "segmentation/elbow_wss.png")

sil_vals <- vapply(k_seq, function(k) {
  cl <- stats::cutree(hc, k = k)
  mean(cluster::silhouette(cl, d)[, 3])
}, numeric(1))

sil_df <- data.frame(k = k_seq, silhouette = sil_vals)
p_sil <- ggplot2::ggplot(sil_df, ggplot2::aes(.data$k, .data$silhouette)) +
  ggplot2::geom_line() +
  ggplot2::geom_point() +
  ggplot2::labs(title = "Average silhouette width by k", x = "k", y = "Silhouette") +
  theme_project()
save_plot(p_sil, "segmentation/silhouette_scores.png")

k_opt <- 5L
message("Cutting dendrogram at k = ", k_opt)
clusters <- stats::cutree(hc, k = k_opt)
names(clusters) <- as.character(rfm$customer_id)

cluster_means <- rfm |>
  dplyr::mutate(cluster = clusters[as.character(.data$customer_id)]) |>
  dplyr::group_by(.data$cluster) |>
  dplyr::summarise(
    dplyr::across(c(.data$recency, .data$frequency, .data$monetary), mean),
    .groups = "drop"
  )

label_map <- assign_segment_labels(cluster_means)

segmented <- rfm |>
  dplyr::mutate(
    cluster_id = as.integer(clusters[as.character(.data$customer_id)]),
    segment_label = unname(label_map[as.character(.data$cluster_id)])
  )

# Country mode per customer for exports
country_by_cust <- transactions |>
  dplyr::group_by(.data$customer_id) |>
  dplyr::summarise(
    country = names(sort(table(.data$country), decreasing = TRUE)[1]),
    .groups = "drop"
  )

segmented <- segmented |>
  dplyr::left_join(country_by_cust, by = "customer_id")

tryCatch(
  readr::write_csv(
    segmented,
    here::here("data", "processed", "customers_segmented.csv")
  ),
  error = function(e) stop("Write segmented failed: ", conditionMessage(e))
)

# fviz_cluster (PCA) — cluster vector aligned to rfm_scaled row order
set.seed(SEED)
hc_clusters <- as.integer(clusters[as.character(rfm$customer_id)])
p_fviz <- factoextra::fviz_cluster(
  list(data = rfm_scaled, cluster = hc_clusters),
  data = rfm_scaled,
  geom = "point",
  ellipse.type = "convex",
  palette = "jco",
  ggtheme = theme_project()
) +
  ggplot2::labs(title = "RFM clusters (PCA view)")
ggplot2::ggsave(
  filename = here::here(
    "outputs", "figures", "segmentation", "fviz_cluster_pca.png"
  ),
  plot = p_fviz,
  width = 10,
  height = 7,
  dpi = 300
)

# RFM boxplots per cluster
long_rfm <- rfm |>
  dplyr::mutate(cluster = factor(clusters[as.character(.data$customer_id)])) |>
  tidyr::pivot_longer(
    c(.data$recency, .data$frequency, .data$monetary),
    names_to = "metric",
    values_to = "value"
  )

p_box <- ggplot2::ggplot(long_rfm, ggplot2::aes(
  .data$cluster,
  .data$value,
  fill = .data$cluster
)) +
  ggplot2::geom_boxplot(outlier.alpha = 0.3) +
  ggplot2::facet_wrap(~metric, scales = "free_y") +
  ggplot2::labs(title = "RFM distributions by cluster") +
  ggplot2::theme(legend.position = "none") +
  theme_project()
save_plot(p_box, "segmentation/rfm_boxplots_by_cluster.png")

sizes <- as.data.frame(table(clusters))
colnames(sizes) <- c("cluster", "n")
p_bar <- ggplot2::ggplot(sizes, ggplot2::aes(.data$cluster, .data$n)) +
  ggplot2::geom_col(fill = "#2E86AB") +
  ggplot2::labs(title = "Cluster sizes", x = "Cluster", y = "Customers") +
  theme_project()
save_plot(p_bar, "segmentation/cluster_sizes.png")

heat_df <- cluster_means |>
  dplyr::mutate(
    recency_z = scale(.data$recency)[, 1],
    frequency_z = scale(.data$frequency)[, 1],
    monetary_z = scale(.data$monetary)[, 1]
  ) |>
  tidyr::pivot_longer(
    dplyr::contains("_z"),
    names_to = "metric",
    values_to = "z"
  )

p_heat <- ggplot2::ggplot(
  heat_df,
  ggplot2::aes(.data$metric, factor(.data$cluster), fill = .data$z)
) +
  ggplot2::geom_tile() +
  ggplot2::scale_fill_gradient2(low = "#2166AC", mid = "white", high = "#B2182B") +
  ggplot2::labs(
    title = "Heatmap of mean RFM (z-scored) by cluster",
    x = NULL,
    y = "Cluster",
    fill = "Z"
  ) +
  theme_project()
save_plot(p_heat, "segmentation/rfm_heatmap_clusters.png")

message("03_module_a_segmentation.R complete.")
