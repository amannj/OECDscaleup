# Configuration of a country's run

Constructs and validates the configuration shared by every pipeline
stage, passed to every function of the package.

## Usage

``` r
config_scaleup(
  country,
  input_dir,
  output_dir,
  nace_revision,
  nace_rev21_from = NULL,
  dominance = FALSE,
  dominance_vars = c("employment", "turnover"),
  dominance_n = 2,
  monetary_unit = NULL,
  trade_monetary_unit = NULL,
  tl_classification = "TL2024",
  analysis_years = "all",
  tl3_typology = NULL,
  exchange_rates = NULL
)
```

## Arguments

- country:

  ISO 3166-1 alpha-3 country code (three letters, e.g. `"FRA"`). It
  names the input and output files (`<CTY>` in the file names of the
  documentation) and selects the country-specific defaults of
  [country_settings](https://amannj.github.io/OECDscaleup/reference/country_settings.md).

- input_dir:

  Folder holding `baseline_financials_<CTY>` (and
  `baseline_plants_<CTY>` if available), as `.dta` files or `.csv` files
  with a schema
  ([`write_input_schema()`](https://amannj.github.io/OECDscaleup/reference/write_input_schema.md)).
  Must already exist.

- output_dir:

  Folder the final CSV outputs and logs are written to. Must already
  exist.

- nace_revision:

  Required. The NACE revision of the sector codes (`sector_1d`,
  `sector_2d`, `sector_3d`) in `baseline_financials`: `"2"` (NACE
  Rev. 2) or `"2.1"` (NACE Rev. 2.1, used for statistics from reference
  year 2025). The pipeline's sector rules are written for Rev. 2; Rev.
  2.1 codes are converted to Rev. 2 first. The build stops if the codes
  do not match the declared revision (a section letter that does not
  belong to its division, division 45 in Rev. 2.1, section V in Rev. 2).

- nace_rev21_from:

  For a panel coded in Rev. 2 up to some year and in Rev. 2.1 after: the
  first year in Rev. 2.1 (with `nace_revision = "2"`). `NULL` (the
  default): one revision for every year.

- dominance:

  Logical; if `TRUE`, every output table gains `dom_<var>`
  disclosure-control columns for each variable in `dominance_vars`.
  Default `FALSE`.

- dominance_vars:

  Character vector of variables the dominance ratio is computed on (only
  used if `dominance = TRUE`). Default `c("employment", "turnover")`.

- dominance_n:

  Number of top units defining the dominance ratio (e.g. `2` means
  "share held by the 2 largest firms"). Default `2`.

- monetary_unit:

  The monetary unit of the money variables of the baseline
  (`baseline_financials`): `"EUR thousand"` (as the variable dictionary
  asks) or `"EUR"` (divided by 1000 on input). `NULL` (the default): EUR
  for the countries in `country_settings$rescale_to_thousands`, EUR
  thousand otherwise. The build stops when turnover per employee does
  not fit EUR thousand after this step.

- trade_monetary_unit:

  The monetary unit of the trade extension (`trade_value` in
  `trade_transactions_<CTY>`): `"EUR"` (divided by 1000) or
  `"EUR thousand"`. `NULL` (the default): EUR for the countries in
  `country_settings$trade_values_in_eur`, EUR thousand otherwise. Each
  extension with data of its own has its own
  `<extension>_monetary_unit`.

- tl_classification:

  The OECD territorial classification of the region codes (`region_2d`,
  `region_3d`): `"TL2024"` (the default; NUTS 2024 for EU countries) or
  `"TL2021"` (NUTS 2021). It selects the regional typology of
  [tl3_typology](https://amannj.github.io/OECDscaleup/reference/tl3_typology.md);
  see
  [`vignette("input-data")`](https://amannj.github.io/OECDscaleup/articles/input-data.md).

- analysis_years:

  The reference years t of the tables that follow firms over time
  (transitions, evolutions, contribution, the predictor regressions),
  which need data from years before and after t. A scaler in year t grew
  over t-3 to t, so t-3 must be in the data; following it up also needs
  t+3. `"all"` (the default): every year the data allow, see
  [`table_years()`](https://amannj.github.io/OECDscaleup/reference/table_years.md).
  `"fixed"`: transitions 2014-2016, evolutions 2017, contribution 2014,
  2017 and 2019-2021, regressions 2014, 2017 and 2020, where the data
  allow. Or a vector of years, each used where the data allow it. For
  panels that run past 2021, `"all"` is preferred, as otherwise the most
  recent years are not evaluated.

- tl3_typology:

  The OECD regional typology of TL3 regions used for the urban/rural
  breakdown. `NULL` (the default): the package's
  [tl3_typology](https://amannj.github.io/OECDscaleup/reference/tl3_typology.md)
  (TL2024 territorial correspondence table). Or another table: a data
  frame, or the path of a `.dta` file or of a `.csv` file with a schema,
  with the columns `region_3d` and `typology_access_cities` (and
  `classification`, to select `tl_classification`).

- exchange_rates:

  The annual average euro exchange rates of the non-euro countries.
  `NULL` (the default): the package's
  [exchange_rates](https://amannj.github.io/OECDscaleup/reference/exchange_rates.md).
  Or another table: a data frame, or the path of a `.dta` file or of a
  `.csv` file with a schema, with the columns `year`, `country` (ISO3)
  and `rate` (national currency per euro).

## Value

An object of class `scaleup_config`.

## Examples

``` r
if (FALSE) { # \dontrun{
cfg <- config_scaleup(
  country = "FRA",
  input_dir = "V:/SCALE_UP/DTA/",
  output_dir = "V:/SCALE_UP/TMP/",
  nace_revision = "2",
  dominance = FALSE
)
} # }
```
