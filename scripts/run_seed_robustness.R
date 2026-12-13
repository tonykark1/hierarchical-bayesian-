# Repeat the Phase 1 OLS-vs-ridge comparison over several simulation seeds.
#
# The main runner (run_baseline_recovery.R) uses one seed per sample size, so
# each row of its table comes from a different draw of true betas. Here every
# seed is reused across all sample sizes, which makes the comparison paired and
# shows how much of the ridge advantage is seed noise. Takes about 3 minutes.

source("R/simulation.R")
source("R/model_ols.R")
source("R/model_ridge.R")
source("R/evaluation.R")

sample_sizes <- c(26L, 52L, 104L, 156L, 260L, 520L)
seeds <- 1001:1020
lambda_grid <- ridge_lambda_grid(n = 21L, min_lambda = 1e-4, max_lambda = 1e2)

overall_rmse <- function(est, truth) {
  s <- summarise_beta_recovery(join_estimates_to_truth(est, truth))
  s$rmse[s$factor == "ALL"]
}

rows <- list()
for (seed in seeds) {
  for (n in sample_sizes) {
    sim <- simulate_factor_panel(n_stocks = 100L, n_sectors = 10L, n_obs = n, seed = seed)
    f <- sim$metadata$factor_names
    rows[[length(rows) + 1L]] <- data.frame(
      seed = seed,
      n_obs = n,
      rmse_ols = overall_rmse(fit_ols_betas(sim$panel, f), sim$truth$stock),
      rmse_ridge = overall_rmse(
        fit_ridge_betas(sim$panel, f, lambda_grid = lambda_grid),
        sim$truth$stock
      )
    )
  }
}

results <- do.call(rbind, rows)
results$ridge_relative_improvement <- 1 - results$rmse_ridge / results$rmse_ols

summary_tab <- do.call(rbind, lapply(split(results, results$n_obs), function(d) {
  x <- d$ridge_relative_improvement
  data.frame(
    n_obs = d$n_obs[1],
    n_seeds = nrow(d),
    mean_improvement = mean(x),
    min_improvement = min(x),
    max_improvement = max(x),
    share_ridge_better = mean(x > 0)
  )
}))
rownames(summary_tab) <- NULL

dir.create("output", showWarnings = FALSE, recursive = TRUE)
write.csv(results, "output/seed_robustness.csv", row.names = FALSE)
write.csv(summary_tab, "output/seed_robustness_summary.csv", row.names = FALSE)

cat("\nRidge relative RMSE improvement over OLS across seeds:\n")
print(summary_tab, row.names = FALSE, digits = 3)
