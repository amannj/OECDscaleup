#' Configuration of a country's run
#'
#' Constructs and validates the configuration shared by every pipeline stage,
#' passed to every function of the package.
#'
#' @param country ISO 3166-1 alpha-3 country code (three letters, e.g.
#'   `"FRA"`). It names the input and output files (`<CTY>` in the file names
#'   of the documentation) and selects the country-specific defaults of
#'   [country_settings].
#' @param input_dir Folder holding `baseline_financials_<CTY>` (and
#'   `baseline_plants_<CTY>` if available), as `.dta` files or `.csv` files
#'   with a schema ([write_input_schema()]). Must already exist.
#' @param output_dir Folder the final CSV outputs and logs are written to.
#'   Must already exist.
#' @param dominance Logical; if `TRUE`, every output table gains `dom_<var>`
#'   disclosure-control columns for each variable in `dominance_vars`. Default
#'   `FALSE`.
#' @param dominance_vars Character vector of variables the dominance ratio is
#'   computed on (only used if `dominance = TRUE`). Default
#'   `c("employment", "turnover")`.
#' @param dominance_n Number of top units defining the dominance ratio (e.g. `2`
#'   means "share held by the 2 largest firms"). Default `2`.
#' @param nace_revision Required. The NACE revision of the sector codes
#'   (`sector_1d`, `sector_2d`, `sector_3d`) in `baseline_financials`: `"2"` (NACE
#'   Rev. 2) or `"2.1"` (NACE Rev. 2.1, used for statistics from reference
#'   year 2025). The pipeline's sector rules are written for Rev. 2; Rev. 2.1
#'   codes are converted to Rev. 2 first. The build stops if the codes do not
#'   match the declared revision (a section letter that does not belong to its
#'   division, division 45 in Rev. 2.1, section V in Rev. 2).
#' @param nace_rev21_from For a panel coded in Rev. 2 up to some year and in
#'   Rev. 2.1 after: the first year in Rev. 2.1 (with `nace_revision = "2"`).
#'   `NULL` (the default): one revision for every year.
#' @param monetary_unit The monetary unit of the money variables of the
#'   baseline (`baseline_financials`): `"EUR thousand"` (as the variable
#'   dictionary asks) or `"EUR"` (divided by 1000 on input). `NULL` (the
#'   default): EUR for the countries in `country_settings$rescale_to_thousands`,
#'   EUR thousand otherwise. The build stops when turnover per employee does
#'   not fit EUR thousand after this step.
#' @param trade_monetary_unit The monetary unit of the trade extension
#'   (`trade_value` in `trade_transactions_<CTY>`): `"EUR"` (divided by
#'   1000) or `"EUR thousand"`. `NULL` (the default): EUR for the countries
#'   in `country_settings$trade_values_in_eur`, EUR thousand otherwise. Each
#'   extension with data of its own has its own `<extension>_monetary_unit`.
#' @param tl_classification The OECD territorial classification of the region
#'   codes (`region_2d`, `region_3d`): `"TL2024"` (the default; NUTS 2024 for
#'   EU countries) or `"TL2021"` (NUTS 2021). It selects the regional typology
#'   of [tl3_typology]; see `vignette("input-data")`.
#' @param analysis_years The reference years t of the tables that follow
#'   firms over time (transitions, evolutions, contribution, the predictor
#'   regressions), which need data from years before and after t. A scaler in
#'   year t grew over t-3 to t, so t-3 must be in the data; following it up
#'   also needs t+3. `"all"` (the default): every year the data allow, see
#'   [table_years()]. `"fixed"`: transitions 2014-2016, evolutions 2017,
#'   contribution 2014, 2017 and 2019-2021, regressions 2014, 2017 and 2020,
#'   where the data allow. Or a vector of years, each used where the data
#'   allow it. For panels that run past 2021, `"all"` is preferred, as
#'   otherwise the most recent years are not evaluated.
#' @param tl3_typology The OECD regional typology of TL3 regions used for the
#'   urban/rural breakdown. `NULL` (the default): the package's [tl3_typology]
#'   (TL2024 territorial correspondence table). Or another table: a data
#'   frame, or the path of a `.dta` file or of a `.csv` file with a schema,
#'   with the columns `region_3d` and `typology_access_cities` (and
#'   `classification`, to select `tl_classification`).
#' @param exchange_rates The annual average euro exchange rates of the
#'   non-euro countries. `NULL` (the default): the package's [exchange_rates].
#'   Or another table: a data frame, or the path of a `.dta` file or of a
#'   `.csv` file with a schema, with the columns `year`, `country` (ISO3)
#'   and `rate` (national currency per euro).
#'
#' @return An object of class `scaleup_config`.
#' @export
#'
#' @examples
#' \dontrun{
#' cfg <- config_scaleup(
#'   country = "FRA",
#'   input_dir = "V:/SCALE_UP/DTA/",
#'   output_dir = "V:/SCALE_UP/TMP/",
#'   nace_revision = "2",
#'   dominance = FALSE
#' )
#' }
config_scaleup <- function(country,
                            input_dir,
                            output_dir,
                            nace_revision,
                            nace_rev21_from = NULL,
                            dominance = FALSE,
                            dominance_vars = c("employment", "turnover"),
                            dominance_n = 2,
                            monetary_unit = NULL,
                            trade_monetary_unit = NULL,
                            tl_classification = "TL2024",
                            analysis_years = "all",
                            tl3_typology = NULL,
                            exchange_rates = NULL) {
  if (!is.character(country) || length(country) != 1 || !grepl("^[A-Za-z]{3}$", country)) {
    rlang::abort(
      "`country` must be a single ISO 3166-1 alpha-3 country code (three letters, e.g. \"FRA\").",
      class = "OECDscaleup_config_error"
    )
  }
  if (!is.character(input_dir) || length(input_dir) != 1 || !dir.exists(input_dir)) {
    rlang::abort(
      sprintf("`input_dir` does not exist: %s", input_dir),
      class = "OECDscaleup_config_error"
    )
  }
  if (!is.character(output_dir) || length(output_dir) != 1 || !dir.exists(output_dir)) {
    rlang::abort(
      sprintf("`output_dir` does not exist: %s", output_dir),
      class = "OECDscaleup_config_error"
    )
  }
  if (!is.logical(dominance) || length(dominance) != 1 || is.na(dominance)) {
    rlang::abort("`dominance` must be a single TRUE/FALSE.", class = "OECDscaleup_config_error")
  }
  if (isTRUE(dominance) && (!is.character(dominance_vars) || length(dominance_vars) == 0)) {
    rlang::abort(
      "`dominance_vars` must be a non-empty character vector when `dominance = TRUE`.",
      class = "OECDscaleup_config_error"
    )
  }
  if (!is.numeric(dominance_n) || length(dominance_n) != 1 || dominance_n < 1) {
    rlang::abort("`dominance_n` must be a single positive integer.", class = "OECDscaleup_config_error")
  }
  if (missing(nace_revision)) {
    rlang::abort(
      c("`nace_revision` is required: the NACE revision of the sector codes, \"2\" or \"2.1\".",
        "i" = "NACE Rev. 2.1 applies to statistics from reference year 2025; for a panel that switches, use nace_revision = \"2\" with nace_rev21_from = <first Rev. 2.1 year>."),
      class = "OECDscaleup_config_error"
    )
  }
  if (is.numeric(nace_revision)) nace_revision <- format(nace_revision)
  if (!is.character(nace_revision) || length(nace_revision) != 1 || !nace_revision %in% c("2", "2.1")) {
    rlang::abort("`nace_revision` must be \"2\" or \"2.1\".", class = "OECDscaleup_config_error")
  }
  if (!is.null(nace_rev21_from)) {
    if (!is.numeric(nace_rev21_from) || length(nace_rev21_from) != 1 || is.na(nace_rev21_from) ||
        nace_rev21_from != round(nace_rev21_from)) {
      rlang::abort("`nace_rev21_from` must be a single year (or NULL).", class = "OECDscaleup_config_error")
    }
    if (nace_revision != "2") {
      rlang::abort("`nace_rev21_from` goes with nace_revision = \"2\" (the years before it are Rev. 2).",
                   class = "OECDscaleup_config_error")
    }
  }
  monetary_unit_default <- is.null(monetary_unit)
  if (monetary_unit_default) {
    monetary_unit <- if (toupper(country) %in% country_settings$rescale_to_thousands) "EUR" else "EUR thousand"
  }
  if (!identical(monetary_unit, "EUR") && !identical(monetary_unit, "EUR thousand")) {
    rlang::abort("`monetary_unit` must be \"EUR\" or \"EUR thousand\".", class = "OECDscaleup_config_error")
  }
  if (is.null(trade_monetary_unit)) {
    trade_monetary_unit <- if (toupper(country) %in% country_settings$trade_values_in_eur) "EUR" else "EUR thousand"
  }
  if (!identical(trade_monetary_unit, "EUR") && !identical(trade_monetary_unit, "EUR thousand")) {
    rlang::abort("`trade_monetary_unit` must be \"EUR\" or \"EUR thousand\".", class = "OECDscaleup_config_error")
  }
  if (!is.character(tl_classification) || length(tl_classification) != 1 ||
      !tl_classification %in% c("TL2024", "TL2021")) {
    rlang::abort("`tl_classification` must be \"TL2024\" or \"TL2021\".", class = "OECDscaleup_config_error")
  }
  if (is.numeric(analysis_years)) {
    if (!length(analysis_years) || anyNA(analysis_years) || any(analysis_years != round(analysis_years))) {
      rlang::abort("`analysis_years` must be \"all\", \"fixed\" or a vector of years.", class = "OECDscaleup_config_error")
    }
    analysis_years <- sort(unique(as.integer(analysis_years)))
  } else if (!is.character(analysis_years) || length(analysis_years) != 1 || !analysis_years %in% c("all", "fixed")) {
    rlang::abort("`analysis_years` must be \"all\", \"fixed\" or a vector of years.", class = "OECDscaleup_config_error")
  }
  for (nm in c("tl3_typology", "exchange_rates")) {
    x <- get(nm)
    ok <- is.null(x) || is.data.frame(x) ||
      (is.character(x) && length(x) == 1 && file.exists(x) && grepl("\\.(dta|csv)$", x, ignore.case = TRUE))
    if (!ok) {
      rlang::abort(sprintf("`%s` must be NULL (the package's table), a data frame, or the path of an existing .dta or .csv file.", nm),
                   class = "OECDscaleup_config_error")
    }
  }

  structure(
    list(
      country = toupper(country),
      input_dir = input_dir,
      output_dir = output_dir,
      dominance = isTRUE(dominance),
      dominance_vars = dominance_vars,
      dominance_n = as.integer(dominance_n),
      nace_revision = nace_revision,
      nace_rev21_from = if (is.null(nace_rev21_from)) NULL else as.integer(nace_rev21_from),
      monetary_unit = monetary_unit,
      monetary_unit_default = monetary_unit_default,
      trade_monetary_unit = trade_monetary_unit,
      tl_classification = tl_classification,
      analysis_years = analysis_years,
      tl3_typology = tl3_typology,
      exchange_rates = exchange_rates
    ),
    class = "scaleup_config"
  )
}

#' @export
print.scaleup_config <- function(x, ...) {
  cat("<scaleup_config>\n")
  ref <- function(x) if (is.null(x)) "the package's" else if (is.data.frame(x)) "a data frame" else x
  cat("  country:            ", x$country, "\n")
  cat("  input_dir:          ", x$input_dir, "\n")
  cat("  output_dir:         ", x$output_dir, "\n")
  cat("  nace_revision:      ", if (is.null(x$nace_rev21_from)) paste("Rev.", x$nace_revision) else
    sprintf("Rev. 2, Rev. 2.1 from %d", x$nace_rev21_from), "\n")
  cat("  monetary_unit:      ", x$monetary_unit, "\n")
  cat("  tl_classification:  ", x$tl_classification, "\n")
  cat("  analysis_years:     ", paste(x$analysis_years, collapse = ", "), "\n")
  cat("  tl3_typology:       ", ref(x$tl3_typology), "\n")
  cat("  exchange_rates:     ", ref(x$exchange_rates), "\n")
  cat("  dominance:          ", x$dominance, "\n")
  if (x$dominance) {
    cat("  dominance_vars:     ", paste(x$dominance_vars, collapse = ", "), "\n")
    cat("  dominance_n:        ", x$dominance_n, "\n")
  }
  invisible(x)
}

#' Check whether a column exists and is non-empty in a data frame
#'
#' Many financial and category variables are optional per
#' [variable_dictionary], and whole blocks of logic are silently
#' skipped (not errored) when a given country's raw data lacks them.
#'
#' @param data A data frame.
#' @param var Column name (string).
#' @return `TRUE` if `var` is a column of `data` and has at least one
#'   non-missing value, `FALSE` otherwise.
#' @keywords internal
#' @export
has_column <- function(data, var) {
  var %in% names(data) && sum(!is.na(data[[var]])) > 0
}

#' The years each table covers
#'
#' Most tables cover every year of the data from the fourth on (a scaler is
#' defined over the three years t-3 to t). Four tables cover selected years,
#' set by `config_scaleup(analysis_years = )`:
#'
#' | Table | Year t | Data needed |
#' |---|---|---|
#' | transitions | the cohort of scalers followed | t-3 to t+3 |
#' | evolutions, evolutions_by_entry | the cohort of scalers followed | t-6 to t+3 |
#' | contribution, contribution_totals | the end of the window t-3 to t | t-3 and t |
#' | predictor_regressions | the year of the dependent variable | t-3 and t |
#'
#' With `analysis_years = "all"` (the default) every year t whose data are in
#' the panel; with a vector of years, those of them; with `"fixed"`:
#' transitions 2014-2016 (if the panel starts by
#' 2013 and ends in 2017 or later and spans 6 years), evolutions 2017 (if the
#' panel ends in 2020 or later and spans 9 years), contribution 2014, 2017,
#' 2019, 2020 and 2021 (those with t-3 and t in the panel), regressions 2014,
#' 2017 and 2020.
#'
#' @param config A `scaleup_config` from [config_scaleup()].
#' @param first_year,last_year The first and last year of the panel.
#' @param table `"transitions"`, `"evolutions"`, `"contribution"` or
#'   `"regressions"`.
#' @return An integer vector of years (empty if none).
#' @examples
#' cfg <- config_scaleup(country = "FRA", input_dir = tempdir(), output_dir = tempdir(),
#'                       nace_revision = "2")
#' table_years(cfg, 2010, 2022, "transitions")
#' table_years(cfg, 2010, 2022, "evolutions")
#' @export
table_years <- function(config, first_year, last_year,
                        table = c("transitions", "evolutions", "contribution", "regressions")) {
  table <- match.arg(table)
  span <- function(a, b) if (a <= b) seq.int(a, b) else integer()
  ay <- if (is.null(config$analysis_years)) "all" else config$analysis_years
  if (identical(ay, "fixed")) {
    return(switch(table,
      transitions = if (last_year - first_year >= 6 && first_year <= 2013 && last_year >= 2017) 2014:2016 else integer(),
      evolutions = if (last_year - first_year >= 9 && last_year >= 2020) 2017L else integer(),
      contribution = intersect(c(2014L, 2017L, 2019L, 2020L, 2021L), span(first_year + 3, last_year)),
      regressions = c(2014L, 2017L, 2020L)
    ))
  }
  need <- switch(table, transitions = c(3, 3), evolutions = c(6, 3), contribution = c(3, 0), regressions = c(3, 0))
  feasible <- span(as.integer(first_year + need[1]), as.integer(last_year - need[2]))
  if (identical(ay, "all")) feasible else intersect(as.integer(ay), feasible)
}
