# Country-specific settings

Four country lists set defaults of the build that depend on the national
data source (steps 6, 8 and 17 of
[`build_indicator_panel()`](https://amannj.github.io/OECDscaleup/reference/build_indicator_panel.md)):
which countries deliver money in euros, which have a national currency
other than the euro, and where small TL2 regions are merged. Countries
are ISO3 codes. A new country is added by editing these lists.

## Usage

``` r
country_settings
```

## Format

A named list with four character vectors:

- rescale_to_thousands:

  Countries whose raw financial variables are supplied in EUR and
  divided by 1000, unless the configuration says otherwise
  ([`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md)'s
  `monetary_unit`): `PRT, ESP, ROU, SVN, HUN`.

- non_euro:

  Countries with a national currency other than the euro: their turnover
  is converted back to national currency with the exchange rates (see
  `exchange_rates` in
  [`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md))
  before growth is computed, so that growth does not move with the
  exchange rate: `DNK, HUN, ROU, CAN, HRV`.

- aggregate_small_regions:

  Countries where TL2 regions with a thin count of HGET10 scalers get
  coarsened up to the TL1 level: `AUT, CAN, HUN, ITA, NLD, ESP, ROU`.

- trade_values_in_eur:

  Trade extension: countries whose `trade_value` is supplied in EUR and
  divided by 1000, unless the configuration says otherwise
  ([`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md)'s
  `trade_monetary_unit`): `PRT, HUN`.
