# Dominance-rule concentration share (disclosure-control statistic)

The share of the total held by the `n` largest units — the statistic of
the (n, k) dominance rule of statistical disclosure control. Missing
values are treated as `0` when accumulating and sort last (never among
the "top" units). Returns `NA` if the group has fewer than `n` units, or
if the group's total is `0`.

## Usage

``` r
dominance_share(x, n)
```

## Arguments

- x:

  A numeric vector (the values within one group, e.g. `employment` or
  `turnover`).

- n:

  Number of largest units (`dominance_n` in
  [`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md)).

## Value

A single numeric value in `[0, 1]`, or `NA`.
