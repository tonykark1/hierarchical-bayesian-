# Line coverage of R/ by the testthat suite. Run from the repository root:
#   Rscript tools/coverage.R
# Writes the rounded percentage to coverage-pct.txt.
library(testthat)
src <- normalizePath(list.files("R", "[.][Rr]$", full.names = TRUE))
tests <- normalizePath(list.files("tests/testthat", "^test.*[.][Rr]$", full.names = TRUE))
# The tests resolve paths from tests/testthat, as under testthat::test_dir().
old <- setwd("tests/testthat")
cov <- covr::file_coverage(src, tests, parent_env = globalenv())
setwd(old)
pct <- covr::percent_coverage(cov)
cat(sprintf("Coverage: %.1f%%\n", pct))
writeLines(as.character(round(pct)), "coverage-pct.txt")
