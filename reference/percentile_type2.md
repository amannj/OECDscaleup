# Percentile, Hyndman & Fan "Type 2"

The percentiles used for winsorizing and trimming are those of R's
`quantile(type = 2)` (Hyndman & Fan 1996: the inverse of the empirical
distribution function, averaging at discontinuities) — *not* R's default
`type = 7`. Used instead of bare
[`stats::quantile()`](https://rdrr.io/r/stats/quantile.html) wherever a
1st or 99th percentile is computed for winsorizing or trimming.

## Usage

``` r
percentile_type2(x, probs)
```

## Arguments

- x:

  A numeric vector.

- probs:

  A numeric vector of probabilities in `[0, 1]`.

## Value

A named numeric vector of the requested percentiles.
