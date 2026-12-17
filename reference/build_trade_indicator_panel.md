# Build the trade extension's firm-year panel (`trade_indicator_panel`)

The panel of
[`build_indicator_panel()`](https://amannj.github.io/OECDscaleup/reference/build_indicator_panel.md)
with the firm-year trade panel
([`aggregate_trade_flows()`](https://amannj.github.io/OECDscaleup/reference/aggregate_trade_flows.md))
merged in, and exporter/importer flags, first-time exporters
(`y4_exporter`), heavy/light exporting turnover scalers (`HGX10/20`,
`HGNX10/20`), `sector_exporter` and `digit_sect` added. Regions are not
aggregated and there is no `reg_techgrad`.

## Usage

``` r
build_trade_indicator_panel(
  config,
  baseline_financials,
  trade_transactions,
  baseline_plants = NULL,
  exchange_rates = NULL,
  tl3_typology = NULL,
  storage_types = NULL,
  trade_storage_types = NULL
)
```

## Arguments

- config:

  A `scaleup_config` from
  [`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md).

- baseline_financials:

  A data frame of raw firm-level financials, as described in
  [variable_dictionary](https://amannj.github.io/OECDscaleup/reference/variable_dictionary.md)
  and
  [`vignette("input-data")`](https://amannj.github.io/OECDscaleup/articles/input-data.md).
  Must contain
  `idf, year, sector_1d, sector_2d, sector_3d, employment, turnover, region_2d`;
  every other column is optional and used only if present.

- trade_transactions:

  The transaction-level trade data (see
  [`aggregate_trade_flows()`](https://amannj.github.io/OECDscaleup/reference/aggregate_trade_flows.md)).

- baseline_plants:

  Optional data frame of establishment-level data (`baseline_plants` in
  [variable_dictionary](https://amannj.github.io/OECDscaleup/reference/variable_dictionary.md)),
  with columns `idf, idp, year`. If `NULL` (the default), no
  `multiplant` indicator is produced.

- exchange_rates:

  Optional data frame with columns `year, country, rate`, used for the
  non-euro countries in `country_settings$non_euro`. `NULL` (the
  default) uses the package's
  [exchange_rates](https://amannj.github.io/OECDscaleup/reference/exchange_rates.md).

- tl3_typology:

  Optional data frame with columns `region_3d, typology_access_cities`
  (and `classification`, to select `config$tl_classification`), used
  when `baseline_financials` has a `region_3d` column. `NULL` (the
  default) uses the package's
  [tl3_typology](https://amannj.github.io/OECDscaleup/reference/tl3_typology.md).

- storage_types:

  Optional named character vector giving the storage type (`"byte"`,
  `"int"`, `"long"`, `"float"`, `"double"`) of the columns of
  `baseline_financials`, as stored in its `.dta` file.
  [`run_baseline()`](https://amannj.github.io/OECDscaleup/reference/run_baseline.md)
  reads it from the file header. A `float` (or `byte`/`int`) variable
  rescaled to EUR thousand is rounded to single precision, as the file
  stores it. `NULL` (the default) treats every column as `double`.

- trade_storage_types:

  Optional storage types of `trade_transactions`.

## Value

A data frame, one row per `(idf, year)` of `baseline_financials`, ready
for
[`compute_trade_characteristics()`](https://amannj.github.io/OECDscaleup/reference/compute_trade_characteristics.md).
