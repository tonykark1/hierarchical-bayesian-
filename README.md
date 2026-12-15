# Hierarchical Bayesian Factor Lab

[![R tests](https://github.com/tonykark1/hierarchical-bayesian-/actions/workflows/r-tests.yml/badge.svg)](https://github.com/tonykark1/hierarchical-bayesian-/actions/workflows/r-tests.yml) [![coverage](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/tonykark1/hierarchical-bayesian-/badges/coverage.json)](https://github.com/tonykark1/hierarchical-bayesian-/actions/workflows/r-tests.yml)

This project asks when sector-level hierarchical shrinkage improves the estimation of stock-level equity factor betas, compared with stock-by-stock OLS, ridge regression and independent Bayesian regressions. It is built so that the hierarchical model is allowed to lose: the aim is to find when pooling helps, when it does not, and when a wrong grouping causes harmful shrinkage.

## Status

Phase 1 is complete on `main`. It contains a simulated data-generating process with known market, sector and stock betas, an OLS baseline and a leakage-safe ridge baseline, tested and run under fixed seeds. No Bayesian model and no market data are on `main` yet. Work on the Bayesian layer is in progress on the `phase-2-bayesian` branch and is not described here.

## Phase 1 result

On simulated panels of 100 stocks in 10 sectors with six factors (MKT, SMB, HML, RMW, CMA, MOM), ridge with expanding-window tuning lowers stock-level beta RMSE relative to OLS mainly when the history is short.

| Weekly observations | OLS RMSE | Ridge RMSE | Improvement (seed 123 design) | Mean improvement over 20 paired seeds |
|---:|---:|---:|---:|---:|
| 26 | 0.3965 | 0.3121 | 21.3% | 15.2% |
| 52 | 0.2626 | 0.2492 | 5.1% | 7.7% |
| 104 | 0.1824 | 0.1731 | 5.1% | 2.2% |
| 156 | 0.1547 | 0.1497 | 3.2% | 1.9% |
| 260 | 0.1245 | 0.1238 | 0.6% | 0.7% |
| 520 | 0.0790 | 0.0778 | 1.5% | -0.2% |

The gain is positive for all 20 seeds at 26 and 52 weeks and is indistinguishable from zero at 520 weeks. Ridge is worse than OLS on the market beta at every sample size, because it shrinks towards zero while true market betas are centred on 1. This sets the hurdle for Phase 2: a hierarchical model has to beat a tuned generic shrinkage estimator, not just OLS, and shrinking towards a sector or market mean is the obvious way to avoid the market-beta penalty. These are results on one simulation design only. Details, the factor-level table and the seed check are in [results/phase1_baseline.md](results/phase1_baseline.md).

## Quick start

The Phase 1 code is base R. From the repository root, this reproduces the first two rows of the results table in about three seconds:

```r
for (f in list.files("R", pattern = "[.]R$", full.names = TRUE)) source(f)

# OLS vs leakage-safe ridge on simulated panels with known betas (100 stocks, 10 sectors)
res <- run_baseline_recovery_experiment(
  sample_sizes = c(26L, 52L), n_stocks = 100L, n_sectors = 10L, seed = 123L,
  lambda_grid = ridge_lambda_grid(n = 21L, min_lambda = 1e-4, max_lambda = 1e2)
)
all <- res[res$factor == "ALL", c("n_obs", "estimator", "rmse")]
print(all[order(all$n_obs), ], row.names = FALSE, digits = 4)
```

```text
 n_obs estimator   rmse
    26       OLS 0.3965
    26     Ridge 0.3121
    52       OLS 0.2626
    52     Ridge 0.2492
```

## Validation findings

Scope: Phase 1 simulation evidence on one data-generating design. There is no Bayesian model and no market data on `main` yet.

| ID | Area | Finding | Severity | Status | Evidence |
|---|---|---|---|---|---|
| F1 | Consistency | The targets pipeline and the baselines notebook used a ridge grid up to 1e3, while the script behind the published results uses 1e-4 to 1e2. | Medium | Fixed. All entry points use the same grid. | `_targets.R`, `analysis/02_baselines.qmd` |
| F2 | Headline robustness | The published 21.3% ridge gain at 26 weeks comes from one seed. Across 20 paired seeds the mean is 15.2% (range 11.3% to 19.3%). | Medium | Fixed. Both are reported. | [results/phase1_baseline.md](results/phase1_baseline.md), `scripts/run_seed_robustness.R` |
| F3 | Design | The published table uses a different seed for each sample size, so its rows are not paired and the gain is not monotone in n. | Low | Mitigated. The seed check reuses each seed across all sample sizes. | [results/phase1_baseline.md](results/phase1_baseline.md) |
| F4 | Estimator | Ridge is worse than OLS on the market beta at every sample size, because it shrinks towards zero while true market betas centre on 1. | Medium | Open, accepted. This motivates shrinkage towards a sector or market mean in Phase 2. | [results/phase1_baseline.md](results/phase1_baseline.md) |
| F5 | Coverage of the pipeline | The Quarto notebooks and the `targets` pipeline are not run in CI. | Low | Open. | `.github/workflows/r-tests.yml` |

## Model

The hierarchy is market, then sector, then stock. For stock `i` in sector `s(i)` and factor `k`:

```text
beta[i,k] ~ Normal(mu[s(i),k], tau[s(i),k])
mu[s,k]   ~ Normal(mu_market[k], kappa[k])
```

The simulator in `R/simulation.R` draws sector betas around fixed market means (sector sd 0.20), stock betas around their sector (stock sd 0.15), equicorrelated factor returns and stock-specific residual volatility.

The ridge baseline in `R/model_ridge.R` standardises predictors within each training fold only, leaves the intercept unpenalised, and picks lambda per stock by expanding-window validation, so no future observation enters the tuning sample.

## Running it

The Phase 1 code uses base R only. Tests need `testthat`. The optional pipeline in `_targets.R` needs `targets`, and the notebooks in `analysis/` need Quarto. Run everything from the repository root.

```bash
Rscript tests/testthat.R                    # unit tests
Rscript scripts/run_baseline_recovery.R     # results table, about 10 seconds
Rscript scripts/run_seed_robustness.R       # 20-seed check, about 3 minutes
Rscript tools/coverage.R                    # line coverage of R/ by the tests (needs covr)
```

Both scripts write CSV tables to `output/`, which is not tracked. GitHub Actions runs the tests on every push to `main` and can rerun the baseline experiment on demand.

## Repository layout

```text
R/simulation.R        simulated factor panel with known betas
R/model_ols.R         stock-by-stock OLS
R/model_ridge.R       leakage-safe ridge with expanding-window tuning
R/evaluation.R        joins estimates to true betas, RMSE/MAE/bias, experiment runners
scripts/              reproducible experiment runners
analysis/             Quarto notebooks for the simulation and the baselines
results/              written-up results
tests/testthat/       unit tests
```

## Plan

Later phases add an independent Bayesian regression and the hierarchical model, then move to about 100 liquid equities with weekly returns. The questions to test are whether hierarchical shrinkage reduces beta error when stock histories are short, whether that advantage fades as the sample grows, whether it differs by factor, and whether deliberately wrong sector labels remove or reverse it. Bayesian fits will be checked with R-hat, bulk and tail ESS, divergences, prior and posterior predictive checks, parameter recovery and prior sensitivity before any comparison is reported. Regime models, dynamic correlations and portfolio construction are out of scope.
