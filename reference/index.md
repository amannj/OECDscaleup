# Package index

## Configuration and input checks

- [`config_scaleup()`](https://amannj.github.io/OECDscaleup/reference/config_scaleup.md)
  : Configuration of a country's run
- [`table_years()`](https://amannj.github.io/OECDscaleup/reference/table_years.md)
  : The years each table covers
- [`check_inputs()`](https://amannj.github.io/OECDscaleup/reference/check_inputs.md)
  : Check the input data against the variable dictionary
- [`write_input_schema()`](https://amannj.github.io/OECDscaleup/reference/write_input_schema.md)
  : Write a schema for CSV input files
- [`country_settings`](https://amannj.github.io/OECDscaleup/reference/country_settings.md)
  : Country-specific settings

## Baseline

The indicator panel and the baseline tables, from files or step by step.

- [`run_baseline()`](https://amannj.github.io/OECDscaleup/reference/run_baseline.md)
  : Run the baseline, reading and writing files on disk
- [`build_indicator_panel()`](https://amannj.github.io/OECDscaleup/reference/build_indicator_panel.md)
  : Build the firm-year analytical panel and its derived indicators
- [`compute_characteristics()`](https://amannj.github.io/OECDscaleup/reference/compute_characteristics.md)
  : Descriptive characteristics of scaler and non-scaler populations
- [`compute_persistence()`](https://amannj.github.io/OECDscaleup/reference/compute_persistence.md)
  : Growth trajectories before/after a scaling event ("transitions" and
  "evolutions")
- [`compute_contribution()`](https://amannj.github.io/OECDscaleup/reference/compute_contribution.md)
  : Job/turnover creation-destruction accounting by firm sample
- [`compute_predictors()`](https://amannj.github.io/OECDscaleup/reference/compute_predictors.md)
  : Classify scalers by pre-period predictor quartile and regress
  scaling on them

## High-growth scalers

The fastest-growing scalers and scalers growing into mid-caps.

- [`run_high_growth_scalers()`](https://amannj.github.io/OECDscaleup/reference/run_high_growth_scalers.md)
  : Run the high-growth scalers (top scalers, scalers to mid-caps) from
  files
- [`compute_top_scalers()`](https://amannj.github.io/OECDscaleup/reference/compute_top_scalers.md)
  : Top scalers: the fastest-growing high-growth firms
- [`compute_midcap_crossings()`](https://amannj.github.io/OECDscaleup/reference/compute_midcap_crossings.md)
  : Scalers to mid-caps: crossings into mid-cap status

## Trade extension

Firm-level international trade in goods.

- [`run_trade()`](https://amannj.github.io/OECDscaleup/reference/run_trade.md)
  : Run the trade extension, reading and writing files on disk

- [`aggregate_trade_flows()`](https://amannj.github.io/OECDscaleup/reference/aggregate_trade_flows.md)
  : Collapse transaction-level trade data to a firm-year panel

- [`build_trade_indicator_panel()`](https://amannj.github.io/OECDscaleup/reference/build_trade_indicator_panel.md)
  :

  Build the trade extension's firm-year panel (`trade_indicator_panel`)

- [`compute_trade_characteristics()`](https://amannj.github.io/OECDscaleup/reference/compute_trade_characteristics.md)
  : Characteristics of exporting and non-exporting scalers (trade
  extension)

## Confidentiality statistics

- [`dominance_share()`](https://amannj.github.io/OECDscaleup/reference/dominance_share.md)
  : Dominance-rule concentration share (disclosure-control statistic)
- [`approx_median()`](https://amannj.github.io/OECDscaleup/reference/approx_median.md)
  : Disclosure-safe "approximate median" (average of 5 central sorted
  values)

## Data

- [`variable_dictionary`](https://amannj.github.io/OECDscaleup/reference/variable_dictionary.md)
  : Variable dictionary of the input data
- [`output_dictionary`](https://amannj.github.io/OECDscaleup/reference/output_dictionary.md)
  : Output dictionary: every column of every output table
- [`output_codes`](https://amannj.github.io/OECDscaleup/reference/output_codes.md)
  : Output codes: the codes used in the output tables
- [`example_scaleup_data()`](https://amannj.github.io/OECDscaleup/reference/example_scaleup_data.md)
  : Simulate example input data
- [`tl3_typology`](https://amannj.github.io/OECDscaleup/reference/tl3_typology.md)
  : OECD regional typology of small (TL3) regions
- [`exchange_rates`](https://amannj.github.io/OECDscaleup/reference/exchange_rates.md)
  : Annual average euro exchange rates
