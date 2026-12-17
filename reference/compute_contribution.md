# Job/turnover creation-destruction accounting by firm sample

For the analysis years (see
[`table_years()`](https://amannj.github.io/OECDscaleup/reference/table_years.md))
and 16 firm samples, computes total employment/turnover created vs.
destroyed over the prior 3-year window, treating entrants as creating
their full current value and exits as destroying their full 3-years-ago
value.

## Usage

``` r
compute_contribution(config, indicator_panel)
```

## Arguments

- config:

  A `scaleup_config` from
  [`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md).

- indicator_panel:

  The output of
  [`build_indicator_panel()`](https://amannj.github.io/OECDscaleup/reference/build_indicator_panel.md).

## Value

A named list with two data frames, `contribution` (creation/ destruction
detail) and `contribution_totals` (undifferentiated aggregate); see
[`vignette("output-tables")`](https://amannj.github.io/OECDscaleup/articles/output-tables.md).
