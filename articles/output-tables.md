# Output tables

This article describes every table the package writes: what one row is,
and what each column holds. The same information is in two package
datasets, for use in code: `output_dictionary`
([`?output_dictionary`](https://amannj.github.io/OECDscaleup/reference/output_dictionary.md),
one row per column) and `output_codes`
([`?output_codes`](https://amannj.github.io/OECDscaleup/reference/output_codes.md),
one row per code used in the tables). A test keeps both in line with
what the pipelines write.

The input data are described in
[`vignette("input-data")`](https://amannj.github.io/OECDscaleup/articles/input-data.md)
and
[`vignette("input-trade-data")`](https://amannj.github.io/OECDscaleup/articles/input-trade-data.md),
and the steps that produce each table in
[`vignette("OECDscaleup")`](https://amannj.github.io/OECDscaleup/articles/OECDscaleup.md)
(Get started).

## How to read the tables

- **Files.** The tables are CSV files in `output_dir`, named
  `<prefix>_<table>_<CT>.csv`, where `<CT>` is the two-letter country
  code: `n13_` for the baseline tables
  ([`run_scaleup_pipeline()`](https://amannj.github.io/OECDscaleup/reference/run_scaleup_pipeline.md)),
  `sa_` for the scaler analysis
  ([`run_scaler_analysis()`](https://amannj.github.io/OECDscaleup/reference/run_scaler_analysis.md))
  and `n16_` for the trade tables
  ([`run_trade_pipeline()`](https://amannj.github.io/OECDscaleup/reference/run_trade_pipeline.md)).
  Empty cells are missing values.
- **Rows are cells, never firms.** Each row summarises a group of firms:
  for example the employment scalers of 2017 in the size class 10-19.
  The columns `sample`, `category` and `group` say which firms (see
  [Codes](#codes)).
- **The growth window.** A scaler is defined by its growth over three
  years. `t` is the year of a row, the end of that window, and `t-3` its
  start. A prefix `L3` means the value at t-3 (`L3employment`), `L6` at
  t-6 and `F3` at t+3. Breakdowns are taken at t-3, before the growth,
  so that a firm’s group does not result from its growth.
- **Units.** Money is in EUR thousand, at current prices. Growth rates
  and shares are fractions (0.25 = 25 %), except where a column says “in
  %”.
- **Medians are approximate.** A `median_` column is the mean of the
  five values in the middle of the distribution
  ([`approx_median()`](https://amannj.github.io/OECDscaleup/reference/approx_median.md)),
  so that no single firm’s value is published.
- **Confidentiality.** With `config_scaleup(dominance = TRUE)`, the
  tables get `dom_<var>` columns: the share of a cell’s total held by
  its largest firms. The package does not suppress any cell: which cells
  to suppress before the tables leave the institute is the decision of
  the national statistical institute.
- **Columns that need optional inputs.** The column “Needs (input)”
  lists the input variables a column needs beyond the required ones.
  Without them the column is missing or empty.
- **Ownership breakdowns.** The breakdowns by independence and foreign
  ownership at t-3 need the owner of each year. Where the data hold only
  the current owner, they show ownership at the date of the data
  instead;
  [`check_inputs()`](https://amannj.github.io/OECDscaleup/reference/check_inputs.md)
  says which applies (see [Input data: general
  rules](https://amannj.github.io/OECDscaleup/articles/input-data.html#general-rules)).
- **Years.** Most tables cover every year from the fourth year of the
  data on (a scaler needs the three years t-3 to t). Four tables cover
  the years set by `config_scaleup(analysis_years = )`. By default,
  every year the data allow: transitions the cohorts t with data from
  t-3 to t+3, evolutions those with data from t-6 to t+3, contribution
  and the predictor regressions every t with data at t-3 and t. With
  `analysis_years = "original"`, the years of the original design:
  transitions 2014-2016, evolutions 2017, contribution 2014, 2017 and
  2019-2021, regressions 2014, 2017 and 2020 (see
  [`?table_years`](https://amannj.github.io/OECDscaleup/reference/table_years.md)).
  Years such as 2020 and 2021 (COVID-19) are in the tables like any
  other: how to treat them is left to the analysis.

## Overview

| Part | Table | File | One row per | Computed by |
|:---|:---|:---|:---|:---|
| Baseline | characteristics | `n13_characteristics_<CT>.csv` | sample, breakdown group, year | [`compute_characteristics()`](https://amannj.github.io/OECDscaleup/reference/compute_characteristics.md) |
| Baseline | transitions | `n13_transitions_<CT>.csv` | scaler definition, cohort year, follow-up class, breakdown group | [`compute_persistence()`](https://amannj.github.io/OECDscaleup/reference/compute_persistence.md) |
| Baseline | evolutions_p1 | `n13_evolutions_p1_<CT>.csv` | scaler definition, class before and after, breakdown group | [`compute_persistence()`](https://amannj.github.io/OECDscaleup/reference/compute_persistence.md) |
| Baseline | evolutions_p2 | `n13_evolutions_p2_<CT>.csv` | scaler definition, entrant/incumbent/exiting, breakdown group | [`compute_persistence()`](https://amannj.github.io/OECDscaleup/reference/compute_persistence.md) |
| Baseline | contribution_p1 | `n13_contribution_p1_<CT>.csv` | year, sample, creation or destruction, variable, breakdown group | [`compute_contribution()`](https://amannj.github.io/OECDscaleup/reference/compute_contribution.md) |
| Baseline | contribution_p2 | `n13_contribution_p2_<CT>.csv` | year, sample, variable, breakdown group | [`compute_contribution()`](https://amannj.github.io/OECDscaleup/reference/compute_contribution.md) |
| Baseline | desc_predictors | `n13_desc_predictors_<CT>.csv` | scalers, scaler type, breakdown group, year | [`compute_predictors()`](https://amannj.github.io/OECDscaleup/reference/compute_predictors.md) |
| Baseline | regs_predictors | `n13_regs_predictors_<CT>.csv` | model term (one regression per model, controls, year, sample and scaler definition) | [`compute_predictors()`](https://amannj.github.io/OECDscaleup/reference/compute_predictors.md) |
| Scaler analysis | top_scalers | `sa_top_scalers_<CT>.csv` | top-scaler sample, ranking variant, breakdown group, year | [`compute_top_scalers()`](https://amannj.github.io/OECDscaleup/reference/compute_top_scalers.md) |
| Scaler analysis | midcap_incidence | `sa_midcap_incidence_<CT>.csv` | definition, sample, breakdown group, years since entry | [`compute_midcap_transitions()`](https://amannj.github.io/OECDscaleup/reference/compute_midcap_transitions.md) |
| Scaler analysis | midcap_entry | `sa_midcap_entry_<CT>.csv` | definition, sample, breakdown group | [`compute_midcap_transitions()`](https://amannj.github.io/OECDscaleup/reference/compute_midcap_transitions.md) |
| Scaler analysis | midcap_by_year | `sa_midcap_by_year_<CT>.csv` | definition, sample, breakdown group, calendar year | [`compute_midcap_transitions()`](https://amannj.github.io/OECDscaleup/reference/compute_midcap_transitions.md) |
| Scaler analysis | midcap_coverage | `sa_midcap_coverage_<CT>.csv` | year | [`compute_midcap_transitions()`](https://amannj.github.io/OECDscaleup/reference/compute_midcap_transitions.md) |
| Scaler analysis | midcap_hazard | `sa_midcap_hazard_<CT>.csv` | model term (one model per definition, scaler type and window) | [`compute_midcap_transitions()`](https://amannj.github.io/OECDscaleup/reference/compute_midcap_transitions.md) |
| Trade (optional) | trade_characteristics_p1 | `n16_trade_characteristics_p1_<CT>.csv` | sample, breakdown group, year | [`compute_trade_characteristics()`](https://amannj.github.io/OECDscaleup/reference/compute_trade_characteristics.md) |
| Trade (optional) | trade_characteristics_p2 | `n16_trade_characteristics_p2_<CT>.csv` | sample, breakdown group, year | [`compute_trade_characteristics()`](https://amannj.github.io/OECDscaleup/reference/compute_trade_characteristics.md) |

## Baseline tables

### characteristics

`n13_characteristics_<CT>.csv`: who the scalers are. For each sample of
firms (the scalers of each definition, their comparison groups, micro
and other SMEs), by breakdown group and year: the number of firms and
their size, age, productivity, financial ratios and growth (approximate
medians and means), and the shares of multi-plant, independent,
foreign-owned and young firms. Firms with fewer than 250 employees at
t-3.

| Column | Definition | Needs (input) |
|:---|:---|:---|
| `year` | The year t of the row: the end of the three-year growth window t-3 to t. |  |
| `sample` | The group of firms the row describes (see ‘Samples’). |  |
| `category` | The breakdown of the row (see ‘Categories’); ALL for all firms of the sample. |  |
| `group` | The group within the breakdown, e.g. ‘size 10-19’ for category L3size_cat (see ‘Categories’). Breakdowns are taken at t-3, the start of the growth window. |  |
| `firm_count` | Number of firms in the row. |  |
| `median_L3age` | Approximate median of age of the firm in years (year minus birth year) at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). |  |
| `median_L3employment` | Approximate median of employment (persons employed, as supplied) at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). |  |
| `median_L3turnover` | Approximate median of turnover, EUR thousand at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). |  |
| `median_L3labour_share` | Approximate median of labour share: labour costs over turnover at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `labour_costs` |
| `median_L3avg_wage` | Approximate median of average wage: labour costs per person employed, EUR thousand at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `labour_costs` |
| `median_L3labour_prod` | Approximate median of labour productivity: the logarithm of value added per person employed (values outside the 1st to 99th percentile of the panel are left out) at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `added_value` |
| `median_L3findep_rat1` | Approximate median of financial ratio 1: current assets over total assets at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `current_assets`, `total_assets` |
| `median_L3findep_rat2` | Approximate median of financial ratio 2: total liabilities over total assets at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `total_liabilities`, `total_assets` |
| `median_L3findep_rat3` | Approximate median of financial ratio 3: interest costs over total liabilities at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `interest_costs`, `total_liabilities` |
| `median_L3findep_rat4` | Approximate median of financial ratio 4: (investment - cash flow) / investment, with investment = tangible fixed assets - last year’s tangible fixed assets + depreciation (missing when the firm does not invest) at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `tangible_fixed_assets`, `depr_amort`, `cash_flow` |
| `median_L3phys_assets` | Approximate median of capital intensity: tangible fixed assets over turnover at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `tangible_fixed_assets` |
| `median_L3MFP` | Approximate median of multi-factor productivity (Solow residual): value added divided by capital^(1 - s) x employment^s, with capital = tangible fixed assets and s = the labour share at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `median_employment` | Approximate median of employment (persons employed, as supplied) at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). |  |
| `median_turnover` | Approximate median of turnover, EUR thousand at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). |  |
| `median_labour_share` | Approximate median of labour share: labour costs over turnover at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `labour_costs` |
| `median_avg_wage` | Approximate median of average wage: labour costs per person employed, EUR thousand at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `labour_costs` |
| `median_labour_prod` | Approximate median of labour productivity: the logarithm of value added per person employed (values outside the 1st to 99th percentile of the panel are left out) at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `added_value` |
| `median_findep_rat1` | Approximate median of financial ratio 1: current assets over total assets at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `current_assets`, `total_assets` |
| `median_findep_rat2` | Approximate median of financial ratio 2: total liabilities over total assets at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `total_liabilities`, `total_assets` |
| `median_findep_rat3` | Approximate median of financial ratio 3: interest costs over total liabilities at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `interest_costs`, `total_liabilities` |
| `median_findep_rat4` | Approximate median of financial ratio 4: (investment - cash flow) / investment, with investment = tangible fixed assets - last year’s tangible fixed assets + depreciation (missing when the firm does not invest) at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `tangible_fixed_assets`, `depr_amort`, `cash_flow` |
| `median_phys_assets` | Approximate median of capital intensity: tangible fixed assets over turnover at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `tangible_fixed_assets` |
| `median_MFP` | Approximate median of multi-factor productivity (Solow residual): value added divided by capital^(1 - s) x employment^s, with capital = tangible fixed assets and s = the labour share at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `median_employment_growth3y` | Approximate median of employment growth over the three years t-3 to t (employment at t / employment at t-3 - 1; values above the 99th percentile are left out), over the firms of the row (the mean of the five middle values, see ‘Medians’). |  |
| `median_turnover_growth3y` | Approximate median of turnover growth over the three years t-3 to t (turnover at t / turnover at t-3 - 1, in national currency for non-euro countries; values above the 99th percentile are left out), over the firms of the row (the mean of the five middle values, see ‘Medians’). |  |
| `median_employment_futgrowth` | Approximate median of employment growth over the next year, t to t+1 (values above the 99th percentile are left out), over the firms of the row (the mean of the five middle values, see ‘Medians’). |  |
| `median_turnover_futgrowth` | Approximate median of turnover growth over the next year, t to t+1 (values above the 99th percentile are left out), over the firms of the row (the mean of the five middle values, see ‘Medians’). |  |
| `median_MFP_gr` | Approximate median of MFP growth over the three years t-3 to t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `mean_employment_growth3y` | Mean of employment growth over the three years t-3 to t (employment at t / employment at t-3 - 1; values above the 99th percentile are left out), over the firms of the row. |  |
| `mean_turnover_growth3y` | Mean of turnover growth over the three years t-3 to t (turnover at t / turnover at t-3 - 1, in national currency for non-euro countries; values above the 99th percentile are left out), over the firms of the row. |  |
| `mean_employment_futgrowth` | Mean of employment growth over the next year, t to t+1 (values above the 99th percentile are left out), over the firms of the row. |  |
| `mean_turnover_futgrowth` | Mean of turnover growth over the next year, t to t+1 (values above the 99th percentile are left out), over the firms of the row. |  |
| `share_acquisition` | Share of growth by acquisition: one year’s employment change is more than 80 % of the three-year change t-3 to t, and that change is more than 10 persons among the firms of the row (0 to 1). |  |
| `L3share_multiplant` | Share of firms with more than one plant at t-3 among the firms of the row (0 to 1). Empty in the rows broken down by the same variable. | `plants_RAW` |
| `L3share_independent` | Share of independent firms (not part of a business group) at t-3 among the firms of the row (0 to 1). Read as ownership at t-3 only when ownership is recorded for each year: check_inputs() says whether it is. Empty in the rows broken down by the same variable. | `independent` |
| `L3share_foreign_owned` | Share of foreign-owned firms (ultimate owner in another country) at t-3 among the firms of the row (0 to 1). Read as ownership at t-3 only when ownership is recorded for each year: check_inputs() says whether it is. Empty in the rows broken down by the same variable. | `uco` |
| `L3share_young` | Share of young firms (0 to 5 years old) at t-3 among the firms of the row (0 to 1). Empty in the rows broken down by age class. |  |
| `share_multiplant` | Share of firms with more than one plant at t among the firms of the row (0 to 1). Empty in the rows broken down by the same variable. | `plants_RAW` |
| `share_independent` | Share of independent firms (not part of a business group) at t among the firms of the row (0 to 1). Empty in the rows broken down by the same variable. | `independent` |
| `share_foreign_owned` | Share of foreign-owned firms (ultimate owner in another country) at t among the firms of the row (0 to 1). Empty in the rows broken down by the same variable. | `uco` |
| `dom_<var>` | Dominance statistic of the row (only with config_scaleup(dominance = TRUE)): the share of the row’s total of ` (one column per variable in dom_vars) held by its dom_num largest firms. Used to decide which cells to suppress before publication; nothing is suppressed by the package.` |  |

### transitions

`n13_transitions_<CT>.csv`: what happens to scalers after their growth.
The scalers of a cohort year t (their first year as scalers) are
classified by how their employment or turnover developed over the next
three years, t to t+3: high growth again, growing, stable, partial or
full reversal (see [Persistence classes](#persistence-classes)). Each
row classifies one variable: the scalers’ own variable (`FOLLOW`) or the
other one (`FOLLOW_othvar`).

| Column | Definition | Needs (input) |
|:---|:---|:---|
| `year` | The cohort year t: the scalers of the row became scalers for the first time in t. |  |
| `FOLLOW` | What happened to the scalers’ own variable over the three years after t, t to t+3 (see ‘Persistence classes’). Empty in the rows that classify the other variable. |  |
| `FOLLOW_othvar` | The same for the other variable (turnover for employment scalers, employment for turnover scalers). Empty in the rows that classify the own variable. |  |
| `category` | The breakdown of the row (see ‘Categories’); ALL for all firms of the sample. |  |
| `group` | The group within the breakdown, e.g. ‘size 10-19’ for category L3size_cat (see ‘Categories’). Breakdowns are taken at t-3, the start of the growth window. |  |
| `hg` | The scaler definition of the row (see ‘Scaler definitions’). |  |
| `var` | The variable the row classifies: employment or turnover. |  |
| `N_scalers` | Number of scalers in the row. |  |
| `L3employment` | Sum of employment over the scalers of the row at t-3 (missing values count as 0). |  |
| `employment` | Sum of employment over the scalers of the row at t (missing values count as 0). |  |
| `F3employment` | Sum of employment over the scalers of the row at t+3 (missing values count as 0). |  |
| `L3turnover` | Sum of turnover over the scalers of the row at t-3 (missing values count as 0). |  |
| `turnover` | Sum of turnover over the scalers of the row at t (missing values count as 0). |  |
| `F3turnover` | Sum of turnover over the scalers of the row at t+3 (missing values count as 0). |  |
| `dom_<var>` | Dominance statistic of the row (only with config_scaleup(dominance = TRUE)): the share of the row’s total of ` (one column per variable in dom_vars) held by its dom_num largest firms. Used to decide which cells to suppress before publication; nothing is suppressed by the package.` |  |

### evolutions_p1

`n13_evolutions_p1_<CT>.csv`: the scalers of one cohort year t followed
before and after their growth: the class of their growth over t-6 to t-3
(`LEAD`) and over t to t+3 (`FOLLOW`), for their own and the other
variable, with their total employment and turnover at t-6, t-3, t and
t+3. Rows with five scalers or fewer are merged.

| Column | Definition | Needs (input) |
|:---|:---|:---|
| `year` | The cohort year t: the scalers of the row are scalers (of definition hg) in t. |  |
| `LEAD` | How the scalers’ own variable grew over the three years before their growth window, t-6 to t-3 (see ‘Persistence classes’). |  |
| `LEAD_othvar` | The same for the other variable. |  |
| `FOLLOW` | What happened to the own variable over the three years after t, t to t+3 (see ‘Persistence classes’). |  |
| `FOLLOW_othvar` | The same for the other variable. |  |
| `category` | The breakdown of the row (see ‘Categories’); ALL for all firms of the sample. |  |
| `group` | The group within the breakdown, e.g. ‘size 10-19’ for category L3size_cat (see ‘Categories’). Breakdowns are taken at t-3, the start of the growth window. |  |
| `hg` | The scaler definition of the row (see ‘Scaler definitions’). |  |
| `N_scalers` | Number of scalers in the row. |  |
| `avgN_years_gr` | Mean over the scalers of the number of years in the data in which their own variable grew by more than 10 % on the year before. |  |
| `L6employment` | Sum of employment over the scalers of the row at t-6 (missing values count as 0). |  |
| `L3employment` | Sum of employment over the scalers of the row at t-3 (missing values count as 0). |  |
| `employment` | Sum of employment over the scalers of the row at t (missing values count as 0). |  |
| `F3employment` | Sum of employment over the scalers of the row at t+3 (missing values count as 0). |  |
| `L6turnover` | Sum of turnover over the scalers of the row at t-6 (missing values count as 0). |  |
| `L3turnover` | Sum of turnover over the scalers of the row at t-3 (missing values count as 0). |  |
| `turnover` | Sum of turnover over the scalers of the row at t (missing values count as 0). |  |
| `F3turnover` | Sum of turnover over the scalers of the row at t+3 (missing values count as 0). |  |
| `dom_<var>` | Dominance statistic of the row (only with config_scaleup(dominance = TRUE)): the share of the row’s total of ` (one column per variable in dom_vars) held by its dom_num largest firms. Used to decide which cells to suppress before publication; nothing is suppressed by the package.` |  |

### evolutions_p2

`n13_evolutions_p2_<CT>.csv`: the same scalers, split into recent
entrants, incumbents (in the data at t-6 and t+3) and those exiting
before t+3.

| Column | Definition | Needs (input) |
|:---|:---|:---|
| `year` | The cohort year t: the scalers of the row are scalers (of definition hg) in t. |  |
| `entrant` | 1 = the scalers of the row entered the market recently: not in the data at t-6, and an entry year after t-6. |  |
| `incumbent` | 1 = the scalers of the row are in the data at t-6 and at t+3. |  |
| `exiting` | 1 = the scalers of the row are not in the data at t+3 (they left it before t+3). |  |
| `category` | The breakdown of the row (see ‘Categories’); ALL for all firms of the sample. |  |
| `group` | The group within the breakdown, e.g. ‘size 10-19’ for category L3size_cat (see ‘Categories’). Breakdowns are taken at t-3, the start of the growth window. |  |
| `hg` | The scaler definition of the row (see ‘Scaler definitions’). |  |
| `N_scalers` | Number of scalers in the row. |  |
| `avgN_years_gr` | Mean over the scalers of the number of years in the data in which their own variable grew by more than 10 % on the year before. |  |
| `L6employment` | Sum of employment over the scalers of the row at t-6 (missing values count as 0). |  |
| `L3employment` | Sum of employment over the scalers of the row at t-3 (missing values count as 0). |  |
| `employment` | Sum of employment over the scalers of the row at t (missing values count as 0). |  |
| `F3employment` | Sum of employment over the scalers of the row at t+3 (missing values count as 0). |  |
| `L6turnover` | Sum of turnover over the scalers of the row at t-6 (missing values count as 0). |  |
| `L3turnover` | Sum of turnover over the scalers of the row at t-3 (missing values count as 0). |  |
| `turnover` | Sum of turnover over the scalers of the row at t (missing values count as 0). |  |
| `F3turnover` | Sum of turnover over the scalers of the row at t+3 (missing values count as 0). |  |
| `dom_<var>` | Dominance statistic of the row (only with config_scaleup(dominance = TRUE)): the share of the row’s total of ` (one column per variable in dom_vars) held by its dom_num largest firms. Used to decide which cells to suppress before publication; nothing is suppressed by the package.` |  |

### contribution_p1

`n13_contribution_p1_<CT>.csv`: how much each group of firms adds to and
takes from employment and turnover over three years. For each sample,
the firms whose employment (or turnover) grew over t-3 to t (creation)
and those whose employment fell (destruction), with the sum of their
changes. Entrants count with their whole size, exits with their whole
size three years earlier. Divided by the totals of the sample `ALL`, the
sums give the sample’s share of job creation and destruction.

| Column | Definition | Needs (input) |
|:---|:---|:---|
| `year` | The year t: changes are measured over the three years t-3 to t. |  |
| `category` | The breakdown of the row (see ‘Categories’); ALL for all firms of the sample. |  |
| `group` | The group within the breakdown, taken at t-3 (at t for firms not in the data at t-3, such as entrants). |  |
| `sample` | The group of firms (see ‘Samples’). The samples overlap: a high-growth firm is also in ALL and in its size class. |  |
| `type` | creation: the firms whose variable grew over t-3 to t; destruction: those whose variable fell or did not change. |  |
| `variable` | The variable: employment or turnover. |  |
| `N_firms` | Number of firms of the sample with a change of this type. |  |
| `S3sum` | Sum of the changes x(t) - x(t-3) of these firms: positive for creation, negative for destruction. A firm not in the data at t-3 (an entrant) counts with its whole value at t; a firm not in the data at t (an exit) with minus its value at t-3. |  |
| `L3sum` | Sum of the values at t-3 of these firms. |  |
| `dom_<var>` | Dominance statistic of the row (only with config_scaleup(dominance = TRUE)): the share of the row’s total of ` (one column per variable in dom_vars) held by its dom_num largest firms. Used to decide which cells to suppress before publication; nothing is suppressed by the package.` |  |

### contribution_p2

`n13_contribution_p2_<CT>.csv`: the size of each sample at the start of
the window (t-3), to which the changes of contribution_p1 compare.

| Column | Definition | Needs (input) |
|:---|:---|:---|
| `year` | The year t: the start of the window is t-3. |  |
| `category` | The breakdown of the row (see ‘Categories’); ALL for all firms of the sample. |  |
| `group` | The group within the breakdown, taken at t-3 (at t for firms not in the data at t-3, such as entrants). |  |
| `sample` | The group of firms (see ‘Samples’). |  |
| `variable` | The variable: employment or turnover. |  |
| `N_firms` | Number of firms of the sample. |  |
| `L3sum` | Sum of the values at t-3 of the firms of the sample: the size of the sample at the start of the window, to which the changes of contribution_p1 compare. |  |
| `dom_<var>` | Dominance statistic of the row (only with config_scaleup(dominance = TRUE)): the share of the row’s total of ` (one column per variable in dom_vars) held by its dom_num largest firms. Used to decide which cells to suppress before publication; nothing is suppressed by the package.` |  |

### desc_predictors

`n13_desc_predictors_<CT>.csv`: scalers by type. Each scaler is
classified by where it stood at t-3 within its NACE division and year:
in the top quartile for productivity (MFP), capital intensity or the
average wage (the Strategic types), or in none of them
(Transformational, if MFP or gross profit grew; Expansionist otherwise).
See [Scaler types](#scaler-types).

| Column | Definition | Needs (input) |
|:---|:---|:---|
| `year` | The year t of the row: the end of the three-year growth window t-3 to t. | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `category` | The breakdown of the row (see ‘Categories’); ALL for all firms of the sample. | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `group` | The group within the breakdown, taken at t-3; ‘Total’ for category ALL. | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `scalertype` | The scalers the row describes (see ‘Scaler definitions’); f\_ marks a firm’s first year as a scaler. | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `type` | The scaler type, from where the firm stood at t-3 in its sector and year (see ‘Scaler types’). | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `N_firms` | Number of scalers of this type in the row’s group and year. | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `median_L3age` | Approximate median of age of the firm in years (year minus birth year) at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `median_L3employment` | Approximate median of employment (persons employed, as supplied) at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `median_L3turnover` | Approximate median of turnover, EUR thousand at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `median_employment` | Approximate median of employment (persons employed, as supplied) at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `median_turnover` | Approximate median of turnover, EUR thousand at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `median_employment_growth3y` | Approximate median of employment growth over the three years t-3 to t (employment at t / employment at t-3 - 1; values above the 99th percentile are left out), over the firms of the row (the mean of the five middle values, see ‘Medians’). | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `median_turnover_growth3y` | Approximate median of turnover growth over the three years t-3 to t (turnover at t / turnover at t-3 - 1, in national currency for non-euro countries; values above the 99th percentile are left out), over the firms of the row (the mean of the five middle values, see ‘Medians’). | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `mean_employment_growth3y` | Mean of employment growth over the three years t-3 to t (employment at t / employment at t-3 - 1; values above the 99th percentile are left out), over the firms of the row. | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `mean_turnover_growth3y` | Mean of turnover growth over the three years t-3 to t (turnover at t / turnover at t-3 - 1, in national currency for non-euro countries; values above the 99th percentile are left out), over the firms of the row. | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `Perc` | Share of this type among the classified scalers (types Strategic, Transformational and Expansionist) of the same group and year, in %. Empty for the other types. | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `dom_<var>` | Dominance statistic of the row (only with config_scaleup(dominance = TRUE)): the share of the row’s total of ` (one column per variable in dom_vars) held by its dom_num largest firms. Used to decide which cells to suppress before publication; nothing is suppressed by the package.` | `added_value`, `labour_costs`, `tangible_fixed_assets` |

### regs_predictors

`n13_regs_predictors_<CT>.csv`: which firm characteristics predict
scaling. Linear probability models of being a scaler in year t (1 or 0),
among the firms that could be scalers (10 or more and fewer than 250
employees at t-3), on dummies for being in the top quartile of the
division and year at t-3. One row per term of each model; see
[Regression terms](#regression-terms).

| Column | Definition | Needs (input) |
|:---|:---|:---|
| `model` | The predictor of the model (see ‘Regression terms’): 1 = MFP at t-3 in the top quartile; 2 = MFP growth over t-3 to t in the top quartile; 3 = the average wage and capital intensity at t-3 in the top quartile. | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `controls` | yes = the model also controls for age class, size class and region at t-3; no = it does not. | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `obs` | Number of firms in the estimation: firms that could be scalers under depvar in year t (10 or more and fewer than 250 employees at t-3, growth known), in the sample, with every variable of the model known. | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `year` | The year t of the dependent variable. | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `sample` | The firms of the estimation (see ‘Samples’): ALL, young firms, small firms, or one sector group. | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `depvar` | The dependent variable: 1 if the firm is a scaler in t under this definition (see ‘Scaler definitions’), else 0. A linear probability model. | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `mean_depvar` | Mean of the dependent variable in the estimation: the share of scalers. | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `indepvar` | The term of the row (see ‘Regression terms’). | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `b` | Coefficient: the change in the probability of being a scaler (0 to 1) linked to the term. | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `se` | Standard error, robust to heteroskedasticity (HC1). | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `t` | t statistic, b / se. | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `pval` | p-value of b = 0 (two-sided). | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `lb95` | Lower bound of the 95 % confidence interval of b. | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `ub95` | Upper bound of the 95 % confidence interval of b. | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `df` | Residual degrees of freedom. | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `dom_<var>` | Dominance statistic of the estimation sample (only with config_scaleup(dominance = TRUE)): the share of the sample’s total of ` held by its dom_num largest firms.` | `added_value`, `labour_costs`, `tangible_fixed_assets` |

## Scaler analysis tables

### top_scalers

`sa_top_scalers_<CT>.csv`: the fastest-growing scalers. The employment
(HGE20) and turnover (HGT20) scalers of each year are ranked by three
growth indices: relative, absolute and Birch-Schreyer growth over t-3 to
t. Each cut-off (the top 50, the top 1, 5, 10 and 25 %) is described
like the samples of characteristics, with their share of gross job and
turnover creation. Every variant is written: with and without requiring
the other variable to grow too (`joint_growth`).

| Column | Definition | Needs (input) |
|:---|:---|:---|
| `year` | The year t of the row: the end of the three-year growth window t-3 to t. |  |
| `sample` | The top scalers of the row: , e.g. HGE20_rel_p10, or \_ranked for all ranked scalers (see ‘Samples’). |  |
| `joint_growth` | FALSE: all scalers are ranked; TRUE: only scalers whose other variable also grew over t-3 to t (turnover for employment scalers, employment for turnover scalers). |  |
| `category` | The breakdown of the row (see ‘Categories’); ALL for all firms of the sample. |  |
| `group` | The group within the breakdown, e.g. ‘size 10-19’ for category L3size_cat (see ‘Categories’). Breakdowns are taken at t-3, the start of the growth window. |  |
| `firm_count` | Number of firms in the row. |  |
| `n_ranked` | Number of scalers ranked in year t. |  |
| `rank_cutoff` | The last rank in the sample: 50 for top50, else the share times n_ranked, rounded up. Firms tied at the cut-off are all included. |  |
| `median_L3age` | Approximate median of age of the firm in years (year minus birth year) at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). |  |
| `median_L3employment` | Approximate median of employment (persons employed, as supplied) at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). |  |
| `median_L3turnover` | Approximate median of turnover, EUR thousand at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). |  |
| `median_L3labour_prod` | Approximate median of labour productivity: the logarithm of value added per person employed (values outside the 1st to 99th percentile of the panel are left out) at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `added_value` |
| `median_L3findep_rat1` | Approximate median of financial ratio 1: current assets over total assets at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `current_assets`, `total_assets` |
| `median_L3findep_rat2` | Approximate median of financial ratio 2: total liabilities over total assets at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `total_liabilities`, `total_assets` |
| `median_L3findep_rat3` | Approximate median of financial ratio 3: interest costs over total liabilities at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `interest_costs`, `total_liabilities` |
| `median_L3findep_rat4` | Approximate median of financial ratio 4: (investment - cash flow) / investment, with investment = tangible fixed assets - last year’s tangible fixed assets + depreciation (missing when the firm does not invest) at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `tangible_fixed_assets`, `depr_amort`, `cash_flow` |
| `median_L3MFP` | Approximate median of multi-factor productivity (Solow residual): value added divided by capital^(1 - s) x employment^s, with capital = tangible fixed assets and s = the labour share at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `median_employment` | Approximate median of employment (persons employed, as supplied) at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). |  |
| `median_turnover` | Approximate median of turnover, EUR thousand at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). |  |
| `median_labour_prod` | Approximate median of labour productivity: the logarithm of value added per person employed (values outside the 1st to 99th percentile of the panel are left out) at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `added_value` |
| `median_employment_growth3y` | Approximate median of employment growth over the three years t-3 to t (employment at t / employment at t-3 - 1; values above the 99th percentile are left out), over the firms of the row (the mean of the five middle values, see ‘Medians’). |  |
| `median_turnover_growth3y` | Approximate median of turnover growth over the three years t-3 to t (turnover at t / turnover at t-3 - 1, in national currency for non-euro countries; values above the 99th percentile are left out), over the firms of the row (the mean of the five middle values, see ‘Medians’). |  |
| `median_employment_futgrowth` | Approximate median of employment growth over the next year, t to t+1 (values above the 99th percentile are left out), over the firms of the row (the mean of the five middle values, see ‘Medians’). |  |
| `median_turnover_futgrowth` | Approximate median of turnover growth over the next year, t to t+1 (values above the 99th percentile are left out), over the firms of the row (the mean of the five middle values, see ‘Medians’). |  |
| `mean_employment_growth3y` | Mean of employment growth over the three years t-3 to t (employment at t / employment at t-3 - 1; values above the 99th percentile are left out), over the firms of the row. |  |
| `mean_turnover_growth3y` | Mean of turnover growth over the three years t-3 to t (turnover at t / turnover at t-3 - 1, in national currency for non-euro countries; values above the 99th percentile are left out), over the firms of the row. |  |
| `mean_employment_futgrowth` | Mean of employment growth over the next year, t to t+1 (values above the 99th percentile are left out), over the firms of the row. |  |
| `mean_turnover_futgrowth` | Mean of turnover growth over the next year, t to t+1 (values above the 99th percentile are left out), over the firms of the row. |  |
| `share_L3independent` | Share of independent firms (not part of a business group) at t-3 among the firms of the row (0 to 1). Read as ownership at t-3 only when ownership is recorded for each year: check_inputs() says whether it is. | `independent` |
| `share_L3foreign_owned` | Share of foreign-owned firms (ultimate owner in another country) at t-3 among the firms of the row (0 to 1). Read as ownership at t-3 only when ownership is recorded for each year: check_inputs() says whether it is. | `uco` |
| `share_L3multiplant` | Share of firms with more than one plant at t-3 among the firms of the row (0 to 1). | `plants_RAW` |
| `share_L3young` | Share of young firms (0 to 5 years old) at t-3 among the firms of the row (0 to 1). |  |
| `S3pos_employment` | Gross employment creation of the row’s firms over t-3 to t: the sum of their positive changes. |  |
| `S3pos_turnover` | Gross turnover creation of the row’s firms over t-3 to t, EUR thousand. |  |
| `share_creation_employment` | S3pos_employment over the gross employment creation of all firms in the same year and group (entrants count with their whole size). |  |
| `share_creation_turnover` | S3pos_turnover over the gross turnover creation of all firms in the same year and group. |  |
| `dom_<var>` | Dominance statistic of the row (only with config_scaleup(dominance = TRUE)): the share of the row’s total of ` (one column per variable in dom_vars) held by its dom_num largest firms. Used to decide which cells to suppress before publication; nothing is suppressed by the package.` |  |

### midcap_incidence

`sa_midcap_incidence_<CT>.csv`: how many scalers grow into mid-caps, and
when. Firms are followed from t-3, the start of the growth window that
first makes them scalers (or comparison firms), until they cross into
mid-cap status, exit or the data end. For each step (year since entry),
the firms at risk, the crossings and exits, and the cumulative share
crossed. Three mid-cap definitions (see [Mid-cap
definitions](#mid-cap-definitions)).

| Column | Definition | Needs (input) |
|:---|:---|:---|
| `definition` | The mid-cap definition (see ‘Mid-cap definitions’). |  |
| `sample` | The firms followed (see ‘Samples’): scalers, their pool of non-scalers, or top scalers. |  |
| `category` | The breakdown of the row (see ‘Categories’); ALL for all firms of the sample. |  |
| `group` | The group within the breakdown, taken at t-3, when the firm enters the risk set. |  |
| `step` | Years since entry into the risk set at t-3: step 1 is t-2, step 3 is t, step 4 is t+1. |  |
| `at_risk` | Firms still followed at the start of the step (not yet crossed, exited or censored). |  |
| `cross_mid` | Firms crossing into mid-cap status at this step (confirmed in the next year). |  |
| `cross_large` | Firms crossing straight past the mid-cap band into large-firm status at this step. |  |
| `exits` | Firms leaving the data at this step before crossing (a competing event). |  |
| `censored` | Firms whose follow-up ends at this step without an event (the end of the data). |  |
| `cif_mid` | Cumulative share of the entering firms that have crossed into mid-cap status by this step (Aalen-Johansen, exits as a competing event). |  |
| `cif_large` | The same for crossings into large-firm status. |  |
| `cif_exit` | Cumulative share that have exited first by this step. |  |

### midcap_entry

`sa_midcap_entry_<CT>.csv`: how many firms enter the follow-up, and why
others are not followed.

| Column | Definition | Needs (input) |
|:---|:---|:---|
| `definition` | The mid-cap definition (see ‘Mid-cap definitions’). |  |
| `sample` | The firms (see ‘Samples’). |  |
| `category` | The breakdown of the row (see ‘Categories’); ALL for all firms of the sample. |  |
| `group` | The group within the breakdown, taken at t-3. |  |
| `n_entering` | Firms of the sample with 10 to fewer than 250 employees at t-3 (one entry per firm, at its first year in the sample). |  |
| `n_followed` | Of these, the firms followed: SME status at t-3 and at least one year to follow. |  |
| `n_above_at_entry` | Firms not followed because they were already above SME status at t-3 (e.g. turnover and balance sheet above the SME ceilings). |  |
| `n_status_missing_at_entry` | Firms not followed because their status at t-3 cannot be decided from the data. |  |
| `n_no_followup` | Firms not followed because the data end before a crossing could be confirmed. |  |

### midcap_by_year

`sa_midcap_by_year_<CT>.csv`: the same follow-up by calendar year.

| Column | Definition | Needs (input) |
|:---|:---|:---|
| `definition` | The mid-cap definition (see ‘Mid-cap definitions’). |  |
| `sample` | The firms followed (see ‘Samples’). |  |
| `category` | The breakdown of the row (see ‘Categories’); ALL for all firms of the sample. |  |
| `group` | The group within the breakdown, taken at t-3. |  |
| `year` | The calendar year. |  |
| `at_risk` | Firms followed in this year. |  |
| `cross_mid` | Crossings into mid-cap status in this year. |  |
| `cross_large` | Crossings straight into large-firm status in this year. |  |
| `exits` | Firms leaving the data in this year before crossing. |  |
| `status_missing` | Followed firms without a status this year (no row, or values that cannot decide it): a crossing can neither start nor be confirmed in such a year. |  |

### midcap_coverage

`sa_midcap_coverage_<CT>.csv`: how complete the financial data are near
the mid-cap thresholds (turnover and total assets of firms with 100 or
more employees), which the definitions `small_midcap` and `sme_exit`
need.

| Column | Definition | Needs (input) |
|:---|:---|:---|
| `year` | The calendar year. |  |
| `firm_years_100plus` | Firms with 100 or more employees in the year. |  |
| `with_turnover_and_assets` | Of these, the firms with both turnover and total assets known: the data the definitions small_midcap and sme_exit need near the thresholds. |  |
| `share_with_both` | with_turnover_and_assets / firm_years_100plus. |  |

### midcap_hazard

`sa_midcap_hazard_<CT>.csv`: are scalers more likely to cross into
mid-cap status than comparable firms? A discrete-time logit model of
crossing in a year, on scalers and their comparison group together, with
firm characteristics of the year before. Two versions: from t-3, and
only after the growth window (net of the growth that makes a scaler).

| Column | Definition | Needs (input) |
|:---|:---|:---|
| `definition` | The mid-cap definition (see ‘Mid-cap definitions’). |  |
| `sample` | The firms of the model: scalers and their pool of non-scalers together, e.g. ‘HGE20 vs HGE20_nonscaler_pool’. |  |
| `window` | from_t-3: every year from entry at t-3; after_window: only the years after the growth window (from t+1) of firms that had not crossed by t, so the scaler effect is net of the growth that makes a scaler. |  |
| `term` | The term of the row (see ‘Regression terms’). |  |
| `b` | Coefficient of the logit model of crossing into mid-cap or large status in a year (log odds). |  |
| `se` | Standard error, clustered by firm. |  |
| `z` | z statistic, b / se. |  |
| `pval` | p-value of b = 0 (two-sided). |  |
| `lb95` | Lower bound of the 95 % confidence interval of b. |  |
| `ub95` | Upper bound of the 95 % confidence interval of b. |  |
| `odds_ratio` | exp(b): the factor by which the odds of crossing change with the term. |  |
| `obs` | Number of firm-years in the model. |  |
| `firms` | Number of firms in the model. |  |
| `events` | Number of crossings in the model. |  |
| `mean_depvar` | Share of firm-years with a crossing. |  |
| `ame_scaler` | Average change in the yearly probability of crossing when ‘scaler’ goes from 0 to 1 (the same in every row of the model). |  |
| `converged` | TRUE if the estimation converged. |  |

## Trade tables (optional)

### trade_characteristics_p1

`n16_trade_characteristics_p1_<CT>.csv`: scalers and their comparison
groups, and heavy and light exporting turnover scalers, by exporter
status, size and age, sector and exporter status, and digital intensity
at t-3: the statistics of characteristics plus exports, products,
destinations and importer shares.

| Column | Definition | Needs (input) |
|:---|:---|:---|
| `year` | The year t of the row: the end of the three-year growth window t-3 to t. | `trade_RAW` |
| `sample` | The group of firms the row describes (see ‘Samples’). | `trade_RAW` |
| `category` | The breakdown of the row (see ‘Categories’); ALL for all firms of the sample. | `trade_RAW` |
| `group` | The group within the breakdown, e.g. ‘size 10-19’ for category L3size_cat (see ‘Categories’). Breakdowns are taken at t-3, the start of the growth window. | `trade_RAW` |
| `firm_count` | Number of firms in the row. | `trade_RAW` |
| `median_L3age` | Approximate median of age of the firm in years (year minus birth year) at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `trade_RAW` |
| `median_L3employment` | Approximate median of employment (persons employed, as supplied) at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `trade_RAW` |
| `median_L3turnover` | Approximate median of turnover, EUR thousand at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `trade_RAW` |
| `median_L3labour_share` | Approximate median of labour share: labour costs over turnover at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `labour_costs` |
| `median_L3avg_wage` | Approximate median of average wage: labour costs per person employed, EUR thousand at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `labour_costs` |
| `median_L3labour_prod` | Approximate median of labour productivity: the logarithm of value added per person employed (values outside the 1st to 99th percentile of the panel are left out) at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `added_value` |
| `median_L3findep_rat1` | Approximate median of financial ratio 1: current assets over total assets at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `current_assets`, `total_assets` |
| `median_L3findep_rat2` | Approximate median of financial ratio 2: total liabilities over total assets at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `total_liabilities`, `total_assets` |
| `median_L3findep_rat3` | Approximate median of financial ratio 3: interest costs over total liabilities at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `interest_costs`, `total_liabilities` |
| `median_L3findep_rat4` | Approximate median of financial ratio 4: (investment - cash flow) / investment, with investment = tangible fixed assets - last year’s tangible fixed assets + depreciation (missing when the firm does not invest) at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `tangible_fixed_assets`, `depr_amort`, `cash_flow` |
| `median_L3phys_assets` | Approximate median of capital intensity: tangible fixed assets over turnover at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `tangible_fixed_assets` |
| `median_L3MFP` | Approximate median of multi-factor productivity (Solow residual): value added divided by capital^(1 - s) x employment^s, with capital = tangible fixed assets and s = the labour share at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `median_employment` | Approximate median of employment (persons employed, as supplied) at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `trade_RAW` |
| `median_turnover` | Approximate median of turnover, EUR thousand at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `trade_RAW` |
| `median_labour_share` | Approximate median of labour share: labour costs over turnover at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `labour_costs` |
| `median_avg_wage` | Approximate median of average wage: labour costs per person employed, EUR thousand at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `labour_costs` |
| `median_labour_prod` | Approximate median of labour productivity: the logarithm of value added per person employed (values outside the 1st to 99th percentile of the panel are left out) at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `added_value` |
| `median_findep_rat1` | Approximate median of financial ratio 1: current assets over total assets at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `current_assets`, `total_assets` |
| `median_findep_rat2` | Approximate median of financial ratio 2: total liabilities over total assets at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `total_liabilities`, `total_assets` |
| `median_findep_rat3` | Approximate median of financial ratio 3: interest costs over total liabilities at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `interest_costs`, `total_liabilities` |
| `median_findep_rat4` | Approximate median of financial ratio 4: (investment - cash flow) / investment, with investment = tangible fixed assets - last year’s tangible fixed assets + depreciation (missing when the firm does not invest) at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `tangible_fixed_assets`, `depr_amort`, `cash_flow` |
| `median_phys_assets` | Approximate median of capital intensity: tangible fixed assets over turnover at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `tangible_fixed_assets` |
| `median_MFP` | Approximate median of multi-factor productivity (Solow residual): value added divided by capital^(1 - s) x employment^s, with capital = tangible fixed assets and s = the labour share at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `median_employment_growth3y` | Approximate median of employment growth over the three years t-3 to t (employment at t / employment at t-3 - 1; values above the 99th percentile are left out), over the firms of the row (the mean of the five middle values, see ‘Medians’). | `trade_RAW` |
| `median_turnover_growth3y` | Approximate median of turnover growth over the three years t-3 to t (turnover at t / turnover at t-3 - 1, in national currency for non-euro countries; values above the 99th percentile are left out), over the firms of the row (the mean of the five middle values, see ‘Medians’). | `trade_RAW` |
| `median_employment_futgrowth` | Approximate median of employment growth over the next year, t to t+1 (values above the 99th percentile are left out), over the firms of the row (the mean of the five middle values, see ‘Medians’). | `trade_RAW` |
| `median_turnover_futgrowth` | Approximate median of turnover growth over the next year, t to t+1 (values above the 99th percentile are left out), over the firms of the row (the mean of the five middle values, see ‘Medians’). | `trade_RAW` |
| `median_MFP_gr` | Approximate median of MFP growth over the three years t-3 to t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `added_value`, `labour_costs`, `tangible_fixed_assets` |
| `median_L3exp_value` | Approximate median of exports of goods, EUR thousand at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `trade_RAW` |
| `median_exp_value` | Approximate median of exports of goods, EUR thousand at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `trade_RAW` |
| `median_L3exp_products` | Approximate median of number of different exported goods (6-digit HS codes) at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `trade_RAW` |
| `median_exp_products` | Approximate median of number of different exported goods (6-digit HS codes) at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `trade_RAW` |
| `median_L3exp_all_partners` | Approximate median of number of export destination countries at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `trade_RAW` |
| `median_exp_all_partners` | Approximate median of number of export destination countries at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `trade_RAW` |
| `median_L3exp_eu_partners` | Approximate median of number of export destination countries in the EU (EU membership of the year) at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `trade_RAW` |
| `median_exp_eu_partners` | Approximate median of number of export destination countries in the EU (EU membership of the year) at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `trade_RAW` |
| `mean_employment_growth3y` | Mean of employment growth over the three years t-3 to t (employment at t / employment at t-3 - 1; values above the 99th percentile are left out), over the firms of the row. | `trade_RAW` |
| `mean_turnover_growth3y` | Mean of turnover growth over the three years t-3 to t (turnover at t / turnover at t-3 - 1, in national currency for non-euro countries; values above the 99th percentile are left out), over the firms of the row. | `trade_RAW` |
| `mean_employment_futgrowth` | Mean of employment growth over the next year, t to t+1 (values above the 99th percentile are left out), over the firms of the row. | `trade_RAW` |
| `mean_turnover_futgrowth` | Mean of turnover growth over the next year, t to t+1 (values above the 99th percentile are left out), over the firms of the row. | `trade_RAW` |
| `share_acquisition` | Share of growth by acquisition: one year’s employment change is more than 80 % of the three-year change t-3 to t, and that change is more than 10 persons among the firms of the row (0 to 1). | `trade_RAW` |
| `mean_L3exp_core_prod` | Mean of the share of the largest exported good (6-digit HS) in the firm’s exports at t-3, over the firms of the row. | `trade_RAW` |
| `mean_exp_core_prod` | Mean of the share of the largest exported good (6-digit HS) in the firm’s exports at t, over the firms of the row. | `trade_RAW` |
| `L3share_multiplant` | Share of firms with more than one plant at t-3 among the firms of the row (0 to 1). | `plants_RAW` |
| `L3share_independent` | Share of independent firms (not part of a business group) at t-3 among the firms of the row (0 to 1). Read as ownership at t-3 only when ownership is recorded for each year: check_inputs() says whether it is. | `independent` |
| `L3share_foreign_owned` | Share of foreign-owned firms (ultimate owner in another country) at t-3 among the firms of the row (0 to 1). Read as ownership at t-3 only when ownership is recorded for each year: check_inputs() says whether it is. | `uco` |
| `L3share_young` | Share of young firms (0 to 5 years old) at t-3 among the firms of the row (0 to 1). | `trade_RAW` |
| `share_multiplant` | Share of firms with more than one plant at t among the firms of the row (0 to 1). | `plants_RAW` |
| `share_independent` | Share of independent firms (not part of a business group) at t among the firms of the row (0 to 1). | `independent` |
| `share_foreign_owned` | Share of foreign-owned firms (ultimate owner in another country) at t among the firms of the row (0 to 1). | `uco` |
| `share_y4_exporter` | Share of first-time exporters: the firm exported for the first time in t-3 to t (unknown while the firm’s first year in the data lies in that window and it already exported then) among the firms of the row (0 to 1). | `trade_RAW` |
| `share_L3importer` | Share of importers at t-3 among the firms of the row (0 to 1). | `trade_RAW` |
| `share_importer` | Share of importers (imports of goods above zero) at t among the firms of the row (0 to 1). | `trade_RAW` |
| `dom_<var>` | Dominance statistic of the row (only with config_scaleup(dominance = TRUE)): the share of the row’s total of ` (one column per variable in dom_vars) held by its dom_num largest firms. Used to decide which cells to suppress before publication; nothing is suppressed by the package.` | `trade_RAW` |

### trade_characteristics_p2

`n16_trade_characteristics_p2_<CT>.csv`: exporting scalers only (firms
exporting at t), by the breakdowns of characteristics: trade statistics
and the share of heavy exporters.

| Column | Definition | Needs (input) |
|:---|:---|:---|
| `year` | The year t of the row: the end of the three-year growth window t-3 to t. | `trade_RAW` |
| `sample` | The scalers the row describes, among the firms exporting at t (see ‘Samples’). | `trade_RAW` |
| `category` | The breakdown of the row (see ‘Categories’); ALL for all firms of the sample. | `trade_RAW` |
| `group` | The group within the breakdown, e.g. ‘size 10-19’ for category L3size_cat (see ‘Categories’). Breakdowns are taken at t-3, the start of the growth window. | `trade_RAW` |
| `firm_count` | Number of firms in the row. | `trade_RAW` |
| `median_L3exp_value` | Approximate median of exports of goods, EUR thousand at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `trade_RAW` |
| `median_exp_value` | Approximate median of exports of goods, EUR thousand at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `trade_RAW` |
| `median_L3exp_products` | Approximate median of number of different exported goods (6-digit HS codes) at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `trade_RAW` |
| `median_exp_products` | Approximate median of number of different exported goods (6-digit HS codes) at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `trade_RAW` |
| `median_L3exp_all_partners` | Approximate median of number of export destination countries at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `trade_RAW` |
| `median_exp_all_partners` | Approximate median of number of export destination countries at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `trade_RAW` |
| `median_L3exp_eu_partners` | Approximate median of number of export destination countries in the EU (EU membership of the year) at t-3, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `trade_RAW` |
| `median_exp_eu_partners` | Approximate median of number of export destination countries in the EU (EU membership of the year) at t, over the firms of the row (the mean of the five middle values, see ‘Medians’). | `trade_RAW` |
| `mean_L3exp_core_prod` | Mean of the share of the largest exported good (6-digit HS) in the firm’s exports at t-3, over the firms of the row. | `trade_RAW` |
| `mean_exp_core_prod` | Mean of the share of the largest exported good (6-digit HS) in the firm’s exports at t, over the firms of the row. | `trade_RAW` |
| `share_y4_exporter` | Share of first-time exporters: the firm exported for the first time in t-3 to t (unknown while the firm’s first year in the data lies in that window and it already exported then) among the firms of the row (0 to 1). | `trade_RAW` |
| `share_L3importer` | Share of importers at t-3 among the firms of the row (0 to 1). | `trade_RAW` |
| `share_importer` | Share of importers (imports of goods above zero) at t among the firms of the row (0 to 1). | `trade_RAW` |
| `share_HGX` | Share of heavy exporters among the turnover scalers: export growth over t-3 to t of at least half the turnover growth that makes a turnover scaler (HGX10 in the rows of the 10 % samples, HGX20 in those of the 20 % samples) among the firms of the row (0 to 1). | `trade_RAW` |
| `dom_<var>` | Dominance statistic of the row (only with config_scaleup(dominance = TRUE)): the share of the row’s total of ` (one column per variable in dom_vars) held by its dom_num largest firms. Used to decide which cells to suppress before publication; nothing is suppressed by the package.` | `trade_RAW` |

## Codes

A code in angle brackets is a pattern: `<scaler>_nonscaler_pool` stands
for `HGE20_nonscaler_pool`, `HGT10_nonscaler_pool` and so on.

### Scaler definitions

| Code | Meaning | Tables |
|:---|:---|:---|
| `HGE20` | Employment scaler: average annual employment growth above 20 % over t-3 to t, with 10 or more employees at t-3. | characteristics, transitions, evolutions, desc_predictors, regs_predictors, contribution, top_scalers, midcap, trade_characteristics |
| `HGE10` | As HGE20 with growth above 10 % a year. | characteristics, transitions, evolutions, desc_predictors, regs_predictors, contribution, top_scalers, midcap, trade_characteristics |
| `HGT20` | Turnover scaler: average annual turnover growth (national currency) above 20 % over t-3 to t, with 10 or more employees at t-3. | characteristics, transitions, evolutions, desc_predictors, regs_predictors, contribution, top_scalers, midcap, trade_characteristics |
| `HGT10` | As HGT20 with growth above 10 % a year. | characteristics, transitions, evolutions, desc_predictors, regs_predictors, contribution, top_scalers, midcap, trade_characteristics |
| `HGET20` | Employment or turnover scaler (HGE20 or HGT20). | characteristics, transitions, evolutions, desc_predictors, regs_predictors, contribution, top_scalers, midcap, trade_characteristics |
| `HGET10` | Employment or turnover scaler (HGE10 or HGT10). | characteristics, transitions, evolutions, desc_predictors, regs_predictors, contribution, top_scalers, midcap, trade_characteristics |
| `HGB20` | Employment and turnover scaler (HGE20 and HGT20). | characteristics |
| `HGB10` | Employment and turnover scaler (HGE10 and HGT10). | characteristics |
| `MHGE20` | Micro employment scaler: as HGE20 for firms with fewer than 10 employees at t-3. | characteristics, transitions, evolutions |
| `MHGT20` | Micro turnover scaler: as HGT20 for firms with fewer than 10 employees at t-3. | characteristics, transitions, evolutions |
| `f_<scaler>` | The firm’s first year as a scaler of this definition, e.g. f_HGET20. | characteristics, desc_predictors |
| `HGX20` | Heavy exporting turnover scaler: an HGT20 scaler whose exports grew over t-3 to t by at least half the turnover growth that makes an HGT20 scaler. | trade_characteristics |
| `HGX10` | The same for HGT10. | trade_characteristics |
| `HGNX20` | Light exporting turnover scaler: an HGT20 scaler whose exports grew less than that. | trade_characteristics |
| `HGNX10` | The same for HGT10. | trade_characteristics |

### Samples

| Code | Meaning | Tables |
|:---|:---|:---|
| `<scaler>` | The scalers of a definition (see ‘Scaler definitions’), with 10 to fewer than 250 employees at t-3 (fewer than 10 for MHGE20 / MHGT20). | characteristics, contribution, midcap, trade_characteristics |
| `<scaler>_nonscaler_pool` | The comparison group of a definition: firms that could have been scalers (10 to fewer than 250 employees at t-3, growth known) but are not. For MHGE20 / MHGT20: firms with fewer than 10 employees at t-3 that are not micro scalers. For HGB: firms that are neither HGE nor HGT scalers. | characteristics, midcap, trade_characteristics |
| `micro` | Firms with fewer than 10 employees at t-3. | characteristics, contribution |
| `non_micro_sme` | Firms with 10 to fewer than 250 employees at t-3. | characteristics |
| `non_micro_SMEs` | Firms with 10 to fewer than 250 employees at t-3. | contribution |
| `ALL` | All firms (in regs_predictors: all firms that could be scalers). | contribution, regs_predictors |
| `non<scaler>` | Firms that could have been scalers of the definition but are not (as \_nonscaler_pool), e.g. nonHGE20. | contribution |
| `entrants` | Firms that entered the market in t, t-1 or t-2. | contribution |
| `exiting` | Firms that left the data in t-2, t-1 or t (their last year in the data was t-3, t-2 or t-1). | contribution |
| `Young firms` | Firms 0 to 5 years old at t-3. | regs_predictors |
| `Small firms (< 50 employees)` | Firms with fewer than 50 employees at t-3. | regs_predictors |
| `<sector group>` | The firms of one sector group at t-3 (see the groups of L3tech_grad). | regs_predictors |
| `<scaler>_<index>_<cutoff>` | Top scalers: HGE20 or HGT20 scalers ranked by growth index (rel: relative growth x(t) / x(t-3) - 1; abs: absolute growth x(t) - x(t-3); bs: Birch-Schreyer, the absolute growth times x(t) / x(t-3)), keeping the ranks up to (top50: the 50 fastest; p1, p5, p10, p25: the fastest 1, 5, 10, 25 % of the ranked scalers). Ranked within the year, nationally; growth by acquisition is not ranked. | top_scalers, midcap |
| `<scaler>_ranked` | All ranked scalers of the year (the base of the cut-offs). | top_scalers |
| `<scaler> vs <scaler>_nonscaler_pool` | Scalers and their comparison group in one model. | midcap_hazard |

### Categories

The breakdowns (column `category`) and their groups (column `group`).

| Code | Meaning | Tables |
|:---|:---|:---|
| `ALL` | No breakdown: all firms of the sample (group ‘full sample’; ‘Total’ in desc_predictors). | all |
| `L3size_cat` | Size class by employment at t-3: size 0-9, size 10-19, size 20-49, size 50-99, size 100-249, size 250+. | all |
| `L3age_cat` | Age class at t-3: Young (0-5), Medium-age (6-10), Mature (11+) years. | all |
| `L3tech_grad` | Sector group at t-3, from the NACE division: Medium-high tech mfg, Medium-low tech mfg & extractive, Advanced services, Other services tradable, Education, social, health, Construction, Other services non-tradable. | all |
| `L3region_2d` | TL2 region at t-3 (the NUTS 2 code in EU countries). | characteristics, persistence, contribution, predictors, trade_characteristics |
| `L3typology_UR` | Urban/rural type of the TL3 region at t-3 (OECD access-to-cities typology): Large metropolitan region, Metropolitan region, Region near a metropolitan area, Region with/near a small-medium city, Remote region. | characteristics, persistence, contribution, predictors, top_scalers, trade_characteristics |
| `L3independent` | Independence at t-3: Independent, Affiliate (part of a business group). Read as ownership at t-3 only when ownership is recorded for each year: check_inputs() says whether it is. | characteristics, persistence, predictors, top_scalers, midcap, trade_characteristics |
| `L3foreign_owned` | Foreign ownership at t-3: Yes, No. Read as ownership at t-3 only when ownership is recorded for each year: check_inputs() says whether it is. | characteristics, persistence, top_scalers, trade_characteristics |
| `L3multiplant` | More than one plant at t-3: Yes, No. | characteristics, persistence, top_scalers, trade_characteristics |
| `L3reg_techgrad` | Region x sector group at t-3: ’\_’ (TL2 regions with few firms are merged into their TL1 region). | characteristics, contribution |
| `L3ind_a38` | Industry at t-3, OECD STAN A38 groups of NACE divisions (e.g. D26, D45T47). | characteristics, contribution |
| `L3size_age` | Small firms (10 to 49 employees) at t-3 by age: small_young (0 to 10 years), small_old (11 years and more). | characteristics, contribution, predictors, trade_characteristics |
| `L3exporter` | Exporter at t-3: Exporter, Non-exporter. | trade_characteristics, top_scalers, midcap (with a trade panel) |
| `L3sector_exporter` | Sector x exporter at t-3: manufact_export, manufact_not_export, tradable_serv_export, tradable_serv_not_export (manufacturing = the two tech mfg groups; tradable services = Advanced services and Other services tradable). | trade_characteristics |
| `L3digit_sect` | Digital intensity of the A38 industry at t-3: Low, Medium-low, Medium-high, High digital intensity. | trade_characteristics |

### Persistence classes

The classes of `FOLLOW`, `FOLLOW_othvar`, `LEAD` and `LEAD_othvar`.
Growth is measured over three years: t to t+3 for `FOLLOW`, t-6 to t-3
for `LEAD`.

| Code | Meaning | Tables |
|:---|:---|:---|
| `HG again` | High growth again in the three years after t: a scaler of the same definition at t+3 (FOLLOW); for FOLLOW_othvar, of the other variable’s definition. | transitions, evolutions |
| `HG` | Before: already high growth over t-6 to t-3 (LEAD). | evolutions |
| `Growing` | Grew by more than 10 % over the three years, without high growth. | transitions, evolutions |
| `Stable` | Changed by between -10 % and +10 % over the three years. | transitions, evolutions |
| `Partial reversal` | Fell by more than 10 % over t to t+3, but stayed above its level at t-3. | transitions, evolutions |
| `Full reversal` | Fell back to or below its level at t-3, the start of the growth window. | transitions, evolutions |
| `Shrinking` | Fell by more than 10 % over the three years (the other variable, and LEAD). | transitions, evolutions |
| `Entry` | Before: the firm was born after t-6, so it has no growth over t-6 to t-3 (LEAD). | evolutions |
| `Missing info` | Growth over the three years unknown, e.g. the firm left the data or a value is missing. | transitions, evolutions |
| `Acquisition` | The firm exited by acquisition in t to t+2 (needs exit_acq). | transitions, evolutions |
| `Aggregated` | Rows of evolutions_p1 with 5 scalers or fewer are merged into one row per group, with every class ‘Aggregated’. | evolutions |

### Scaler types

| Code | Meaning | Tables |
|:---|:---|:---|
| `Strategic (productivity)` | At t-3 in the top quartile of its NACE division and year for MFP only. | desc_predictors |
| `Strategic (capital)` | At t-3 in the top quartile for capital intensity (tangible fixed assets over turnover) only. | desc_predictors |
| `Strategic (labour)` | At t-3 in the top quartile for the average wage only. | desc_predictors |
| `Strategic (mixed)` | At t-3 in the top quartile for more than one of the three. | desc_predictors |
| `Transformational` | In none of the top quartiles, but MFP or gross profit (value added minus labour costs) grew over t-3 to t. | desc_predictors |
| `Expansionist` | In none of the top quartiles, and neither MFP nor gross profit grew. | desc_predictors |
| `Missing info` | A quartile or MFP growth is unknown, and none of the known quartiles is the top one. | desc_predictors |
| `<50 year-sector N` | Missing info because the division and year have fewer than 50 firms with the value, too few for quartiles. | desc_predictors |
| `Unclassified` | None of the rules apply. | desc_predictors |
| `creation` | Firms whose variable grew over t-3 to t. | contribution_p1 |
| `destruction` | Firms whose variable fell or did not change over t-3 to t. | contribution_p1 |

### Regression terms

| Code | Meaning | Tables |
|:---|:---|:---|
| `L3q4_MFP_d` | 1 if MFP at t-3 is in the top quartile of the firm’s NACE division and year (model 1). | regs_predictors |
| `q4_MFP_gr_d` | 1 if MFP growth over t-3 to t is in the top quartile of the division and year (model 2). | regs_predictors |
| `L3q4_avg_wage_d` | 1 if the average wage at t-3 is in the top quartile (model 3). | regs_predictors |
| `L3q4_phys_assets_d` | 1 if capital intensity at t-3 is in the top quartile (model 3). | regs_predictors |
| `_cons` | The constant. | regs_predictors |
| `<level>.<control>` | A control (controls = yes) for one level of L3age_cat (0, 6, 11), L3size_cat (10, 20, 50, 100) or L3region_2d (the regions numbered in the sort order of their codes). A ‘b’ after the level, e.g. 0b.L3age_cat, marks the base level, left out of the estimation (b = 0); an ‘o’, e.g. 20o.L3size_cat, a level omitted because no firm of the estimation has it or it duplicates other terms (b = 0). | regs_predictors |
| `o.<term>` | A predictor omitted from the estimation because it does not vary or duplicates other terms (b = 0), e.g. o.L3q4_avg_wage_d. | regs_predictors |
| `(Intercept)` | The constant. | midcap_hazard |
| `scaler` | 1 for the scalers, 0 for their comparison group: the scaler effect. | midcap_hazard |
| `log_employment` | Logarithm of employment in the year before. | midcap_hazard |
| `employment_growth1y` | Employment growth over the year before. | midcap_hazard |
| `log_turnover_per_employee` | Logarithm of turnover per employee in the year before. | midcap_hazard |
| `independent` | 1 if independent in the year before (needs independent). | midcap_hazard |
| `exporter` | 1 if exporting in the year before (with a trade panel). | midcap_hazard |
| `young` | 1 if 0 to 5 years old in the year before. | midcap_hazard |
| `step` | Years since entry into the risk set. | midcap_hazard |
| `step_sq` | step squared. | midcap_hazard |
| `trend` | A linear calendar-year trend. | midcap_hazard |

### Mid-cap definitions

Money thresholds are nominal, in EUR; the data are firm-level (the legal
definitions add up linked enterprises).

| Code | Meaning | Tables |
|:---|:---|:---|
| `employment_250` | Mid-cap from 250 employees, large from 3,000 employees. | midcap |
| `sme_exit` | Leaving the SME category (Recommendation 2003/361/EC): 250 or more employees, or turnover above EUR 50 m and balance sheet (total assets) above EUR 43 m; large from 3,000 employees. | midcap |
| `small_midcap` | EU small mid-cap (Recommendation (EU) 2025/1099): above the SME ceilings, with fewer than 750 employees and turnover of at most EUR 150 m or a balance sheet of at most EUR 129 m; above that, large. | midcap |
| `from_t-3` | Every year from entry into the risk set at t-3. | midcap_hazard |
| `after_window` | Only the years after the growth window (t+1 on) of firms that had not crossed by t. | midcap_hazard |
