# OECDscaleup 0.2.0.9000 (development version)

The development version, on the default branch `ScalerAnalysis`.

- **One package for the routines that were separate before.** The trade
  package (firm-level trade in goods: exporters, importers and exporting
  scalers) runs from the same package and the same configuration
  (`run_trade_pipeline()`).
- **New scaler analysis.** The fastest-growing scalers
  (`compute_top_scalers()`) and scalers growing into mid-caps
  (`compute_midcap_transitions()`), run from files by
  `run_scaler_analysis()`.
- **Documentation.** The variable dictionary of the input data as a dataset
  (`variable_dictionary`) and two articles on the input variables;
  `check_inputs()` checks a country's files before a run, including
  whether ownership is recorded for each year; a step-by-step walkthrough
  of the whole analysis on simulated data (`example_scaleup_data()`), for
  readers new to the package, that explains every table and sample, with a
  diagram of the workflow; an
  article on the output tables, with every column and code
  (`output_dictionary`, `output_codes`).
- **Reference data.** The OECD regional typology of the TL2024 territorial
  classification (version of 20 November 2026), with TL2021 still available
  (`config_scaleup(tl_classification = "TL2021")`), and euro exchange rates
  for 2008-2025 ship with the package and are used unless files in the input
  folder replace them. See the versions in `vignette("input-data")`.
- **Analysis years follow the data.** Transitions, evolutions, contribution
  and the predictor regressions cover every year the data allow, instead of
  the years fixed in the original design; `config_scaleup(analysis_years =
  "original")` keeps those years (`table_years()` lists them). The
  evolution tables get a `year` column, the cohort.
- **Input files in .dta or .csv.** Each input file may be a `.dta` file
  or a CSV file with a schema of its column types
  (`write_input_schema()` drafts it); the indicator panel is written in the
  format of the inputs.
- **Performance.** A panel of 8 million firm-years runs in about 15 minutes
  with under 20 GB of memory.
- `config_scaleup()` now requires `nace_revision`, the NACE revision of the
  sector codes (`"2"` or `"2.1"`).
- Some indicator computations were revised, so results can differ from
  version 0.1.0.

# OECDscaleup 0.1.0

The translation to R of the OECD Scale Up routines written in Stata (the
"Second Package", version 1.3): `build_accounts_indicators()`,
`compute_characteristics()`, `compute_persistence()`,
`compute_contribution()` and `compute_predictors()`, run from files by
`run_scaleup_pipeline()`. The results were checked table by table against
those of the original routines. This version is kept on the branch
`Stata-to-R`.
