# Get started

## Installation

The package is not on CRAN. Install it from GitHub with `devtools`:

``` r

# install.packages("devtools")
devtools::install_github("amannj/OECDscaleup", build_vignettes = TRUE)
```

``` r

library(OECDscaleup)
```

## Workflow

Below we describe the complete workflow: what each step does, and the
function that does it.

| Step | What it does | Function |
|----|----|----|
| Preparation |  |  |
| **Input data** | The firm-level data, delivered by the partners of the project (national statistical institutes and other official bodies): `baseline_financials` and, if available, `baseline_plants`. In this article simulated data are used, for illustration only. | [`example_scaleup_data()`](https://amannj.github.io/OECDscaleup/reference/example_scaleup_data.md) (simulated data) |
| **1. Configuration** | Records the settings of a country’s data (country, NACE revision, TL classification, monetary unit) and passes them to every later step. | [`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md) |
| **2. Check the inputs** | Compares the input data with what the package expects. | [`check_inputs()`](https://amannj.github.io/OECDscaleup/reference/check_inputs.md) |
| **3. The indicator panel** | Cleans the data and derives every firm-level variable the tables use: the scaler flags, the pools of firms that could have scaled, and the breakdowns. | [`build_indicator_panel()`](https://amannj.github.io/OECDscaleup/reference/build_indicator_panel.md) |
| Baseline |  |  |
| **4. Characteristics of scalers** | Describes the scalers and the firms they are compared with. | [`compute_characteristics()`](https://amannj.github.io/OECDscaleup/reference/compute_characteristics.md) |
| **5. Before and after scaling** | Follows scalers over the three years before and after their growth. | [`compute_persistence()`](https://amannj.github.io/OECDscaleup/reference/compute_persistence.md) |
| **6. Contribution to job and turnover creation** | Measures how much of the jobs and turnover created come from scalers and other groups of firms. | [`compute_contribution()`](https://amannj.github.io/OECDscaleup/reference/compute_contribution.md) |
| **7. Predictors of scaling** | Relates scaling to where a firm stood in its sector three years earlier. | [`compute_predictors()`](https://amannj.github.io/OECDscaleup/reference/compute_predictors.md) |
| High-growth scalers |  |  |
| **8. Top scalers** | Describes the fastest-growing scalers. | [`compute_top_scalers()`](https://amannj.github.io/OECDscaleup/reference/compute_top_scalers.md) |
| **9. Scalers to mid-caps** | Follows scalers until they grow out of the SME category. | [`compute_midcap_crossings()`](https://amannj.github.io/OECDscaleup/reference/compute_midcap_crossings.md) |
| Confidentiality |  |  |
| **10. Confidentiality checks** | Explains the statistics in every table that decide which cells can be published. | [`dominance_share()`](https://amannj.github.io/OECDscaleup/reference/dominance_share.md) [`approx_median()`](https://amannj.github.io/OECDscaleup/reference/approx_median.md) |
| Trade extension (optional) |  |  |
| **Trade** | Adds firm-level trade in goods (`trade_transactions`): exporters, importers and exporting scalers. | [`build_trade_indicator_panel()`](https://amannj.github.io/OECDscaleup/reference/build_trade_indicator_panel.md) [`compute_trade_characteristics()`](https://amannj.github.io/OECDscaleup/reference/compute_trade_characteristics.md) |

Steps 3 to 9 are functions that take data frames and return data frames;
the tables they return are the output tables, written to CSV files when
the workflow runs from files (see [Running the workflow from
files](#running-the-workflow-from-files)). Every column of every output
table is described in [Output
tables](https://amannj.github.io/OECDscaleup/articles/output-tables.md),
and every input variable in [Baseline input
data](https://amannj.github.io/OECDscaleup/articles/input-data.md) and
[Trade input
data](https://amannj.github.io/OECDscaleup/articles/input-trade-data.md).

## Simulated workflow

This section runs the complete workflow on simulated data, for easy
reference. **The simulated data have no economic meaning.** The workflow
can be summarised in the figure below.

![The OECDscaleup workflow: input data and configuration, input checks,
the indicator panel, then the baseline tables, the high-growth scalers
and the optional trade extension, and finally the output tables with
their confidentiality statistics.](../reference/figures/workflow.svg)

### Simulated data

[`example_scaleup_data()`](https://amannj.github.io/OECDscaleup/reference/example_scaleup_data.md)
simulates the input data: a panel of firms with entries, exits,
high-growth episodes and a few firms that grow past 250 employees, plus
their plants and trade flows. The analysis covers the business economy
excluding agriculture, finance and insurance, public administration and
households; the simulated data include some agriculture and finance
firms, so
[`check_inputs()`](https://amannj.github.io/OECDscaleup/reference/check_inputs.md)
notes that they are left out.

``` r

ex <- example_scaleup_data(n_firms = 3000, years = 2010:2022, seed = 1)
sapply(ex, nrow)  # number of rows of each input file
#> baseline_financials     baseline_plants  trade_transactions 
#>               25182               34335               43198
head(ex$baseline_financials[, 1:8])
```

[TABLE]

- `baseline_financials` is the firm-level panel: one row per firm and
  year, with the firm identifier `idf`, the `year`, employment,
  turnover, the other financial variables, the sector and region codes
  and the ownership variables. Money is in EUR thousand.
- `baseline_plants` lists each firm’s plants (used for the multi-plant
  variable).
- `trade_transactions` lists each firm’s exports and imports of goods
  (used only in the trade extension).

### Conventions

These hold in every step and every output table:

- **The growth window.** A scaler is defined by its growth over three
  years. *t* is the year of a row, the end of that window, and *t*-3 its
  start. A prefix `L3` means the value at *t*-3 (`L3employment`), `L6`
  at *t*-6 and `F3` at *t*+3. Breakdowns are taken at *t*-3, before the
  growth, so that a firm’s group does not result from its growth.
- **Units.** Money is in EUR thousand, at current prices. Growth rates
  and shares are fractions from 0 to 1 (0.25 = 25 %).
- **Approximate medians.** A `median_` column is the mean of the five
  values in the middle of the distribution
  ([`approx_median()`](https://amannj.github.io/OECDscaleup/reference/approx_median.md)).
  A true median is the value of one firm and could reveal it; the mean
  of five values does not.

### 1. Configuration

[`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md)
creates the configuration, here called `cfg`. It records the settings of
the country’s data, and every later step takes it as its first argument.
Four settings have no default and must be given: `country` (the ISO3
country code, for example `"FRA"`, which names the files), `input_dir`
and `output_dir` (the folders of the input files and of the output
tables) and `nace_revision`. All other settings take defaults, described
below.

``` r

cfg <- config_scaleup(
  country = "FRA",
  input_dir = ".",
  output_dir = ".",
  nace_revision = "2"
)
cfg
#> <scaleup_config>
#>   country:             FRA 
#>   input_dir:           . 
#>   output_dir:          . 
#>   nace_revision:       Rev. 2 
#>   monetary_unit:       EUR thousand 
#>   tl_classification:   TL2024 
#>   analysis_years:      all 
#>   tl3_typology:        the package's 
#>   exchange_rates:      the package's 
#>   dominance:           FALSE
```

- **NACE revision.** `nace_revision` is the NACE revision of the sector
  codes ([Eurostat 2008](#ref-nace_rev2); [European Commission
  2023](#ref-nace_rev21)): `"2"` (NACE Rev. 2) or `"2.1"` (NACE
  Rev. 2.1, used for statistics from reference year 2025). A panel coded
  in NACE Rev. 2 up to some year and in NACE Rev. 2.1 after gives
  `nace_revision = "2"` and `nace_rev21_from`, the first year in NACE
  Rev. 2.1.

- **TL classification.** `tl_classification` is the OECD territorial
  (TL) classification of the region codes: `"TL2024"` (the default; NUTS
  2024 in EU countries) or `"TL2021"` (NUTS 2021). It selects the
  regional typology used for the urban/rural breakdown, the
  access-to-cities typology of TL3 regions ([Fadic et al.
  2019](#ref-fadic2019)). The package ships the OECD territorial
  correspondence table TL2024 of 20 November 2026, with its TL2024 and
  TL2021 regions ([OECD 2026](#ref-oecd_tl2024)).

- **Monetary unit.** `monetary_unit` is the monetary unit of the money
  variables of the baseline: `"EUR thousand"`, as the variable
  dictionary asks, or `"EUR"`, which the package divides by 1000. The
  trade extension has its own setting, `trade_monetary_unit`, for its
  new data; any further extension would add its own in the same way. In
  the non-euro countries (Canada, Denmark, Croatia, Hungary, Romania),
  the money variables are delivered in EUR thousand like everywhere
  else, and turnover is converted back to national currency with annual
  average exchange rates before growth is computed, so that growth rates
  do not move with the exchange rate. The package ships the exchange
  rates for 2008-2025 ([Eurostat 2026](#ref-eurostat_exr); for Croatia
  [European Central Bank 2023](#ref-ecb_exr) up to 2022 and the fixed
  conversion rate from 2023, when Croatia adopted the euro).

- **Reference tables.** `tl3_typology` and `exchange_rates` select the
  regional typology and the exchange rates. By default they are the
  package’s tables, above. A different table can be given, as a data
  frame or as the path of a `.dta` file or of a `.csv` file with a
  schema; it must have the columns of the package’s table
  ([`?tl3_typology`](https://amannj.github.io/OECDscaleup/reference/tl3_typology.md),
  [`?exchange_rates`](https://amannj.github.io/OECDscaleup/reference/exchange_rates.md)).
  For example, for Denmark with exchange rates of its own:

  ``` r

  cfg_dnk <- config_scaleup(
    country = "DNK", input_dir = "path/to/input", output_dir = "path/to/output",
    nace_revision = "2",
    exchange_rates = "path/to/my_exchange_rates.csv"  # columns year, country (ISO3), rate
  )
  ```

- **Analysis years.** `analysis_years` sets the reference years *t* of
  the tables that follow firms over time (before and after scaling,
  contribution, predictor regressions), which need data from years
  before and after *t*. A scaler in year *t* grew over *t*-3 to *t*, so
  *t*-3 must be in the data; following it up also needs *t*+3. `"all"`
  (the default): every year the panel allows. `"fixed"`: transitions
  2014-2016, evolutions 2017, contribution 2014, 2017 and 2019-2021,
  regressions 2014, 2017 and 2020, where the data allow. Or a vector of
  years. For panels that run past 2021, `"all"` is preferred, as
  otherwise the most recent years are not evaluated.
  [`table_years()`](https://amannj.github.io/OECDscaleup/reference/table_years.md)
  shows which years a panel gives (see step 5).

- **Confidentiality statistics.** `dominance = TRUE` adds the dominance
  statistics to every table, for the variables in `dominance_vars` and
  the `dominance_n` largest firms (step 10).

**The settings must describe the data correctly.** They decide how firms
are assigned to sectors and regions and how money is read, so a wrong
setting changes the scaler statistics without any error. That is why the
next step checks the data against them.

### 2. Check the inputs

[`check_inputs()`](https://amannj.github.io/OECDscaleup/reference/check_inputs.md)
compares the data with the variable dictionary (the dataset
`variable_dictionary`, described in [Baseline input
data](https://amannj.github.io/OECDscaleup/articles/input-data.md)). Its
report holds counts and shares only, so it can be shared with the OECD.

``` r

chk <- check_inputs(cfg, ex$baseline_financials, ex$baseline_plants, ex$trade_transactions)
```

Show the report of check_inputs()

Full-width view

    #> Input check for FRA: 0 error(s), 2 warning(s), 25 note(s); 31 check(s) ok.
    #> 
    #> Warnings:
    #>   baseline_financials$independent  independent never changes within a firm (2,934 firms with a value in two or more years): probably the owner at the date of the data, copied to every year. The breakdowns by ownership at t-3 (L3independent) then show ownership at that date, not at t-3: a firm bought after it grew counts as part of a group before it grew.
    #>   baseline_financials$uco          foreign_owned (from uco) never changes within a firm (2,926 firms with a value in two or more years): probably the owner at the date of the data, copied to every year. The breakdowns by ownership at t-3 (L3foreign_owned) then show ownership at that date, not at t-3: a firm bought after it grew counts as foreign-owned before it grew.
    #> 
    #> Notes:
    #>   baseline_financials$age                      absent (nice-to-have, second order; package: optional).
    #>   baseline_financials$exit                     absent (nice-to-have, second order; package: optional).
    #>   baseline_financials$exit_close               absent (nice-to-have, first order; package: not used).
    #>   baseline_financials$exp_revenues_goods       absent (nice-to-have, second order; package: not used).
    #>   baseline_financials$exp_revenues_services    absent (nice-to-have, second order; package: not used).
    #>   baseline_financials$labour_costs             missing in 1,250 of 25,182 (5.0 %) rows.
    #>   baseline_financials$operating_costs          absent (nice-to-have, second order; package: not used).
    #>   baseline_financials$services_costs           absent (nice-to-have, first order; package: not used).
    #>   baseline_financials$depr_amort               missing in 1,312 of 25,182 (5.2 %) rows.
    #>   baseline_financials$intangible_fixed_assets  absent (nice-to-have, second order; package: not used).
    #>   baseline_financials$tangible_fixed_assets    missing in 1,301 of 25,182 (5.2 %) rows.
    #>   baseline_financials$fixed_assets             absent (nice-to-have, second order; package: not used).
    #>   baseline_financials$total_assets             missing in 1,287 of 25,182 (5.1 %) rows.
    #>   baseline_financials$loans                    absent (nice-to-have, first order; package: not used).
    #>   baseline_financials$gross_profit             absent (nice-to-have, second order; package: not used).
    #>   baseline_financials$profit_after_tax         absent (nice-to-have, second order; package: not used).
    #>   baseline_financials$added_value              missing in 1,268 of 25,182 (5.0 %) rows.
    #>   baseline_financials$cash_flow                missing in 1,300 of 25,182 (5.2 %) rows.
    #>   baseline_financials$uco                      missing in 459 of 25,182 (1.8 %) rows.
    #>   baseline_financials                          25,182 firm-years of 3,000 firms, years 2010 to 2022.
    #>   baseline_financials                          569 of 25,182 (2.3 %) firm-years in sectors the analysis leaves out (agriculture, finance, public administration, households, extraterritorial).
    #>   baseline_financials$region_3d                region codes found in TL2024: 25,182 of 25,182 (100.0 %); in TL2021: 25,182 of 25,182 (100.0 %).
    #>   baseline_plants$p_region_2d                  absent (nice-to-have, second order; package: not used).
    #>   baseline_plants$p_region_3d                  absent (nice-to-have, second order; package: not used).
    #>   baseline_plants$hq                           absent (nice-to-have, second order; package: not used).

The report starts with the number of findings, then lists them. Each
finding has one of three levels:

- **error**: the build would stop or give wrong results, for example a
  required variable is missing or the sector codes do not fit the
  declared NACE revision. Fix the data or the configuration first.
- **warning**: the build runs, but some results will be wrong or
  incomplete, for example values that will be dropped. Read each warning
  and decide whether to fix the data.
- **note**: what the build will do to the data, for example the firms
  left out of the analysis or the optional variables that are missing
  (the outputs that need them stay empty).

There are no errors here. The two warnings concern ownership: the
example draws `independent` and `uco` (the ultimate country of
ownership) once per firm, so they never change over time. Real data can
look like this when the data hold only the current owner, copied to
every year. The tables that break results down by ownership three years
earlier then show ownership at the date of the data instead, so a firm
bought after it grew shows as group-owned before it grew. In that case,
check whether data on the owner in each year can be provided (see
[Baseline input data: general
rules](https://amannj.github.io/OECDscaleup/articles/input-data.html#general-rules)).

### 3. The indicator panel

[`build_indicator_panel()`](https://amannj.github.io/OECDscaleup/reference/build_indicator_panel.md)
cleans the panel and derives every variable the tables use. Its result,
here called `indicators`, is again a panel with one row per firm and
year. It gives the later steps three kinds of variables:

- the **scaler flags**, which mark the scalers;
- the **pools**, which mark the firms that could have scaled;
- the **breakdowns**, which describe each firm at the start of its
  growth window, among them the **ownership breakdowns**.

``` r

indicators <- build_indicator_panel(cfg, ex$baseline_financials, ex$baseline_plants)
dim(indicators)  # firm-years (rows) and variables (columns)
#> [1] 24613    98
range(indicators$year)
#> [1] 2010 2022
```

#### Scaler flags

A scaler is a firm that grew fast over three years. The package first
computes each firm’s average annual growth rate from *t*-3 to *t*, for
employment and for turnover:

\\g_t = \left(\frac{x_t}{x\_{t-3}}\right)^{1/3} - 1 .\\

Based on these growth rates, each firm is then tested against the scaler
conditions: at least 10 employees at *t*-3, the value known at *t*-3 and
at *t*, and an average annual growth rate above 20 % (or 10 %), the
OECD-Eurostat definition of a high-growth enterprise ([Eurostat and OECD
2007](#ref-eurostat_oecd2007)). The result of the test is the **flag
variable** in the row of year *t*: 1 if the firm is a scaler, 0 if it is
not, and missing if the growth cannot be computed (the firm or its value
is missing in *t* or in *t*-3). The high-growth scalers of steps 8 and 9
are evaluated on these same growth rates and flags.

![A time line from t-6 to t+3. A firm is a scaler in year t when it grew
fast over the growth window from t-3 to t. The breakdowns describe the
firm at t-3. Before and after scaling look at t-6 to t-3 and at t to
t+3.](../reference/figures/growth-window.svg)

| Flag | Definition |
|----|----|
| `HGE20` | **Employment scalers**: firms with at least 10 employees at *t*-3 whose employment grew by more than 20 % a year on average, from *t*-3 to *t*. |
| `HGT20` | **Turnover scalers**: firms with at least 10 employees at *t*-3 whose turnover grew by more than 20 % a year on average, from *t*-3 to *t* (in national currency in non-euro countries). |
| `HGB20` | **Employment and turnover scalers**: firms with at least 10 employees at *t*-3 whose employment and whose turnover both grew by more than 20 % a year on average (`HGE20` and `HGT20`). |
| `HGET20` | **Employment or turnover scalers**: firms with at least 10 employees at *t*-3 whose employment or whose turnover grew by more than 20 % a year on average (`HGE20` or `HGT20`). |
| `HGE10`, `HGT10`, `HGB10`, `HGET10` | **10 % scalers**: the same with growth of more than 10 % a year. |
| `MHGE20`, `MHGT20` | **Micro scalers**: firms with more than 0 and fewer than 10 employees at *t*-3 whose employment (turnover) grew by more than 20 % a year on average. |

#### Pools

A firm with fewer than 10 employees at *t*-3 gets 0 in `HGE20`, although
it could not have been a scaler: the 10-employee threshold keeps out
very small firms that grow fast from a low base (one to three employees
is +44 % a year). A share of scalers is therefore computed within **the
pool**, the firms that could have scaled, marked by the pool variables:

- `HGE_pool` is 1 when employment is known at *t*-3 and at *t* and the
  firm had at least 10 employees at *t*-3; 0 when both values are known
  but the firm had fewer than 10 employees at *t*-3; missing when
  employment at *t* or at *t*-3 is missing.
- `HGT_pool` is 1 when turnover is known at *t*-3 and at *t* and the
  firm had at least 10 employees at *t*-3; 0 when both turnover values
  are known but the firm had fewer than 10 employees at *t*-3 or its
  employment at *t*-3 is unknown; missing when turnover at *t* or at
  *t*-3 is missing.
- `HGET_pool` is 1 when the firm is in either pool.

The firms of the pool that are not scalers are **the non-scalers**, the
comparison group of the tables (samples `<scaler>_nonscaler`, for
example `HGE20_nonscaler`).

The share of employment scalers in the pool, by year (in %):

``` r

pool <- subset(indicators, HGE_pool %in% 1)
round(100 * tapply(pool$HGE20, pool$year, mean), 1)
#> 2013 2014 2015 2016 2017 2018 2019 2020 2021 2022 
#>  2.3  4.3  4.1  3.7  3.6  3.7  4.7  4.8  4.5  4.4
```

The first three years have no value: growth from *t*-3 to *t* needs
three earlier years of data. The same for turnover scalers, in the
turnover pool:

![Line chart of the share of employment scalers and of turnover scalers
in their pool, by year from 2013 to 2022, in the simulated
data.](OECDscaleup_files/figure-html/unnamed-chunk-12-1.png)

#### Breakdowns

The tables break results down by the firm’s situation at the start of
the growth window. The variables start with `L3`, for “lagged three
years”: `L3size_cat` is the size class at *t*-3, in the row of year *t*.

| Breakdown | Classes |
|----|----|
| `L3size_cat` | Size class by employment at *t*-3: 0-9, 10-19, 20-49, 50-99, 100-249, 250 and more employees. |
| `L3age_cat` | Age class at *t*-3: young (0-5 years), medium-age (6-10), mature (11 and more). |
| `L3tech_grad` | Sector group at *t*-3, from the NACE division: medium-high tech manufacturing, medium-low tech manufacturing and extractive industries, advanced services, other tradable services, education, social and health, construction, other non-tradable services. |
| `L3region_2d` | TL2 region at *t*-3 (the NUTS 2 region in EU countries). |
| `L3typology_UR` | Urban/rural type of the TL3 region at *t*-3 (OECD access-to-cities typology): large metropolitan, metropolitan, near a metropolitan area, with or near a small-medium city, remote. |
| `L3multiplant` | More than one plant at *t*-3, or not. |
| `L3independent` | Independent firm or affiliate of a business group at *t*-3 (an ownership breakdown). |
| `L3foreign_owned` | Foreign-owned at *t*-3 (ultimate country of ownership, `uco`, other than the country of the data) or not (an ownership breakdown). |

Some tables add finer breakdowns (industry, region by sector group,
small firms by age); [Output tables:
codes](https://amannj.github.io/OECDscaleup/articles/output-tables.html#codes)
lists them all.

##### Ownership breakdowns

`L3independent` and `L3foreign_owned` show ownership at *t*-3 only when
the data record the owner of each year. When
[`check_inputs()`](https://amannj.github.io/OECDscaleup/reference/check_inputs.md)
warns that ownership never changes, or changes mostly in one year, read
them as ownership at the date of the data, or as not comparable across
that year. This applies to every table that uses them.

### 4. Baseline: characteristics of scalers

[`compute_characteristics()`](https://amannj.github.io/OECDscaleup/reference/compute_characteristics.md)
describes the scalers and the firms they are compared with, by year and
breakdown.

``` r

characteristics <- compute_characteristics(cfg, indicators)
head(characteristics[, 1:8])
```

[TABLE]

``` r

ncol(characteristics)  # number of columns
#> [1] 45
```

#### Samples

- `HGE20` (and every other flag of step 3): the scalers of that
  definition, with 10 to 249 employees at *t*-3;
- `HGE20_nonscaler`: the non-scalers of the pool, the comparison group;
- `first_HGET20`: the firms in their first year as a scaler;
- `micro` and `non_micro_sme`: firms with fewer than 10, and with 10 to
  249, employees at *t*-3.

#### Cells and columns

A cell of the table is characterised by a combination of `sample` (the
group of firms), `year` (*t*, the end of the growth window), `category`
and `group`. `category` breaks the sample down as follows, and `group`
holds the class within the breakdown (for example `size 10-19`):

- `L3size_cat`, `L3age_cat`, `L3tech_grad`, `L3region_2d`,
  `L3typology_UR`, `L3multiplant`, `L3independent`, `L3foreign_owned`
  and the finer breakdowns (see [Breakdowns](#breakdowns));
- `ALL`: all firms of the sample together, without a breakdown.

The general variables are `year`, `sample`, `category`, `group` and
`firm_count` (the number of firms in the cell). The firm metrics come in
families:

- `median_L3employment`: the approximate median of employment at *t*-3;
  every `median_L3...` column is a median at *t*-3, the start of the
  growth window;
- `median_employment`: the same at *t*;
- `median_employment_growth3y`: the median of growth from *t*-3 to *t*,
  and `median_employment_futgrowth` of growth from *t* to *t*+1 (what
  happens after);
- `mean_...`: means of the growth rates;
- `share_...` and `share_L3...`: shares of firms at *t* and at *t*-3,
  for example `share_L3young` (firms 0 to 5 years old at *t*-3) and
  `share_acquisition` (firms whose growth came from buying other firms).

The ownership shares and breakdowns follow the [ownership
note](#ownership-breakdowns).

#### Example

The scalers compared with the non-scalers of their pool in 2019, all
firms:

``` r

subset(characteristics,
       year == 2019 & category == "ALL" & sample %in% c("HGE20", "HGE20_nonscaler"),
       select = c(sample, firm_count, median_L3employment, median_employment,
                  median_employment_growth3y, share_L3young))
```

[TABLE]

### 5. Baseline: before and after scaling

[`compute_persistence()`](https://amannj.github.io/OECDscaleup/reference/compute_persistence.md)
follows scalers over time. A **cohort of year *t*** is the firms that
became scalers for the first time in year *t*. The function returns
three tables:

``` r

persistence <- compute_persistence(cfg, indicators)
names(persistence)
#> [1] "transitions"         "evolutions"          "evolutions_by_entry"
```

- **`transitions`**: each cohort, classified by what happened to its
  firms in the three years after, *t* to *t*+3.
- **`evolutions`**: the firms that are scalers in year *t*, classified
  by how they grew in the three years before their growth window (*t*-6
  to *t*-3, the column `lead`) and in the three years after (*t* to
  *t*+3, `follow`).
- **`evolutions_by_entry`**: the same scalers, split into entrants (born
  after *t*-6), incumbents (in the data from *t*-6 to *t*+3) and exiting
  firms (gone before *t*+3).

#### Which years

The tables need data on both sides of *t*: transitions the years *t*-3
to *t*+3, evolutions *t*-6 to *t*+3. With data for 2010-2022, that
gives:

``` r

table_years(cfg, 2010, 2022, "transitions")
#> [1] 2013 2014 2015 2016 2017 2018 2019
table_years(cfg, 2010, 2022, "evolutions")
#> [1] 2016 2017 2018 2019
```

#### Classes

`follow` classifies the variable that made the firm a scaler (employment
for `HGE20`), `follow_other` the other one (turnover for `HGE20`):

| Class | Meaning |
|----|----|
| `HG again` | A scaler of the same definition again at *t*+3 (for `follow_other`: of the other variable’s definition). |
| `Growing` | Grew by more than 10 % from *t* to *t*+3, without high growth. |
| `Stable` | Changed by between -10 % and +10 % from *t* to *t*+3. |
| `Partial reversal` | Fell by more than 10 % from *t* to *t*+3, but stayed above its level at *t*-3. |
| `Full reversal` | Fell back to or below its level at *t*-3, the start of the growth window. |
| `Shrinking` | Fell by more than 10 % (for `follow_other`, `lead` and `lead_other`, which have no reversal classes). |
| `Acquisition` | The firm exited by being acquired in *t* to *t*+2 (needs the input variable `exit_acq`). |
| `Missing info` | Growth unknown, for example because the firm left the data or a value is missing. |

`lead` uses `HG` (already high growth from *t*-6 to *t*-3), `Growing`,
`Stable`, `Shrinking`, `Missing info`, and `Entry` (born after *t*-6, so
it has no growth before). In `evolutions`, cells with five scalers or
fewer are merged into one row per group, with every class `Aggregated`.

#### Cells and columns

A cell is characterised by `year` (the cohort year *t*), `scaler` (the
scaler definition), the class columns, `category` and `group`. The
columns `L3employment`, `employment` and `F3employment` hold the sum of
the scalers’ employment at *t*-3, *t* and *t*+3 (`L6...` at *t*-6 in the
evolutions; the same for turnover), and `firm_count` the number of
scalers. `mean_years_growing` is the mean number of years in which the
scalers’ variable grew by more than 10 % on the year before.

#### Example

What happened after scaling to the employment scalers of the 2014
cohort:

``` r

subset(persistence$transitions,
       scaler == "HGE20" & category == "ALL" & year == 2014 & !is.na(follow),
       select = c(year, follow, firm_count, employment, F3employment))
```

[TABLE]

### 6. Baseline: contribution to job and turnover creation

[`compute_contribution()`](https://amannj.github.io/OECDscaleup/reference/compute_contribution.md)
splits the change in employment and turnover from *t*-3 to *t* into
**creation** (the firms that grew) and **destruction** (the firms that
shrank or did not change), for several groups of firms, in every year
*t* with data at *t*-3. It returns two tables, `contribution` and
`contribution_totals`:

``` r

contribution <- compute_contribution(cfg, indicators)
names(contribution)
#> [1] "contribution"        "contribution_totals"
table_years(cfg, 2010, 2022, "contribution")
#>  [1] 2013 2014 2015 2016 2017 2018 2019 2020 2021 2022
```

#### Samples

Size and scaler status are taken at *t*-3:

| Sample | Firms |
|----|----|
| `ALL` | All firms in the data at *t*-3 or at *t*. |
| `micro` | Fewer than 10 employees at *t*-3. |
| `non_micro_sme` | 10 to 249 employees at *t*-3. |
| `HGE20`, `HGT20`, `HGET20` (and the 10 % versions) | The scalers of the definition, with 10 to 249 employees at *t*-3. |
| `HGE20_nonscaler`, `HGT20_nonscaler`, `HGET20_nonscaler` (and the 10 % versions) | The non-scalers of the pool, with 10 to 249 employees at *t*-3. |
| `entrants` | Firms that entered the market in *t*-2, *t*-1 or *t*. |
| `exiting` | Firms that left the data in *t*-2, *t*-1 or *t*. |

![Diagram of the contribution samples by employment at t-3. ALL covers
every firm. micro covers fewer than 10 employees, non_micro_sme 10 to
249. HGE20 and HGE20_nonscaler both lie within 10 to 249. entrants were
not in the data at t-3; exiting firms left the data at any
size.](../reference/figures/contribution-samples.svg)

**The samples overlap and do not add up to `ALL`.** `HGE20` and
`HGE20_nonscaler` together are the pool with 10 to 249 employees at
*t*-3: firms with fewer than 10 or with 250 or more employees are in
neither. A scaler is also in `non_micro_sme`, and entrants and exiting
firms are in `ALL`. Compare each sample with `ALL`, not with the sum of
the samples.

#### Cells and columns

In `contribution`, a cell is characterised by `sample`, `year`,
`category`, `group`, `direction` (creation or destruction) and
`variable` (employment or turnover). For the firms *i* of the cell, with
*x* employment or turnover:

- `firm_count`: the number of firms of the sample with a change in that
  direction;
- `sum_S3`: the sum of their changes, positive for creation and negative
  for destruction, \\\sum_i \left(x\_{i,t} - x\_{i,t-3}\right)\\. An
  entrant counts with its whole value at *t*, a firm that left with
  minus its value at *t*-3;
- `sum_L3`: the sum of their values at *t*-3, \\\sum_i x\_{i,t-3}\\.

`contribution_totals` gives, per sample, the number of firms and
`sum_L3` without the split into creation and destruction: the size of
each sample at the start of the window.

#### Example

The share of the jobs created from 2016 to 2019 by each sample (`sum_S3`
over the creation of all firms):

``` r

jobs <- subset(contribution$contribution,
               year == 2019 & category == "ALL" & direction == "creation" & variable == "employment",
               select = c(sample, firm_count, sum_S3))
jobs$share_of_creation <- jobs$sum_S3 / jobs$sum_S3[jobs$sample == "ALL"]
subset(jobs, sample %in% c("ALL", "HGE20", "HGE20_nonscaler", "micro", "entrants"))
```

[TABLE]

### 7. Baseline: predictors of scaling

[`compute_predictors()`](https://amannj.github.io/OECDscaleup/reference/compute_predictors.md)
asks which firms become scalers, from where they stood in their sector
three years earlier. It needs the input variables `added_value`,
`tangible_fixed_assets` and `labour_costs`, and returns two tables,
`predictor_types` and `predictor_regressions`:

``` r

predictors <- compute_predictors(cfg, indicators)
names(predictors)
#> [1] "predictor_types"       "predictor_regressions"
```

#### Types

`predictor_types` classifies the scalers into types, by comparing each
firm at *t*-3 with the other firms of its NACE division (two-digit
sector) in the same year. The types describe the firm; the sector only
defines the comparison group.

| Type | The scaler at *t*-3 … |
|----|----|
| `Strategic (productivity)` | is in the top quartile (top 25 %) of its division and year for multi-factor productivity (MFP), and not for the other two. |
| `Strategic (capital)` | is in the top quartile for capital intensity (tangible fixed assets over turnover) only. |
| `Strategic (labour)` | is in the top quartile for the average wage only. |
| `Strategic (mixed)` | is in the top quartile for more than one of the three. |
| `Transformational` | is in none of the top quartiles, but its MFP or its gross profit (value added minus labour costs) grew from *t*-3 to *t*. |
| `Expansionist` | is in none of the top quartiles, and neither its MFP nor its gross profit grew. |
| `Missing info` | has a quartile or the MFP growth unknown, and none of its known quartiles is the top one. |
| `<50 year-sector N` | is in a division and year with fewer than 50 firms with the value, too few to form quartiles. |

The quartiles use the percentile definition of Hyndman and Fan
([1996](#ref-hyndman1996)) (type 2).

#### Regressions

`predictor_regressions` holds regressions of being a scaler in *t* on
these positions at *t*-3. They are **linear probability models**:
ordinary least squares of a 0/1 variable, with standard errors robust to
heteroskedasticity. A coefficient is therefore directly a change in the
probability of being a scaler (0.02 = 2 percentage points); there are no
log odds to convert. The estimation sample is the pool with 10 to 249
employees at *t*-3.

- `model` 1: MFP at *t*-3 in the top quartile of the division and year
  (`L3q4_MFP_d`); model 2: MFP growth from *t*-3 to *t* in the top
  quartile (`q4_MFP_gr_d`); model 3: the average wage and capital
  intensity at *t*-3 in the top quartile (`L3q4_avg_wage_d`,
  `L3q4_phys_assets_d`);
- `controls` = yes adds the age class, size class and region at *t*-3,
  as terms `<control>_<level>` (for example `L3age_cat_6`); the base
  level of each control is flagged in `base`, a term left out of the
  estimation in `omitted`;
- `sample`: all firms (`ALL`), young firms (`young`), small firms
  (`small`, fewer than 50 employees), or one sector group; `depvar`: the
  scaler definition.

Regressions are estimated for every year *t* with data at *t*-3.

#### Cells and columns

In `predictor_types`, a cell is characterised by `year`, `scaler` (the
scaler definition; `first_` marks a firm’s first year as a scaler),
`scaler_type`, `category` and `group`; `firm_count` is the number of
scalers of the type, `share` their share among the classified scalers
(from 0 to 1; empty for `Missing info` and `<50 year-sector N`), and the
`median_...` and `mean_...` columns describe their size and growth. In
`predictor_regressions`, a row is one term of one regression: `b`
(coefficient), `se` (standard error), `t`, `pval`, `lb95` and `ub95`
(the 95 % confidence interval), `obs` (number of firms) and
`mean_depvar` (the share of scalers in the estimation).

#### Example

The employment scalers of 2019 by type:

``` r

subset(predictors$predictor_types,
       year == 2019 & category == "ALL" & scaler == "HGE20",
       select = c(year, scaler, scaler_type, firm_count, share))
```

[TABLE]

The coefficients of the top-quartile terms at *t*-3, for the employment
scalers of 2017:

``` r

subset(predictors$predictor_regressions,
       year == 2017 & sample == "ALL" & depvar == "HGE20" & grepl("^L3q4", indepvar),
       select = c(year, model, controls, indepvar, b, se, obs, mean_depvar))
```

[TABLE]

Every coefficient of every model is in the table, the controls included
(their codes are listed in [Output
tables](https://amannj.github.io/OECDscaleup/articles/output-tables.html#codes)).

### 8. High-growth scalers: top scalers

[`compute_top_scalers()`](https://amannj.github.io/OECDscaleup/reference/compute_top_scalers.md)
looks at the fastest-growing scalers.

#### Samples

Each year, all employment scalers (`HGE20`) of the country with 10 to
249 employees at *t*-3 whose growth was not driven by an acquisition are
ranked; the same, separately, for the turnover scalers (`HGT20`). The
ranking is national and per year. The breakdowns then describe where the
top scalers are; they are not re-ranked within each group.

Scalers are ranked on three indices of growth from *t*-3 to *t*, with
*x* employment or turnover:

- `rel`, relative growth, which favours small firms:
  \\\dfrac{x_t}{x\_{t-3}} - 1\\;
- `abs`, absolute growth, which favours large firms: \\x_t - x\_{t-3}\\;
- `bs`, the Birch-Schreyer index, a mix of the two ([Schreyer
  2000](#ref-schreyer2000)): \\\left(x_t - x\_{t-3}\right)
  \dfrac{x_t}{x\_{t-3}}\\.

Ties on one index are broken by the other two; firms still tied share a
rank, so all firms tied at a cut-off are kept. The cut-offs are the top
50 firms (`top50`) and the top 1, 5, 10 and 25 % of the ranked scalers
(`p1`, `p5`, `p10`, `p25`). The sample names combine them,
`<scaler>_<index>_<cut-off>`: `HGE20_abs_p10` is the 10 % of employment
scalers with the largest absolute growth. `HGE20_ranked` is the whole
ranked set, the base of the cut-offs.

#### Cells and columns

The cells and columns are those of step 4, plus `n_ranked` (scalers
ranked that year), `rank_cutoff` (the last rank kept) and
`share_creation_employment` and `share_creation_turnover`: the share of
the jobs (turnover) created by all firms of the year and group that the
row’s firms created. `joint_growth = TRUE` ranks only the scalers whose
other variable also grew (turnover for employment scalers); running from
files writes both.

#### Example

``` r

top <- compute_top_scalers(cfg, indicators)
subset(top,
       year == 2019 & category == "ALL" &
         sample %in% c("HGE20_ranked", "HGE20_abs_p25", "HGE20_abs_p10"),
       select = c(sample, n_ranked, rank_cutoff, firm_count, median_L3employment,
                  median_employment, share_creation_employment))
```

[TABLE]

The ownership breakdowns follow the [ownership
note](#ownership-breakdowns).

### 9. High-growth scalers: scalers to mid-caps

[`compute_midcap_crossings()`](https://amannj.github.io/OECDscaleup/reference/compute_midcap_crossings.md)
follows firms until they grow out of the SME category. Three definitions
of the step out are reported side by side:

| Definition | Mid-cap | Large |
|----|----|----|
| `employment_250` | 250 or more employees. Needs no financial data. | 3,000 or more employees, the upper end of mid-caps in European Investment Bank and European Policy Centre ([2024](#ref-eib2024)). |
| `sme_exit` | Leaving the EU SME category ([European Commission 2003](#ref-sme2003)): 250 or more employees, or turnover above EUR 50 m and balance sheet (total assets) above EUR 43 m. | 3,000 or more employees. |
| `small_midcap` | EU small mid-cap ([European Commission 2025](#ref-smc2025)): above the SME ceilings, with fewer than 750 employees and turnover of at most EUR 150 m or a balance sheet of at most EUR 129 m. | Above those ceilings. |

Money thresholds are nominal; the data are firm-level, while the legal
definitions add up linked enterprises.

#### Samples

Three groups are followed, each from the start of its growth window: the
scalers (`HGE20`, `HGT20`) from *t*-3 of their first year as a scaler,
the non-scalers of their pool (from *t*-3 of their first year in the
pool), and the top scalers of step 8. A firm enters the **risk set** at
*t*-3 if it is an SME then (10 to 249 employees and within the SME
ceilings); firms already above, or whose status cannot be decided, are
counted but not followed.

#### Crossings

A **crossing** is the first year in which the firm is above SME status
and is so again in the next year (two consecutive years, so that a
one-year spike does not count). A crossing straight past the mid-cap
band counts as “to large”. A firm that leaves the data before crossing
has **exited**: a competing outcome, since it can no longer cross. A
firm still followed when the data end is **censored**. **Nothing is
imputed:** a year in which the available values cannot decide the status
(for example turnover above EUR 50 m, fewer than 250 employees, no
balance sheet) has a missing status, and a crossing can neither start
nor be confirmed in it.

#### Cells and columns

The function returns five tables:

``` r

midcaps <- compute_midcap_crossings(cfg, indicators)
names(midcaps)
#> [1] "midcap_incidence" "midcap_entry"     "midcap_by_year"   "midcap_coverage"  "midcap_hazard"
```

- `midcap_incidence`: by `step` (years since entry at *t*-3: step 1 is
  *t*-2, step 3 is *t*, step 4 is *t*+1), the firms at risk, crossings,
  exits and censored firms, and the **cumulative incidence**: `cif_mid`
  is the share of the entering firms that have crossed into mid-cap
  status by that step, counting exits as a competing outcome (the
  Aalen-Johansen estimator, Aalen and Johansen
  ([1978](#ref-aalen1978))); `cif_large` and `cif_exit` the same for “to
  large” and for exits. Read `cif_mid` at step 5 as “a share `cif_mid`
  of the firms crossed within five years of the start of their growth
  window”;
- `midcap_entry`: the firms entering the risk set and those not
  followed, by reason;
- `midcap_by_year`: the same events by calendar year, with the followed
  firms whose status is missing;
- `midcap_coverage`: per year, the firms with 100 or more employees and
  how many of them have both turnover and total assets, the data the
  first two definitions need near the thresholds;
- `midcap_hazard`: a **logit** model of crossing in a year, on the
  scalers and the non-scalers of their pool together (sample
  `<scaler>_vs_nonscaler`). `scaler` = 1 marks the scalers. With *b* the
  coefficient, `odds_ratio` is \\e^{b}\\, the factor by which the odds
  of crossing change; `ame_scaler` is the average marginal effect, the
  change in the yearly probability of crossing when `scaler` goes from 0
  to 1. The model is estimated over two windows: `from_t-3`, every year
  from entry, and `after_window`, only the years after the growth window
  (from *t*+1) of the firms that had not crossed by *t*, so that the
  scaler effect is net of the growth that makes a firm a scaler.

#### Example

The cumulative incidence of reaching 250 employees, five years after the
start of the growth window (step 5), for the employment scalers and the
non-scalers of their pool:

``` r

subset(midcaps$midcap_incidence,
       definition == "employment_250" & category == "ALL" & step == 5 &
         sample %in% c("HGE20", "HGE20_nonscaler"),
       select = c(sample, step, at_risk, cif_mid, cif_exit))
```

[TABLE]

The same over all steps:

![Step chart of the cumulative share of firms that reached 250
employees, by years since the start of the growth window, for the
employment scalers and for the non-scalers of their pool, in the
simulated data.](OECDscaleup_files/figure-html/unnamed-chunk-27-1.png)

The scaler term of the hazard model, for each scaler definition and
window:

``` r

subset(midcaps$midcap_hazard,
       term == "scaler" & definition == "employment_250",
       select = c(sample, window, odds_ratio, ame_scaler, pval, firm_count, events))
```

[TABLE]

Every variant (definitions, windows, top-scaler samples) is written, so
the choice among them is left to the analysis. The `L3independent`
breakdown follows the [ownership note](#ownership-breakdowns).

### 10. Confidentiality checks

Before the tables leave the national statistical institute, it decides
which cells can be published. The package gives it two kinds of
statistics:

- **Approximate medians** (see [Conventions](#conventions)): no median
  in any table is the value of a single firm.
- **Dominance statistics**: with `dominance = TRUE` in the
  configuration, every table gets `dom_<var>` columns, one per variable
  in `dominance_vars` (by default employment and turnover). They support
  the **(n, k) dominance rule** of statistical disclosure control
  ([Hundepool et al. 2012](#ref-hundepool2012)): a cell is sensitive
  when its *n* largest firms hold more than *k* % of its total, since
  the total then reveals roughly what those firms report.
  `dom_employment` is the share of the cell’s employment held by its
  `dominance_n` largest firms (*n* = 2 by default). It has nothing to do
  with market dominance.

[`dominance_share()`](https://amannj.github.io/OECDscaleup/reference/dominance_share.md)
computes the statistic for one cell, here the employment of the 2019
employment scalers:

``` r

emp_2019 <- indicators$employment[indicators$year == 2019 & indicators$HGE20 %in% 1]
dominance_share(emp_2019, n = 2)  # share held by the 2 largest firms
#> [1] 0.198669
```

**Cells are not suppressed automatically.** Which cells to suppress,
with which *n* and *k*, is the decision of the national statistical
institute; the package reports the statistics needed for it.

### Trade extension (optional)

The trade extension adds firm-level trade in goods. Its input is the
transaction-level file `trade_transactions_<CTY>` (see [Trade input
data](https://amannj.github.io/OECDscaleup/articles/input-trade-data.md)):
one row per firm, year, flow (export or import), partner country and
product. The package sums it per firm and year and merges it onto the
panel, giving the exporter and importer status, export values, the
number of exported products and of destination countries.

``` r

trade_indicators <- build_trade_indicator_panel(
  cfg, ex$baseline_financials, ex$trade_transactions, ex$baseline_plants
)
exporters <- with(trade_indicators, tapply(exporter, year, mean, na.rm = TRUE))
round(100 * exporters, 1)  # share of exporters by year, in %
#> 2010 2011 2012 2013 2014 2015 2016 2017 2018 2019 2020 2021 2022 
#> 20.9 21.4 21.3 21.2 21.0 21.0 21.0 21.8 21.6 22.1 21.1 21.0 21.0
```

Among the turnover scalers, `HGX20` marks the **heavy exporting
scalers**: firms whose exports grew from *t*-3 to *t* by at least half
the turnover growth that makes a turnover scaler. `HGNX20` marks the
**light exporting scalers**, whose exports grew less.
[`compute_trade_characteristics()`](https://amannj.github.io/OECDscaleup/reference/compute_trade_characteristics.md)
describes them in the format of step 4, in two tables:
`trade_characteristics`, with the columns of step 4 plus the trade
variables, and `trade_exporting_scalers`, with the trade variables only,
for the exporting scalers.

``` r

trade_characteristics <- compute_trade_characteristics(cfg, trade_indicators)
subset(trade_characteristics$trade_exporting_scalers, year == 2019 & category == "ALL",
       select = c(sample, firm_count, median_exp_value, share_HGX))
```

[TABLE]

When the trade panel exists,
[`run_high_growth_scalers()`](https://amannj.github.io/OECDscaleup/reference/run_high_growth_scalers.md)
uses it and adds the exporter breakdown to the top scalers and the
mid-caps.

### Running the workflow from files

The steps above take data frames in R. A country runs the same workflow
from its files: the input files are in `input_dir`, named as in
[Baseline input
data](https://amannj.github.io/OECDscaleup/articles/input-data.md),
`baseline_financials_<CTY>` and `baseline_plants_<CTY>`, where `<CTY>`
is the ISO3 country code. Each can be a `.dta` file or a CSV file. A CSV
file comes with a schema file, `<file>_schema.csv`, that gives the type
of each column, so that codes stay text and numbers stay numbers;
`write_input_schema(cfg)` drafts it (see [Baseline input data: CSV
files](https://amannj.github.io/OECDscaleup/articles/input-data.html#csv-files)).

With the simulated data, as CSV files:

``` r

dir <- "path/to/input"
write.csv(ex$baseline_financials, file.path(dir, "baseline_financials_FRA.csv"), row.names = FALSE)
write.csv(ex$baseline_plants, file.path(dir, "baseline_plants_FRA.csv"), row.names = FALSE)

cfg <- config_scaleup(country = "FRA", input_dir = dir,
                      output_dir = "path/to/output", nace_revision = "2")
write_input_schema(cfg, c("baseline_financials", "baseline_plants"))  # the two schemas
check_inputs(cfg)             # step 2: read the report before going on
run_baseline(cfg)             # steps 3 to 7
run_high_growth_scalers(cfg)  # steps 8 and 9
```

Check the drafted schema files before running: they give each column the
type the variable dictionary expects, and the country corrects any
column its data hold differently.

What each function reads and writes:

- [`check_inputs()`](https://amannj.github.io/OECDscaleup/reference/check_inputs.md)
  reads the input files and writes nothing: its report appears on
  screen.
- [`run_baseline()`](https://amannj.github.io/OECDscaleup/reference/run_baseline.md)
  reads `baseline_financials_<CTY>` and `baseline_plants_<CTY>`. It
  writes the indicator panel `baseline_indicator_panel_<CTY>` to
  `input_dir`, in the format of the inputs, and the baseline tables to
  `output_dir`: `baseline_characteristics_<CTY>.csv`,
  `baseline_transitions_<CTY>.csv`, `baseline_evolutions_<CTY>.csv`,
  `baseline_evolutions_by_entry_<CTY>.csv`,
  `baseline_contribution_<CTY>.csv`,
  `baseline_contribution_totals_<CTY>.csv`,
  `baseline_predictor_types_<CTY>.csv` and
  `baseline_predictor_regressions_<CTY>.csv`.
- [`run_high_growth_scalers()`](https://amannj.github.io/OECDscaleup/reference/run_high_growth_scalers.md)
  reads the indicator panel (or the trade panel, if it exists) and
  writes `hgs_top_scalers_<CTY>.csv`, `hgs_midcap_incidence_<CTY>.csv`,
  `hgs_midcap_entry_<CTY>.csv`, `hgs_midcap_by_year_<CTY>.csv`,
  `hgs_midcap_coverage_<CTY>.csv` and `hgs_midcap_hazard_<CTY>.csv`.
- [`run_trade()`](https://amannj.github.io/OECDscaleup/reference/run_trade.md)
  reads `baseline_financials_<CTY>`, `baseline_plants_<CTY>` and
  `trade_transactions_<CTY>`, writes the trade panel
  `trade_indicator_panel_<CTY>` to `input_dir`, and
  `trade_characteristics_<CTY>.csv` and
  `trade_exporting_scalers_<CTY>.csv` to `output_dir`.

## References

Aalen, Odd O., and Søren Johansen. 1978. “An Empirical Transition Matrix
for Non-Homogeneous Markov Chains Based on Censored Observations.”
*Scandinavian Journal of Statistics* 5 (3): 141–50.

European Central Bank. 2023. *Exchange Rates, Croatian Kuna Per Euro,
Annual Averages (EXR.a.HRK.EUR.SP00.a)*. ECB Data Portal.
<https://data.ecb.europa.eu/data/datasets/EXR>.

European Commission. 2003. *Commission Recommendation 2003/361/EC of 6
May 2003 Concerning the Definition of Micro, Small and Medium-Sized
Enterprises*. Official Journal of the European Union, L 124, 20 May
2003, pp. 36–41. <https://eur-lex.europa.eu/eli/reco/2003/361/oj>.

European Commission. 2023. *Commission Delegated Regulation (EU)
2023/137 of 10 October 2022 Amending Regulation (EC) No 1893/2006 of the
European Parliament and of the Council Establishing the Statistical
Classification of Economic Activities NACE Revision 2*. Official Journal
of the European Union, L 19, 20 January 2023.
<https://eur-lex.europa.eu/eli/reg_del/2023/137/oj>.

European Commission. 2025. *Commission Recommendation (EU) 2025/1099 of
21 May 2025 on the Definition of Small Mid-Cap Enterprises*. Official
Journal of the European Union, L series, 2025/1099, 28 May 2025.
<https://eur-lex.europa.eu/eli/reco/2025/1099/oj>.

European Investment Bank, and European Policy Centre. 2024. *Hidden
Champions, Missed Opportunities: Mid-Caps’ Crucial Role in Europe’s
Economic Transition*. European Investment Bank.
<https://www.eib.org/en/publications/20230277-hidden-champions-missed-opportunities-mid-caps-crucial-role-in-europe-s-economic-transition>.

Eurostat. 2008. *NACE Rev. 2: Statistical Classification of Economic
Activities in the European Community*. Office for Official Publications
of the European Communities.
<https://ec.europa.eu/eurostat/web/products-manuals-and-guidelines/-/ks-ra-07-015>.

Eurostat. 2026. *Euro/ECU Exchange Rates, Annual Data (Ert_bil_eur_a),
Update of 8 July 2026*. Eurostat database.
<https://ec.europa.eu/eurostat/databrowser/view/ERT_BIL_EUR_A/default/table?lang=en>.

Eurostat, and OECD. 2007. *Eurostat-OECD Manual on Business Demography
Statistics*. Office for Official Publications of the European
Communities.
<https://ec.europa.eu/eurostat/web/products-manuals-and-guidelines/-/ks-ra-07-010>.

Fadic, Milenko, José Enrique Garcilazo, Ana Isabel Moreno-Monroy, and
Paolo Veneri. 2019. *Classifying Small (TL3) Regions Based on
Metropolitan Population, Low Density and Remoteness*. OECD Regional
Development Working Papers 2019/06. OECD Publishing.
<https://doi.org/10.1787/b902cc00-en>.

Hundepool, Anco, Josep Domingo-Ferrer, Luisa Franconi, et al. 2012.
*Statistical Disclosure Control*. Wiley.
<https://doi.org/10.1002/9781118348239>.

Hyndman, Rob J., and Yanan Fan. 1996. “Sample Quantiles in Statistical
Packages.” *The American Statistician* 50 (4): 361–65.
<https://doi.org/10.1080/00031305.1996.10473566>.

OECD. 2026. *OECD Territorial Correspondence Table TL2024, Version of 20
November 2026*. OECD geographical definitions.
<https://www.oecd.org/en/data/datasets/oecd-geographical-definitions.html>.

Schreyer, Paul. 2000. *High-Growth Firms and Employment*. OECD Science,
Technology and Industry Working Papers 2000/03. OECD Publishing.
<https://doi.org/10.1787/861275538813>.
