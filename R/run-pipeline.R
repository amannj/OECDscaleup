#' Run the full Scale-Up pipeline, reading and writing files on disk
#'
#' Reads the raw
#' inputs from `config$input_dir`, runs [build_accounts_indicators()] followed
#' by the four independent downstream stages ([compute_characteristics()],
#' [compute_persistence()], [compute_contribution()], [compute_predictors()]),
#' and writes every output CSV to `config$output_dir` plus the intermediate
#' panel `accounts_indicators_<country>` back to `config$input_dir`, in the
#' format of `base_financials` (`.dta`, or `.csv` with its schema).
#'
#' This is the only function in the package that performs file I/O; every
#' `compute_*()`/`build_*()` function is a pure, directly-testable
#' data-frame-in-data-frame-out transformation.
#' Call the pure functions directly if you already have the inputs loaded in
#' R.
#'
#' The regional typology and the exchange rates are the package's
#' [tl3_typology] (for `config$tl_classification`) and [exchange_rates],
#' unless a `tl3_typology` or `exchange_rates` file is in `config$input_dir`.
#'
#' Each input may be a Stata `.dta` file or a `.csv` file with a schema of
#' its column types (see [write_input_schema()]); a file in both formats
#' stops the run.
#'
#' @param config A `scaleup_config` from [config_scaleup()].
#' @return Invisibly, a named list of every non-`NULL` output table produced
#'   (the same tables written to `config$output_dir`).
#' @export
run_scaleup_pipeline <- function(config) {
  dir <- config$input_dir
  base_financials_path <- require_input(dir, paste0("base_financials_", config$country))
  base_financials <- read_input(base_financials_path)
  plants_raw <- read_optional_input(dir, paste0("plants_RAW_", config$country))
  exchange_rates <- read_optional_input(dir, "exchange_rates")
  tl3_typology <- read_optional_input(dir, "tl3_typology")

  accounts_indicators <- build_accounts_indicators(
    config, base_financials,
    plants_raw = plants_raw, exchange_rates = exchange_rates, tl3_typology = tl3_typology,
    storage_types = input_storage_types(base_financials_path)
  )
  # R lets garbage grow to a multiple of the live data before it collects, so
  # the raw input, if kept, raises the peak memory of every later stage
  rm(base_financials, plants_raw)
  write_panel(accounts_indicators, dir, paste0("accounts_indicators_", config$country),
              if (is_csv(base_financials_path)) "csv" else "dta")

  characteristics <- compute_characteristics(config, accounts_indicators)
  persistence <- compute_persistence(config, accounts_indicators)
  contribution <- compute_contribution(config, accounts_indicators)
  predictors <- compute_predictors(config, accounts_indicators)

  outputs <- list(characteristics = characteristics)
  outputs <- c(outputs, persistence)
  outputs <- c(outputs, contribution)
  outputs <- c(outputs, predictors)
  outputs <- outputs[!vapply(outputs, is.null, logical(1))]

  for (name in names(outputs)) {
    out_path <- file.path(config$output_dir, sprintf("n13_%s_%s.csv", name, config$country))
    utils::write.csv(outputs[[name]], out_path, row.names = FALSE, na = "")
  }

  invisible(outputs)
}

#' Run the trade package, reading and writing files on disk
#'
#' Reads `base_financials_<country>`,
#' `trade_RAW_<country>` and (if present) `plants_RAW_<country>`,
#' `exchange_rates` and `tl3_typology` (`.dta`, or `.csv` with a schema; else the package's
#' [exchange_rates] and [tl3_typology]) from `config$input_dir`; runs
#' [build_trade_accounts_indicators()] and [compute_trade_characteristics()];
#' writes `trade_accounts_indicators_<country>` (in the format of
#' `base_financials`) to `config$input_dir` and
#' `n16_trade_characteristics_p1_<country>.csv` / `..._p2_...` to
#' `config$output_dir`. The second package ([run_scaleup_pipeline()]) is not
#' needed first: the trade package builds its own panel.
#'
#' @param config A `scaleup_config` from [config_scaleup()].
#' @return Invisibly, a list with the `p1` and `p2` tables.
#' @export
run_trade_pipeline <- function(config) {
  dir <- config$input_dir
  bf_path <- require_input(dir, paste0("base_financials_", config$country))
  trade_path <- require_input(dir, paste0("trade_RAW_", config$country))
  trade_ai <- build_trade_accounts_indicators(
    config, read_input(bf_path), read_input(trade_path),
    plants_raw = read_optional_input(dir, paste0("plants_RAW_", config$country)),
    exchange_rates = read_optional_input(dir, "exchange_rates"),
    tl3_typology = read_optional_input(dir, "tl3_typology"),
    storage_types = input_storage_types(bf_path),
    trade_storage_types = input_storage_types(trade_path)
  )
  write_panel(trade_ai, dir, paste0("trade_accounts_indicators_", config$country),
              if (is_csv(bf_path)) "csv" else "dta")
  out <- compute_trade_characteristics(config, trade_ai)
  for (p in names(out)) {
    utils::write.csv(out[[p]], file.path(config$output_dir, sprintf("n16_trade_characteristics_%s_%s.csv", p, config$country)),
                     row.names = FALSE, na = "")
  }
  invisible(out)
}
