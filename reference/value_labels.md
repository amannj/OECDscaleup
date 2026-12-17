# Value-label maps of the coded category variables

The package keeps only the variables whose codes are compared with
specific numbers elsewhere in the logic (`age_cat`, `size_cat`,
`tech_grad`, plus the classification codes in
[`compute_persistence()`](https://amannj.github.io/OECDscaleup/reference/compute_persistence.md)
and
[`compute_predictors()`](https://amannj.github.io/OECDscaleup/reference/compute_predictors.md))
as integers with a label map here; every other category (`sector_1d`,
`region_2d`, `ind_a38`, `reg_techgrad`, `size_age`, `typology_UR`) is
kept as a plain character string throughout, since nothing ever compares
them to a specific hardcoded value.

## Usage

``` r
value_labels
```

## Details

`multiplant`, `independent`, and `foreign_owned` are a deliberate
dual-use case: they stay `0`/`1` numeric throughout (so they can be
averaged into `share_*` columns), and are only mapped to
`"Yes"`/`"No"`/`"Affiliate"`/ `"Independent"` where they are used as a
grouping category rather than an outcome. In the stored .dta panel the
coded variables carry these labels.
