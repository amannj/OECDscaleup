# Output codes: the codes used in the output tables

The values of the code columns of the output tables (see
[output_dictionary](https://amannj.github.io/OECDscaleup/reference/output_dictionary.md)):
scaler definitions, samples, categories (breakdowns) and their groups,
persistence classes, scaler types, regression terms and mid-cap
definitions. A code in angle brackets is a pattern, e.g.
`<scaler>_nonscaler_pool` for `HGE20_nonscaler_pool`.

## Usage

``` r
output_codes
```

## Format

A data frame with one row per field and code:

- field:

  What the code is: `"scaler definition"`, `"sample"`, `"category"`,
  `"persistence class"`, `"scaler type"`, `"contribution type"`,
  `"regression term"`, `"mid-cap definition"` or `"hazard window"`.

- code:

  The code as it appears in the tables.

- meaning:

  What it means.

- tables:

  The tables that use it.

## Source

Built by `data-raw/output_dictionary.R`; a test checks that every code
the pipelines write is documented.
