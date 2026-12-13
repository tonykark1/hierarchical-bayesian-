# Phase 1 baseline results

Run: GitHub Actions `Baseline recovery results` run 35581999367, on commit `38ab0b2` of the `phase-1-simulation` branch (the same code was later squashed into `main`). The table below was reproduced exactly with R 4.6.1 on Windows from `main`.

## Question

Before giving hierarchical Bayes credit for shrinkage, how much can an ordinary leakage-safe ridge estimator improve stock-level factor-beta recovery relative to OLS?

The simulation uses 100 stocks, 10 sectors, six factors (MKT, SMB, HML, RMW, CMA, MOM), and known true stock betas. Ridge lambda is selected with expanding-window validation. Predictor scaling is estimated inside each training fold only.

## Overall beta recovery

| Weekly observations | OLS RMSE | Ridge RMSE | Ridge RMSE improvement |
|---:|---:|---:|---:|
| 26 | 0.3965 | 0.3121 | 21.28% |
| 52 | 0.2626 | 0.2492 | 5.10% |
| 104 | 0.1824 | 0.1731 | 5.09% |
| 156 | 0.1547 | 0.1497 | 3.21% |
| 260 | 0.1245 | 0.1238 | 0.58% |
| 520 | 0.0790 | 0.0778 | 1.51% |

Each sample size uses its own seed (123 for 26 weeks, 124 for 52 weeks, and so on), so the rows are separate draws of the true betas and are not a paired comparison. This is why the improvement is not monotone in sample size (0.58% at 260 weeks, 1.51% at 520 weeks).

## Factor-level recovery

Ridge shrinks every standardised coefficient towards zero. In this design the true MKT betas are centred on 1.0 while the other factor betas are centred on 0.1 to 0.2, so ridge helps on SMB, HML, RMW, CMA and MOM but is worse than OLS on MKT at every sample size (for example MKT RMSE 0.230 for OLS against 0.340 for ridge at 26 weeks, and 0.047 against 0.060 at 520 weeks). The full factor-level table is written to `output/baseline_recovery.csv`. This is the expected cost of shrinking towards the wrong target, and it is the specific weakness that shrinkage towards a sector or market mean is meant to address.

## Robustness across seeds

`scripts/run_seed_robustness.R` repeats the comparison for seeds 1001 to 1020, reusing each seed across all six sample sizes.

| Weekly observations | Mean ridge improvement | Min | Max | Seeds where ridge is better |
|---:|---:|---:|---:|---:|
| 26 | 15.2% | 11.3% | 19.3% | 20 of 20 |
| 52 | 7.7% | 4.9% | 10.7% | 20 of 20 |
| 104 | 2.2% | -2.3% | 6.3% | 18 of 20 |
| 156 | 1.9% | -1.5% | 5.6% | 17 of 20 |
| 260 | 0.7% | -1.3% | 2.6% | 15 of 20 |
| 520 | -0.2% | -1.7% | 1.3% | 11 of 20 |

The ridge advantage at 26 and 52 weeks holds for every seed. The 21.28% figure for seed 123 sits slightly above the range of these 20 seeds, so the typical 26-week gain is closer to 15%. From 104 weeks onwards the difference is small relative to the variation across seeds, and at 520 weeks ridge and OLS are indistinguishable.

## Interpretation

The result establishes a non-Bayesian shrinkage hurdle for Phase 2.

- Shrinkage is especially valuable in the data-poor 26-week setting.
- The incremental value of ridge becomes much smaller as the sample grows, and it is not distinguishable from zero at 520 weeks across seeds.
- Therefore hierarchical Bayes should not be judged merely by whether it beats OLS. It must demonstrate value beyond a tuned generic shrinkage estimator, particularly in the small-sample settings where pooling should matter most.

This is a single seeded simulation design, not a general performance claim. The seed check above addresses sampling variation only. Later experiments will vary hierarchy strengths, factors, and deliberately corrupted group labels.

## Reproduction

Run:

```bash
Rscript scripts/run_baseline_recovery.R   # about 10 seconds
Rscript scripts/run_seed_robustness.R     # about 3 minutes
```

The workflow also uploads the full factor-level recovery tables as a GitHub Actions artifact.
