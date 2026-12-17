# Run the full Scale-Up pipeline, reading and writing files on disk

Reads the raw inputs from `config$input_dir`, runs
[`build_accounts_indicators()`](https://amannj.github.io/OECDscaleup/reference/build_accounts_indicators.md)
followed by the four independent downstream stages
([`compute_characteristics()`](https://amannj.github.io/OECDscaleup/reference/compute_characteristics.md),
[`compute_persistence()`](https://amannj.github.io/OECDscaleup/reference/compute_persistence.md),
[`compute_contribution()`](https://amannj.github.io/OECDscaleup/reference/compute_contribution.md),
[`compute_predictors()`](https://amannj.github.io/OECDscaleup/reference/compute_predictors.md)),
and writes every output CSV to `config$output_dir` plus the intermediate
panel `accounts_indicators_<country>` back to `config$input_dir`, in the
format of `base_financials` (`.dta`, or `.csv` with its schema).

## Usage

``` r
run_scaleup_pipeline(config)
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

The regional typology and the exchange rates are the package's
[tl3_typology](https://amannj.github.io/OECDscaleup/reference/tl3_typology.md)
(for `config$tl_classification`) and
[exchange_rates](https://amannj.github.io/OECDscaleup/reference/exchange_rates.md),
unless a `tl3_typology` or `exchange_rates` file is in
`config$input_dir`.

Each input may be a Stata `.dta` file or a `.csv` file with a schema of
its column types (see
[`write_input_schema()`](https://amannj.github.io/OECDscaleup/reference/write_input_schema.md));
a file in both formats stops the run.
