# Check the input data against the variable dictionary

Run before
[`run_baseline()`](https://amannj.github.io/OECDscaleup/reference/run_baseline.md)
or
[`run_trade()`](https://amannj.github.io/OECDscaleup/reference/run_trade.md):
checks the input files of a country against
[variable_dictionary](https://amannj.github.io/OECDscaleup/reference/variable_dictionary.md)
and the rules of the build, and lists what would stop the build
(errors), what looks wrong or will be lost (warnings) and what the build
will do to the data (notes). The data are not changed.

## Usage

``` r
check_inputs(
  config,
  baseline_financials = NULL,
  baseline_plants = NULL,
  trade_transactions = NULL,
  tl3_typology = NULL,
  exchange_rates = NULL
)
```

## Arguments

- config:

  A `scaleup_config` from
  [`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md).

- baseline_financials, baseline_plants, trade_transactions:

  Data frames to check; `NULL` reads them from `config$input_dir`
  (`baseline_plants` and `trade_transactions` only when
  `baseline_financials` is `NULL` too).

- tl3_typology, exchange_rates:

  Reference data replacing the package's
  [tl3_typology](https://amannj.github.io/OECDscaleup/reference/tl3_typology.md)
  and
  [exchange_rates](https://amannj.github.io/OECDscaleup/reference/exchange_rates.md),
  as in
  [`build_indicator_panel()`](https://amannj.github.io/OECDscaleup/reference/build_indicator_panel.md).
  `NULL` (the default) uses the tables set in
  [`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md),
  else the package's.

## Value

Invisibly, a data frame of class `scaleup_input_check` with one row per
check: `dataset`, `variable` (`""` for checks of a whole file),
`priority` (of the dictionary), `check`, `result` (`"error"`,
`"warning"`, `"note"` or `"ok"`) and `detail`. Printing it lists the
errors, warnings and notes.

## Details

The report holds counts, shares and years only, never firm records or
values, so it can be shared, e.g. with the OECD team.

With `baseline_financials = NULL` (the default) the files are read from
`config$input_dir`, as the pipelines read them:
`baseline_financials_<CTY>` and, where they exist,
`baseline_plants_<CTY>` and `trade_transactions_<CTY>`, each a `.dta` or
a `.csv` file with its schema (see
[`write_input_schema()`](https://amannj.github.io/OECDscaleup/reference/write_input_schema.md);
only the columns the checks need). A file in both formats, a CSV file
without a schema or with a column not in it, and values that do not fit
their type are errors. Otherwise the data frames given are checked, as
the pure functions
([`build_indicator_panel()`](https://amannj.github.io/OECDscaleup/reference/build_indicator_panel.md),
[`build_trade_indicator_panel()`](https://amannj.github.io/OECDscaleup/reference/build_trade_indicator_panel.md))
take them.

Checks:

- every variable of the dictionary: present, of the right type, not all
  missing; share missing; negative values of the variables the build
  sets to missing; values of the 0/1 indicators and of `trade_type`; the
  form of the country, region and product codes;

- `baseline_financials`: duplicate firm-years; sector codes (NACE
  divisions, groups within their division, section letters against the
  declared `nace_revision`, the sectors the analysis leaves out);
  `birth_year` after `year`; the monetary unit (turnover per employee,
  after `monetary_unit`); the reference data: the region codes against
  the TL3 typology of the declared `tl_classification` (and how many are
  found under TL2024 and TL2021), the years of a non-euro country
  against the exchange rates, and which tables are used (the package's,
  unless
  [`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md)
  or the arguments set others); ownership over time: whether
  `independent` and `foreign_owned` (from `uco`) ever change within a
  firm, and in which years. The breakdowns by ownership at t-3
  (`L3independent`, `L3foreign_owned`) need the owner of each year: a
  value that never changes is probably the owner at the date of the
  data, copied to every year (a warning), and changes bunched in one
  year point to a change of coding or source (a warning);

- `baseline_plants` and `trade_transactions`: firms not in
  `baseline_financials`; for trade, whether exports fit EUR thousand
  next to turnover (after `trade_monetary_unit`).

## Examples

``` r
cfg <- config_scaleup(country = "FRA", input_dir = tempdir(), output_dir = tempdir(),
                      nace_revision = "2")
bf <- data.frame(idf = 1:3, year = 2020, sector_1d = "C", sector_2d = 26, sector_3d = 262,
                 region_2d = "FR10", employment = c(10, 20, 30), turnover = c(1000, 2500, 4000),
                 birth_year = 2010)
check_inputs(cfg, bf)
#> Input check for FRA: 0 error(s), 0 warning(s), 28 note(s); 11 check(s) ok.
#> 
#> Notes:
#>   baseline_financials$age                      absent (nice-to-have, second order; package: optional).
#>   baseline_financials$exit                     absent (nice-to-have, second order; package: optional).
#>   baseline_financials$exit_acq                 absent (nice-to-have, first order; package: optional).
#>   baseline_financials$exit_close               absent (nice-to-have, first order; package: not used).
#>   baseline_financials$region_3d                absent (nice-to-have, first order; package: optional).
#>   baseline_financials$exp_revenues_goods       absent (nice-to-have, second order; package: not used).
#>   baseline_financials$exp_revenues_services    absent (nice-to-have, second order; package: not used).
#>   baseline_financials$labour_costs             absent (nice-to-have, first order; package: optional).
#>   baseline_financials$operating_costs          absent (nice-to-have, second order; package: not used).
#>   baseline_financials$services_costs           absent (nice-to-have, first order; package: not used).
#>   baseline_financials$depr_amort               absent (nice-to-have, first order; package: optional).
#>   baseline_financials$interest_costs           absent (nice-to-have, first order; package: optional).
#>   baseline_financials$intangible_fixed_assets  absent (nice-to-have, second order; package: not used).
#>   baseline_financials$tangible_fixed_assets    absent (nice-to-have, first order; package: optional).
#>   baseline_financials$fixed_assets             absent (nice-to-have, second order; package: not used).
#>   baseline_financials$current_assets           absent (nice-to-have, first order; package: optional).
#>   baseline_financials$total_assets             absent (nice-to-have, first order; package: optional).
#>   baseline_financials$loans                    absent (nice-to-have, first order; package: not used).
#>   baseline_financials$total_liabilities        absent (nice-to-have, first order; package: optional).
#>   baseline_financials$gross_profit             absent (nice-to-have, second order; package: not used).
#>   baseline_financials$profit_after_tax         absent (nice-to-have, second order; package: not used).
#>   baseline_financials$added_value              absent (nice-to-have, first order; package: optional).
#>   baseline_financials$cash_flow                absent (nice-to-have, second order; package: optional).
#>   baseline_financials$independent              absent (nice-to-have, first order; package: optional).
#>   baseline_financials$uco                      absent (nice-to-have, first order; package: optional).
#>   baseline_financials                          3 firm-years of 3 firms, years 2020 to 2020.
#>   baseline_financials                          0 of 3 (0.0 %) firm-years in sectors the analysis leaves out (agriculture, finance, public administration, households, extraterritorial).
#>   baseline_financials$turnover                 too few firm-years with 10-49 employees to check the monetary unit (monetary_unit = "EUR thousand" (the default for this country)).
```
