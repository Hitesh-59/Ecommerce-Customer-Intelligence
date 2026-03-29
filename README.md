# E-Commerce Customer Intelligence Suite

**Who buys, what to bundle, when they churn — and how to act on it** using the UCI Online Retail dataset, hierarchical clustering, market basket analysis, survival analysis, and logistic regression, with Tableau-ready exports.

## Prerequisites

- **R** 4.1 or later (for native `|>` pipes)
- **RStudio** (recommended)
- **Pandoc** 1.12.3 or higher (for knitting HTML reports; bundled with RStudio, or install from [pandoc.org](https://pandoc.org/installing.html))
- **Tableau** Desktop or Public (optional, for dashboards)

## Installation

1. Clone or copy this repository and open `ecommerce_intelligence.Rproj` in RStudio (or set the working directory to this folder).

2. Initialise or restore the project library:

   ```r
   install.packages("renv", repos = "https://cloud.r-project.org")
   renv::restore()
   ```

   If `renv.lock` is not yet present, run `renv::init()` once, then `source("R/00_setup.R")` to install required packages, and `renv::snapshot()` to lock versions.

3. **Data:** place the UCI **Online Retail** Excel file in `data/raw/` as `Online Retail.xlsx`, or let `R/01_data_ingestion.R` download it automatically from the UCI repository.

## How to run (pipeline)

Run the scripts **in order** from the project root:

1. `source(here::here("R/00_setup.R"))`
2. `source(here::here("R/01_data_ingestion.R"))`
3. `source(here::here("R/02_eda.R"))`
4. `source(here::here("R/03_module_a_segmentation.R"))`
5. `source(here::here("R/04_module_b_market_basket.R"))`
6. `source(here::here("R/05_module_c_survival.R"))`
7. `source(here::here("R/06_module_d_logistic.R"))`
8. `source(here::here("R/07_module_e_exports.R"))`

### Render reports

Run the numbered `R/` scripts at least once so `data/processed/`, `outputs/figures/`, and `outputs/models/` exist (figures are required for the HTML reports). Then, from the project root (so `here::here()` resolves correctly), render all HTML reports:

```r
source(here::here("render_all_reports.R"))
```

Or call `rmarkdown::render()` with **`knit_root_dir`** set to the project root:

```r
files <- list.files(here::here("reports"), pattern = "[.]Rmd$", full.names = TRUE)
for (f in files) {
  rmarkdown::render(f, knit_root_dir = here::here())
}
```

During knitting, `R/00_setup.R` does not install packages (to avoid `renv` install hooks). Ensure dependencies are already installed (e.g. run `source(here::here("R/00_setup.R"))` in a normal R session first).

## Project structure

```
ecommerce-customer-intelligence/
├── README.md
├── .gitignore
├── renv.lock
├── render_all_reports.R
├── ecommerce_intelligence.Rproj
├── data/
│   ├── raw/
│   ├── processed/
│   └── exports/
├── R/
│   ├── 00_setup.R … 07_module_e_exports.R
│   └── utils/
├── reports/
├── outputs/
│   ├── figures/
│   └── models/
└── docs/
```

## Dataset citation

Daqing Chen. **Online Retail**. UCI Machine Learning Repository.  
<https://archive.ics.uci.edu/ml/datasets/Online+Retail>

## License

MIT
