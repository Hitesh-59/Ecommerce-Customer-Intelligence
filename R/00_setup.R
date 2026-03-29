# Purpose: Install/load packages, global options, constants, and utilities.
# Inputs: None (run from project root or via RStudio project).
# Outputs: Packages attached; ggplot2 default theme; sourced helpers.

options(encoding = "UTF-8")

knit_ctx <- isTRUE(getOption("knitr.in.progress"))

required_pkgs <- c(
  "readxl",
  "dplyr",
  "tidyr",
  "lubridate",
  "ggplot2",
  "scales",
  "cluster",
  "factoextra",
  "dendextend",
  "arules",
  "arulesViz",
  "survival",
  "survminer",
  "caret",
  "pROC",
  "ROCR",
  "knitr",
  "rmarkdown",
  "here",
  "janitor",
  "tibble",
  "readr",
  "gridExtra",
  "RColorBrewer"
)

if (!requireNamespace("here", quietly = TRUE)) {
  if (!knit_ctx) {
    install.packages("here", repos = "https://cloud.r-project.org")
  } else {
    stop("Package 'here' required for reports; run R/00_setup.R in a session first.")
  }
}
library(here)

# Activate renv if present (skip during knitr to avoid autoload conflicts)
renv_path <- here::here("renv", "activate.R")
if (file.exists(renv_path) && !isTRUE(getOption("knitr.in.progress"))) {
  source(renv_path)
}

missing <- required_pkgs[!vapply(required_pkgs, requireNamespace, logical(1),
  quietly = TRUE
)]
if (length(missing) > 0L && !knit_ctx) {
  message("Installing missing packages: ", paste(missing, collapse = ", "))
  # One package per call avoids renv multi-install reporting bugs on some setups.
  for (p in missing) {
    message("Installing: ", p)
    utils::install.packages(
      p,
      repos = "https://cloud.r-project.org",
      dependencies = TRUE
    )
  }
} else if (length(missing) > 0L && knit_ctx) {
  stop(
    "Missing packages for knit: ", paste(missing, collapse = ", "),
    ". Run R/00_setup.R once in a non-knit session."
  )
}

invisible(lapply(required_pkgs, function(p) {
  suppressPackageStartupMessages(library(p, character.only = TRUE))
}))

ggplot2::theme_set(ggplot2::theme_minimal())

CHURN_DAYS <- 90L
TRAIN_SPLIT <- 0.75
SEED <- 42L

set.seed(SEED)

source(here::here("R", "utils", "plot_helpers.R"))
source(here::here("R", "utils", "model_helpers.R"))

ensure_dirs <- c(
  here::here("data", "processed"),
  here::here("data", "exports"),
  here::here("outputs", "models"),
  here::here("outputs", "figures", "eda"),
  here::here("outputs", "figures", "segmentation"),
  here::here("outputs", "figures", "market_basket"),
  here::here("outputs", "figures", "churn")
)
for (d in ensure_dirs) {
  if (!dir.exists(d)) {
    dir.create(d, recursive = TRUE, showWarnings = FALSE)
  }
}

message("00_setup.R complete: packages loaded, CHURN_DAYS=", CHURN_DAYS)
