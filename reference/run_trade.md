# Run the trade extension, reading and writing files on disk

Reads `baseline_financials_<country>`, `trade_transactions_<country>`
and (if present) `baseline_plants_<country>` (`.dta`, or `.csv` with a
schema) from `config$input_dir`; runs
[`build_trade_indicator_panel()`](https://amannj.github.io/OECDscaleup/reference/build_trade_indicator_panel.md)
and
[`compute_trade_characteristics()`](https://amannj.github.io/OECDscaleup/reference/compute_trade_characteristics.md);
writes `trade_indicator_panel_<country>` (in the format of
`baseline_financials`) to `config$input_dir` and
`trade_characteristics_<country>.csv` and
`trade_exporting_scalers_<country>.csv` to `config$output_dir`. The
reference tables are those set in
[`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md).
[`run_baseline()`](https://amannj.github.io/OECDscaleup/reference/run_baseline.md)
is not needed first: the trade extension builds its own panel.

## Usage

``` r
run_trade(config)
```

## Arguments

- config:

  A `scaleup_config` from
  [`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md).

## Value

Invisibly, a list with the tables `trade_characteristics` and
`trade_exporting_scalers`.
