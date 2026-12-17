# Changelog

## OECDscaleup 0.2.0

- **Three parts in one package.** The baseline
  ([`run_baseline()`](https://amannj.github.io/OECDscaleup/reference/run_baseline.md)),
  the new high-growth scalers, the fastest-growing scalers and scalers
  growing into mid-caps
  ([`run_high_growth_scalers()`](https://amannj.github.io/OECDscaleup/reference/run_high_growth_scalers.md)),
  and the trade extension
  ([`run_trade()`](https://amannj.github.io/OECDscaleup/reference/run_trade.md)),
  with one configuration.
- **Harmonised names.** Functions, settings, files, output columns and
  codes follow one naming scheme, so existing scripts need updating: for
  example `run_scaleup_pipeline()` is now
  [`run_baseline()`](https://amannj.github.io/OECDscaleup/reference/run_baseline.md),
  `build_accounts_indicators()` is
  [`build_indicator_panel()`](https://amannj.github.io/OECDscaleup/reference/build_indicator_panel.md),
  `financials_unit` is `monetary_unit`, the input file `plants_RAW` is
  `plants`, and the output files are named after their part
  (`baseline_characteristics_<CTY>.csv`). Country codes are ISO3
  (`FRA`).
- **Complete documentation of the input and output data**, as articles
  and as datasets (`variable_dictionary`, `output_dictionary`,
  `output_codes`), and a step-by-step article on the whole workflow.
- **Improved accessibility.** Input files in `.dta` or `.csv`;
  [`check_inputs()`](https://amannj.github.io/OECDscaleup/reference/check_inputs.md)
  checks a country’s files before a run; the analysis years follow the
  data; reference data up to date (OECD TL2024 regional typology,
  exchange rates for 2008-2025).
- Some indicator computations were revised, so results can differ from
  version 0.1.0.

## OECDscaleup 0.1.0

The translation to R of the OECD Scale Up routines written in Stata (the
“Second Package”, version 1.3): `build_accounts_indicators()`,
[`compute_characteristics()`](https://amannj.github.io/OECDscaleup/reference/compute_characteristics.md),
[`compute_persistence()`](https://amannj.github.io/OECDscaleup/reference/compute_persistence.md),
[`compute_contribution()`](https://amannj.github.io/OECDscaleup/reference/compute_contribution.md)
and
[`compute_predictors()`](https://amannj.github.io/OECDscaleup/reference/compute_predictors.md),
run from files by `run_scaleup_pipeline()`. The results were checked
table by table against those of the original routines. This version is
kept on the branch `Stata-to-R`.
