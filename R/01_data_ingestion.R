# Purpose: Ingest UCI Online Retail data, clean, save processed transactions.
# Inputs: data/raw/*.xlsx (downloads if missing).
# Outputs: data/processed/transactions_clean.csv

source(here::here("R", "00_setup.R"))

raw_dir <- here::here("data", "raw")
if (!dir.exists(raw_dir)) {
  dir.create(raw_dir, recursive = TRUE, showWarnings = FALSE)
}

raw_candidates <- c(
  here::here("data", "raw", "Online Retail.xlsx"),
  here::here("data", "raw", "online_retail.xlsx")
)
raw_path <- raw_candidates[file.exists(raw_candidates)][1]

if (is.na(raw_path)) {
  message("Downloading UCI Online Retail dataset to data/raw/ ...")
  raw_path <- here::here("data", "raw", "Online Retail.xlsx")
  uci_url <- paste0(
    "https://archive.ics.uci.edu/ml/machine-learning-databases/",
    "00352/Online%20Retail.xlsx"
  )
  tryCatch(
    download.file(uci_url, raw_path, mode = "wb", quiet = TRUE),
    error = function(e) {
      stop(
        "Could not download data. Place Online Retail.xlsx in data/raw/. ",
        conditionMessage(e)
      )
    }
  )
}

message("Reading: ", raw_path)
raw_df <- readxl::read_excel(raw_path)

transactions <- raw_df |>
  janitor::clean_names() |>
  dplyr::filter(!is.na(.data$customer_id)) |>
  dplyr::mutate(invoice_no = as.character(.data$invoice_no)) |>
  dplyr::filter(!grepl("^c", .data$invoice_no, ignore.case = TRUE)) |>
  dplyr::filter(.data$quantity > 0, .data$unit_price > 0) |>
  dplyr::mutate(
    total_price = .data$quantity * .data$unit_price,
    invoice_date = lubridate::as_datetime(.data$invoice_date),
    month = lubridate::month(.data$invoice_date),
    year = lubridate::year(.data$invoice_date)
  )

proc_dir <- here::here("data", "processed")
if (!dir.exists(proc_dir)) {
  dir.create(proc_dir, recursive = TRUE, showWarnings = FALSE)
}
out_path <- here::here("data", "processed", "transactions_clean.csv")
tryCatch(
  readr::write_csv(transactions, out_path),
  error = function(e) stop("Write failed: ", conditionMessage(e))
)

message("Summary — transactions: ", nrow(transactions))
message("Unique customers: ", dplyr::n_distinct(transactions$customer_id))
message(
  "Date range: ",
  format(min(transactions$invoice_date, na.rm = TRUE), "%Y-%m-%d"),
  " to ",
  format(max(transactions$invoice_date, na.rm = TRUE), "%Y-%m-%d")
)
message(
  "Total revenue: ",
  scales::dollar(sum(transactions$total_price, na.rm = TRUE))
)
