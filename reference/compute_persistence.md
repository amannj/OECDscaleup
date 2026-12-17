# Growth trajectories before/after a scaling event ("transitions" and "evolutions")

Computes two related classification schemes: **transitions** (scaler
cohorts followed for three years) and **evolutions** (scaler cohorts
followed from six years before to three years after, further split by
entrant/incumbent/exiting status). The cohorts are set by
`config_scaleup(analysis_years = )`, see
[`table_years()`](https://amannj.github.io/OECDscaleup/reference/table_years.md).
Iterates over 8 `(hgstub, def)` HGF-definition combinations, each
starting fresh from `indicator_panel` — nothing computed for one
combination carries into the next.

## Usage

``` r
compute_persistence(config, indicator_panel)
```

## Arguments

- config:

  A `scaleup_config` from
  [`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md).

- indicator_panel:

  The output of
  [`build_indicator_panel()`](https://amannj.github.io/OECDscaleup/reference/build_indicator_panel.md).

## Value

A named list with up to 3 elements — `transitions`, `evolutions`,
`evolutions_by_entry` — each a data frame (see
[`vignette("output-tables")`](https://amannj.github.io/OECDscaleup/articles/output-tables.md)),
or absent from the list if this country's panel was too short to satisfy
any `(hgstub, def)` combination's length requirement for that output (a
short panel may produce none of the 3 CSVs).
