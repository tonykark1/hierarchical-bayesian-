# Hierarchical Bayesian Factor Lab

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
