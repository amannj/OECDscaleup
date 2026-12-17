# Write a schema for CSV input files

A CSV input file comes with a schema, `<file>_schema.csv`: one row per
column of the file, with columns `variable` (the column name) and `type`
(`numeric`, `integer` or `string`). The package reads the CSV file with
these types, so that codes keep their leading zeros and letters, and
numbers are numbers. `write_input_schema()` writes the schema next to
each data file, as a template to check:

## Usage

``` r
write_input_schema(
  config,
  datasets = c("baseline_financials", "baseline_plants", "trade_transactions"),
  dir = config$input_dir,
  overwrite = FALSE
)
```

## Arguments

- config:

  A `scaleup_config` from
  [`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md).

- datasets:

  The files to write a schema for: any of `"baseline_financials"`,
  `"baseline_plants"`, `"trade_transactions"`.

- dir:

  The folder of the data files; by default `config$input_dir`.

- overwrite:

  Replace a schema that is already there.

## Value

Invisibly, the paths of the schemas written.

## Details

- if the CSV file is already in `dir`, one row per column of the file,
  with the type of the
  [variable_dictionary](https://amannj.github.io/OECDscaleup/reference/variable_dictionary.md)
  where the column is in it and `string` otherwise (a message lists
  those columns: check their type);

- otherwise, one row per variable of the dictionary for that file.

CSV files are comma-separated, with a decimal point, no thousands
separator, UTF-8, and missing values written as an empty field, `.` or
`NA`.

## Examples

``` r
dir <- tempfile(); dir.create(dir)
cfg <- config_scaleup(country = "FRA", input_dir = dir, output_dir = dir, nace_revision = "2")
p <- write_input_schema(cfg, "baseline_financials")
head(read.csv(p))
#>     variable    type
#> 1        idf numeric
#> 2       year numeric
#> 3 birth_year numeric
#> 4        age numeric
#> 5       exit numeric
#> 6   exit_acq numeric
```
