# Classify scalers by pre-period predictor quartile and regress scaling on them

The entire procedure is a no-op unless `added_value`,
`tangible_fixed_assets`, and `labour_costs` all exist in
`indicator_panel`. First classifies first-time-eligible scalers into 6
"driver" types based on which pre-period predictor(s) (productivity,
capital intensity, wages) sit in the top sector-year quartile, then fits
a battery of linear-probability regressions of scaling on those same
predictors.

## Usage

``` r
compute_predictors(config, indicator_panel)
```

## Arguments

- config:

  A `scaleup_config` from
  [`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md).

- indicator_panel:

  The output of
  [`build_indicator_panel()`](https://amannj.github.io/OECDscaleup/reference/build_indicator_panel.md).

## Value

A named list with `predictor_types` and `predictor_regressions` data
frames (see
[`vignette("output-tables")`](https://amannj.github.io/OECDscaleup/articles/output-tables.md)),
or an empty list if the precondition isn't met.

## Details

The strategic types use *levels* at t-3: MFP (the "productivity" type),
tangible fixed assets over turnover and the average wage. MFP growth
enters the regressions (model 2) and the Transformational / Expansionist
types.
