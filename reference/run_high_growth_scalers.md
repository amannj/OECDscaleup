# Run the high-growth scalers (top scalers, scalers to mid-caps) from files

After
[`run_baseline()`](https://amannj.github.io/OECDscaleup/reference/run_baseline.md)
(or
[`run_trade()`](https://amannj.github.io/OECDscaleup/reference/run_trade.md)):
reads the indicator panel those write to `config$input_dir`, preferring
`trade_indicator_panel_<country>` (it adds exporter status as a
breakdown) over `baseline_indicator_panel_<country>`, `.dta` or `.csv`,
runs
[`compute_top_scalers()`](https://amannj.github.io/OECDscaleup/reference/compute_top_scalers.md)
twice (without and with `joint_growth`) and
[`compute_midcap_crossings()`](https://amannj.github.io/OECDscaleup/reference/compute_midcap_crossings.md),
and writes to `config$output_dir`:

- `hgs_top_scalers_<country>.csv` (both versions, column
  `joint_growth`);

- `hgs_midcap_incidence_<country>.csv`,
  `hgs_midcap_entry_<country>.csv`, `hgs_midcap_by_year_<country>.csv`,
  `hgs_midcap_coverage_<country>.csv`,
  `hgs_midcap_hazard_<country>.csv`.

## Usage

``` r
run_high_growth_scalers(config)
```

## Arguments

- config:

  A `scaleup_config` from
  [`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md).

## Value

Invisibly, a list of the tables written.

## Details

The money variables of the indicator panel are in EUR thousand (the
build rescales them, see `monetary_unit` in
[`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md)),
as the mid-cap thresholds need;
[`compute_midcap_crossings()`](https://amannj.github.io/OECDscaleup/reference/compute_midcap_crossings.md)
stops if they look like euros.
