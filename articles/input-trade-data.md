# Trade input data: trade_transactions

The trade extension
([`run_trade()`](https://amannj.github.io/OECDscaleup/reference/run_trade.md))
adds firm-level international trade in goods to the baseline. It reads
the input files of the baseline, `baseline_financials_<CTY>` and, if
present, `baseline_plants_<CTY>` (see [Baseline input
data](https://amannj.github.io/OECDscaleup/articles/input-data.md)),
plus one trade file. The same information is in the package dataset
`variable_dictionary`
([`?variable_dictionary`](https://amannj.github.io/OECDscaleup/reference/variable_dictionary.md)).
`check_inputs(cfg)` also checks `trade_transactions_<CTY>` when it is in
`input_dir`.

## File

`trade_transactions_<CTY>.dta`, or `trade_transactions_<CTY>.csv` with
its schema (see [Baseline input data: CSV
files](https://amannj.github.io/OECDscaleup/articles/input-data.html#csv-files);
`prod_code` and `code_destin` are `string`), in `config$input_dir`,
where `<CTY>` is the ISO3 country code given to
[`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md).
It holds transaction-level international trade in goods statistics
(ITGS): one row per firm, year, flow (import or export), destination
country and 8-digit CN product.

## General rules

1.  **Missing values** are coded `.` in numeric variables and `"."` in
    string variables. The package also reads an empty string as missing.
2.  **`trade_value` is in EUR thousand.** Values in euros are declared
    with `config_scaleup(trade_monetary_unit = "EUR")`, and the build
    divides them by 1000. This is the monetary unit of the trade
    extension; the baseline has its own, `monetary_unit`. (For PRT and
    HUN, which delivered euros in earlier rounds, `"EUR"` is the
    default.)
3.  **Non-euro countries** deliver `trade_value` in EUR thousand too,
    like the money variables of the baseline. For the export growth of
    the heavy and light exporting scalers, the build converts exports to
    national currency with the same annual average exchange rates as
    turnover (see [Get started:
    configuration](https://amannj.github.io/OECDscaleup/articles/OECDscaleup.html#configuration)),
    so that growth does not move with the exchange rate.
4.  **Partner countries** (`code_destin`) are ISO3 codes, for example
    `DEU` for Germany and `GRC` for Greece.
5.  Definitions follow the Eurostat compilers’ manual for international
    trade in goods statistics (ITGS) ([Eurostat
    2022](#ref-eurostat2022itgs)).

## Variables

All the variables of `trade_transactions` are must-have: the trade build
stops if one is missing. The column “Source” names the statistics a
variable usually comes from: ITGS = international trade in goods
statistics ([Eurostat 2022](#ref-eurostat2022itgs)). The full references
are listed under [References](#references).

Full-width view

[TABLE]

The trade build
([`aggregate_trade_flows()`](https://amannj.github.io/OECDscaleup/reference/aggregate_trade_flows.md)
and
[`build_trade_indicator_panel()`](https://amannj.github.io/OECDscaleup/reference/build_trade_indicator_panel.md))
collapses the transactions to one row per firm and year and merges them
onto `baseline_financials`:

- `exp_value`, `imp_value`: total exports and imports (EUR thousand);
  `exporter`, `importer`: 1 for a positive value;
- `exp_all_partners`, `exp_eu_partners`: number of export destinations,
  all and in the EU;
- `exp_products`, `imp_products`: number of 6-digit products;
  `exp_core_prod`, `imp_core_prod`: share of the largest product;
- `y4_exporter`: first-time exporters over *t*-3 to *t*;
- `HGX10`, `HGX20`, `HGNX10`, `HGNX20`: turnover scalers whose export
  growth is at least (heavy exporting) or less than (light exporting)
  half the turnover growth that makes a turnover scaler;
- `sector_exporter`, `digit_sect`: sector group by export status, and by
  the digital intensity of the industry.

Import partner countries are not part of the data, so there are no
import partner counts.

## References

Eurostat. 2022. *European Business Statistics Compilers’ Manual for
International Trade in Goods Statistics, Detailed Data*. Publications
Office of the European Union.
<https://ec.europa.eu/eurostat/web/products-manuals-and-guidelines/-/ks-gq-22-008>.
