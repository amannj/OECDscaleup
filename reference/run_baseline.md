# Run the baseline, reading and writing files on disk

Reads the raw inputs from `config$input_dir`, runs
[`build_indicator_panel()`](https://amannj.github.io/OECDscaleup/reference/build_indicator_panel.md)
followed by the four independent downstream stages
([`compute_characteristics()`](https://amannj.github.io/OECDscaleup/reference/compute_characteristics.md),
[`compute_persistence()`](https://amannj.github.io/OECDscaleup/reference/compute_persistence.md),
[`compute_contribution()`](https://amannj.github.io/OECDscaleup/reference/compute_contribution.md),
[`compute_predictors()`](https://amannj.github.io/OECDscaleup/reference/compute_predictors.md)),
and writes every output CSV to `config$output_dir` plus the intermediate
panel `baseline_indicator_panel_<country>` back to `config$input_dir`,
in the format of `baseline_financials` (`.dta`, or `.csv` with its
schema).

## Usage

``` r
run_baseline(config)
```

## Arguments

- config:

  A `scaleup_config` from
  [`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md).

## Value

Invisibly, a named list of every non-`NULL` output table produced (the
same tables written to `config$output_dir`).

## Details

This is the only function in the package that performs file I/O; every
`compute_*()`/`build_*()` function is a pure, directly-testable
data-frame-in-data-frame-out transformation. Call the pure functions
directly if you already have the inputs loaded in R.

The regional typology and the exchange rates are those set in
[`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md):
by default the package's
[tl3_typology](https://amannj.github.io/OECDscaleup/reference/tl3_typology.md)
(for `config$tl_classification`) and
[exchange_rates](https://amannj.github.io/OECDscaleup/reference/exchange_rates.md).

Each input may be a `.dta` file or a `.csv` file with a schema of its
column types (see
[`write_input_schema()`](https://amannj.github.io/OECDscaleup/reference/write_input_schema.md));
a file in both formats stops the run.
