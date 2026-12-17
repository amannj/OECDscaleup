# Characteristics of exporting and non-exporting scalers (trade extension)

A variant of
[`compute_characteristics()`](https://amannj.github.io/OECDscaleup/reference/compute_characteristics.md):

## Usage

``` r
compute_trade_characteristics(config, trade_indicator_panel)
```

## Arguments

- config:

  A `scaleup_config` from
  [`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md).

- trade_indicator_panel:

  The output of
  [`build_trade_indicator_panel()`](https://amannj.github.io/OECDscaleup/reference/build_trade_indicator_panel.md).

## Value

A list with the data frames `trade_characteristics` and
`trade_exporting_scalers`, written as
`trade_characteristics_<country>.csv` and
`trade_exporting_scalers_<country>.csv`.

## Details

- **trade_characteristics**: scalers, non-scalers and heavy/light
  exporting turnover scalers (`HGX`/`HGNX`) by exporter status, size-age
  group, sector group x exporter and digital intensity (all at t-3). The
  statistics of
  [`compute_characteristics()`](https://amannj.github.io/OECDscaleup/reference/compute_characteristics.md)
  plus medians of export value, products and partners, the mean share of
  the core product, and the shares of first-time exporters and
  importers. `HGX`/`HGNX` samples are not broken down by size-age or
  digital intensity.

- **trade_exporting_scalers**: exporting scalers only (exporter at t),
  by the breakdowns of
  [`compute_characteristics()`](https://amannj.github.io/OECDscaleup/reference/compute_characteristics.md),
  trade statistics only plus the share of heavy exporters.
