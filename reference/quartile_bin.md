# Grouped equal-frequency quartile bins

Thin wrapper around
[`statar::xtile()`](https://rdrr.io/pkg/statar/man/xtile.html)
documenting the contract this package relies on: `NA` in, `NA` out;
non-missing values split into `n` groups of (approximately) equal size,
numbered `1..n`. Callers are responsible for applying this only within
already-grouped data (this package additionally imposes a minimum group
size of 50 before calling this at all — see
[`compute_predictors()`](https://amannj.github.io/OECDscaleup/reference/compute_predictors.md)).

## Usage

``` r
quartile_bin(x, n = 4)
```

## Arguments

- x:

  A numeric vector.

- n:

  Number of equal-frequency bins (default `4`, i.e. quartiles).

## Value

An integer vector of bin numbers `1..n` (or `NA`).

## Details

The bins follow the percentile definition of
[`percentile_type2()`](https://amannj.github.io/OECDscaleup/reference/percentile_type2.md)
(`quantile(type = 2)`). They depend on the stored precision of the
input, so the predictors are binned as stored (`float`, see
`as_float32()`).
