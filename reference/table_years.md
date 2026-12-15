# The years each table covers

Most tables cover every year of the data from the fourth on (a scaler is
defined over the three years t-3 to t). Four tables cover selected
years, set by `config_scaleup(analysis_years = )`:

## Usage

``` r
table_years(
  config,
  first_year,
  last_year,
  table = c("transitions", "evolutions", "contribution", "regressions")
)
```

## Arguments

- config:

  A `scaleup_config` from
  [`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md).

- first_year, last_year:

  The first and last year of the panel.

- table:

  `"transitions"`, `"evolutions"`, `"contribution"` or `"regressions"`.

## Value

An integer vector of years (empty if none).

## Details

|                       |                                    |             |
|-----------------------|------------------------------------|-------------|
| Table                 | Year t                             | Data needed |
| transitions           | the cohort of scalers followed     | t-3 to t+3  |
| evolutions (p1, p2)   | the cohort of scalers followed     | t-6 to t+3  |
| contribution (p1, p2) | the end of the window t-3 to t     | t-3 and t   |
| regs_predictors       | the year of the dependent variable | t-3 and t   |

With `analysis_years = "all"` (the default) every year t whose data are
in the panel; with a vector of years, those of them; with `"original"`
the years of the original design: transitions 2014-2016 (if the panel
starts by 2013 and ends in 2017 or later and spans 6 years), evolutions
2017 (if the panel ends in 2020 or later and spans 9 years),
contribution 2014, 2017, 2019, 2020 and 2021 (those with t-3 and t in
the panel), regressions 2014, 2017 and 2020.

## Examples

``` r
cfg <- config_scaleup(country = "FR", input_dir = tempdir(), output_dir = tempdir(),
                      nace_revision = "2")
table_years(cfg, 2010, 2022, "transitions")
#> [1] 2013 2014 2015 2016 2017 2018 2019
table_years(cfg, 2010, 2022, "evolutions")
#> [1] 2016 2017 2018 2019
```
