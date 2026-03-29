# Render all HTML reports from reports/*.Rmd (run from project root).
# Requires: Pandoc on PATH; pipeline scripts 01-07 run so figures and models exist.
# Loads packages via R/00_setup.R (non-knit), then knits each report.

library(here)
op <- options(knitr.in.progress = FALSE)
source(here::here("R/00_setup.R"))
options(op)

flist <- list.files(
  here::here("reports"),
  pattern = "[.]Rmd$",
  full.names = TRUE
)
for (f in flist) {
  message("Rendering: ", f)
  rmarkdown::render(f, knit_root_dir = here::here())
}
message("All reports rendered.")
