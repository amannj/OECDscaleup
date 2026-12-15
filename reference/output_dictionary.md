# Output dictionary: every column of every output table

One row per column of the tables the pipelines write
([`run_scaleup_pipeline()`](https://amannj.github.io/OECDscaleup/reference/run_scaleup_pipeline.md),
[`run_scaler_analysis()`](https://amannj.github.io/OECDscaleup/reference/run_scaler_analysis.md),
[`run_trade_pipeline()`](https://amannj.github.io/OECDscaleup/reference/run_trade_pipeline.md)),
with its definition. The codes those tables use (samples, categories,
classes, types, model terms) are in
[output_codes](https://amannj.github.io/OECDscaleup/reference/output_codes.md).
The article
[`vignette("output-tables")`](https://amannj.github.io/OECDscaleup/articles/output-tables.md)
presents both.

## Usage

``` r
output_dictionary
```

## Format

A data frame with one row per table and column:

- table:

  The table, e.g. `"characteristics"`.

- file:

  The file written to `output_dir`; `<CT>` is the country code of
  [`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md).

- part:

  `"Baseline"`, `"Scaler analysis"` or `"Trade (optional)"`.

- function:

  The function that computes the table.

- column:

  The column name; `dom_<var>` stands for one column per variable in
  `dom_vars` (only with `dominance = TRUE`).

- definition:

  What the column holds.

- needs:

  Input variables the column needs beyond the required ones (empty if
  none); without them the column is missing or empty.

## Source

Built by `data-raw/output_dictionary.R`; a test keeps it in line with
the columns the pipelines write.

## Details

Notation: t is the year of a row, the end of the three-year growth
window t-3 to t; a prefix `L3` means the value at t-3, `L6` at t-6, `F3`
at t+3. Money is in EUR thousand. Medians are approximate (see
[`approx_median()`](https://amannj.github.io/OECDscaleup/reference/approx_median.md)).
