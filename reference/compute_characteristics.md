# Descriptive characteristics of scaler and non-scaler populations

For every combination of 24 firm samples (each HGF definition, its
"eligible non-scaler" complement, micro/non-micro) and up to 12 category
breakdowns (age, size, sector, region, ownership, ...), reports firm
counts, mean growth rates, the disclosure-safe
[`approx_median()`](https://amannj.github.io/OECDscaleup/reference/approx_median.md)
of size/age/productivity/financial variables, and (optionally)
[`dominance_share()`](https://amannj.github.io/OECDscaleup/reference/dominance_share.md)
concentration statistics.

## Usage

``` r
compute_characteristics(config, indicator_panel)
```

## Arguments

- config:

  A `scaleup_config` from
  [`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md).

- indicator_panel:

  The output of
  [`build_indicator_panel()`](https://amannj.github.io/OECDscaleup/reference/build_indicator_panel.md).

## Value

A data frame, one row per `(sample, category, group, year)` cell, with
the columns of `baseline_characteristics_<country>.csv` (see
[`vignette("output-tables")`](https://amannj.github.io/OECDscaleup/articles/output-tables.md)).
