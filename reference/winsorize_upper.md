# Winsorize the upper tail to `NA`

`x` is set to `NA` wherever it exceeds its own 99th percentile (see
[`percentile_type2()`](https://amannj.github.io/OECDscaleup/reference/percentile_type2.md));
values at or below the 99th percentile, and missing values, are returned
unchanged.

## Usage

``` r
winsorize_upper(x, upper_prob = 0.99)
```

## Arguments

- x:

  A numeric vector.

- upper_prob:

  Upper percentile threshold (default `0.99`).

## Value

A numeric vector the same length as `x`.
