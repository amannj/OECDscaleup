# Run the trade package, reading and writing files on disk

Reads `base_financials_<country>`, `trade_RAW_<country>` and (if
present) `plants_RAW_<country>`, `exchange_rates` and `tl3_typology`
(`.dta`, or `.csv` with a schema; else the package's
[exchange_rates](https://amannj.github.io/OECDscaleup/reference/exchange_rates.md)
and
[tl3_typology](https://amannj.github.io/OECDscaleup/reference/tl3_typology.md))
from `config$input_dir`; runs
[`build_trade_accounts_indicators()`](https://amannj.github.io/OECDscaleup/reference/build_trade_accounts_indicators.md)
and
[`compute_trade_characteristics()`](https://amannj.github.io/OECDscaleup/reference/compute_trade_characteristics.md);
writes `trade_accounts_indicators_<country>` (in the format of
`base_financials`) to `config$input_dir` and
`n16_trade_characteristics_p1_<country>.csv` / `..._p2_...` to
`config$output_dir`. The second package
([`run_scaleup_pipeline()`](https://amannj.github.io/OECDscaleup/reference/run_scaleup_pipeline.md))
is not needed first: the trade package builds its own panel.

## Usage

``` r
run_trade_pipeline(config)
```

## Arguments

- config:

  A `scaleup_config` from
  [`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md).

## Value

Invisibly, a list with the `p1` and `p2` tables.
