# Input files in .dta or .csv: the package reads what it gets.
#
# Every input file (baseline_financials_<CTY>, baseline_plants_<CTY>, trade_transactions_<CTY>, and the optional
# tl3_typology, exchange_rates) may be a .dta file or a CSV file. A CSV file comes with a
# schema, <file>_schema.csv, giving the type of each column, so that codes stay text (leading
# zeros of product and region codes) and numbers stay numbers. The intermediate panels
# (baseline_indicator_panel_<CTY>, trade_indicator_panel_<CTY>) are written in the format of
# baseline_financials.

SCHEMA_TYPES <- c("numeric", "integer", "string")
CSV_MISSING <- c("", ".", "NA")

# The input file of a stem (e.g. "baseline_financials_FRA") in `dir`: its path, or NULL if there is
# none. Both formats at once stop the run: which one to use would be a guess.
find_input <- function(dir, stem) {
  paths <- file.path(dir, paste0(stem, c(".dta", ".csv")))
  has <- file.exists(paths)
  if (all(has)) {
    rlang::abort(c(sprintf("Both %s.dta and %s.csv are in %s.", stem, stem, dir),
                   "i" = "Keep one of them: the package reads either format."),
                 class = "OECDscaleup_data_error")
  }
  if (has[1]) paths[1] else if (has[2]) paths[2] else NULL
}

require_input <- function(dir, stem) {
  p <- find_input(dir, stem)
  if (is.null(p)) {
    rlang::abort(sprintf("Required input not found: %s.dta or %s.csv in %s.", stem, stem, dir),
                 class = "OECDscaleup_data_error")
  }
  p
}
read_optional_input <- function(dir, stem) {
  p <- find_input(dir, stem)
  if (is.null(p)) NULL else read_input(p)
}

is_csv <- function(path) grepl("\\.csv$", path, ignore.case = TRUE)
schema_path <- function(path) sub("\\.csv$", "_schema.csv", path, ignore.case = TRUE)
input_format <- function(path) if (is_csv(path)) "CSV" else ".dta"

# The schema of a CSV input: a data frame with columns variable and type.
read_schema <- function(path) {
  sp <- schema_path(path)
  if (!file.exists(sp)) {
    rlang::abort(c(sprintf("%s has no schema: %s is not in %s.", basename(path), basename(sp), dirname(path)),
                   "i" = "A CSV input comes with a schema of its column types (columns `variable,type`; types numeric, integer or string). write_input_schema() writes a template."),
                 class = "OECDscaleup_data_error")
  }
  s <- utils::read.csv(sp, colClasses = "character", strip.white = TRUE, check.names = FALSE)
  names(s) <- tolower(trimws(names(s)))
  if (!all(c("variable", "type") %in% names(s))) {
    rlang::abort(sprintf("The schema %s needs the columns `variable` and `type`.", basename(sp)),
                 class = "OECDscaleup_data_error")
  }
  s <- s[nzchar(s$variable), c("variable", "type")]
  s$type <- tolower(s$type)
  bad <- !s$type %in% SCHEMA_TYPES
  if (any(bad)) {
    rlang::abort(sprintf("The schema %s has types other than numeric, integer or string for: %s.", basename(sp),
                         paste(s$variable[bad], collapse = ", ")), class = "OECDscaleup_data_error")
  }
  dup <- unique(s$variable[duplicated(s$variable)])
  if (length(dup)) {
    rlang::abort(sprintf("The schema %s lists these columns twice: %s.", basename(sp), paste(dup, collapse = ", ")),
                 class = "OECDscaleup_data_error")
  }
  s
}

csv_header <- function(path) {
  names(vroom::vroom(path, delim = ",", n_max = 0, col_types = vroom::cols(.default = "c"),
                     progress = FALSE, show_col_types = FALSE))
}

# Read an input file; `columns` restricts it to those columns (those present).
read_input <- function(path, columns = NULL) {
  if (!is_csv(path)) {
    if (is.null(columns)) return(haven::read_dta(path))
    have <- names(haven::read_dta(path, n_max = 0))
    return(haven::read_dta(path, col_select = dplyr::all_of(intersect(have, columns))))
  }
  s <- read_schema(path)
  header <- csv_header(path)
  unknown <- setdiff(header, s$variable)
  if (length(unknown)) {
    rlang::abort(c(sprintf("Columns of %s not in its schema %s: %s.", basename(path), basename(schema_path(path)),
                           paste(unknown, collapse = ", ")),
                   "i" = "Add them to the schema with their type."), class = "OECDscaleup_data_error")
  }
  sel <- if (is.null(columns)) header else intersect(header, columns)
  types <- s$type[match(sel, s$variable)]
  # Every column is read as text, and numbers are converted with as.numeric(): R's conversion is
  # exact (the nearest double), so a CSV file gives the same values as a .dta file; vroom's own
  # number parser can be one unit off in the last binary digit.
  spec <- rep(list(vroom::col_character()), length(sel))
  names(spec) <- sel
  d <- vroom::vroom(path, delim = ",", col_types = do.call(vroom::cols_only, spec), na = CSV_MISSING,
                    progress = FALSE, show_col_types = FALSE)
  d <- as.data.frame(d)
  bad <- integer()
  for (i in which(types != "string")) {
    x <- d[[i]]
    num <- suppressWarnings(as.numeric(x))
    k <- sum(!is.na(x) & is.na(num))
    if (k) bad[sel[i]] <- k
    d[[i]] <- num
  }
  # copy the text columns into ordinary vectors: vroom's lazy columns keep the file open (and locked
  # on Windows) for as long as they live
  for (i in which(types == "string")) {
    x <- character(nrow(d))
    x[] <- d[[i]]
    d[[i]] <- x
  }
  rm(list = intersect("x", ls()))
  invisible(gc(verbose = FALSE))
  if (length(bad)) {
    # counts per column only: the values themselves stay in the file
    rlang::abort(c(sprintf("%s: values that are not numbers in numeric columns of the schema: %s.", basename(path),
                           paste(sprintf("%s (%s rows)", names(bad), format(bad, big.mark = ",")), collapse = ", ")),
                   "i" = "Numbers must use a decimal point and no thousands separator; codes with letters or leading zeros must be `string` in the schema."),
                 class = "OECDscaleup_data_error")
  }
  d
}

# Storage types of a .dta input (for the rescaling to EUR thousand); NULL for a CSV input,
# whose values are read as double.
input_storage_types <- function(path) if (is_csv(path)) NULL else dta_storage_types(path)

# Write an intermediate panel next to the inputs, in the format of baseline_financials. A copy of the
# same panel in the other format (from an earlier run) is removed, so the next step finds one.
write_panel <- function(data, dir, stem, format) {
  other <- file.path(dir, paste0(stem, if (format == "csv") ".dta" else ".csv"))
  if (file.exists(other)) {
    file.remove(other)
    if (format == "dta") file.remove(schema_path(other)[file.exists(schema_path(other))])
  }
  if (format == "dta") {
    haven::write_dta(to_dta_panel(data), file.path(dir, paste0(stem, ".dta")))
  } else {
    path <- file.path(dir, paste0(stem, ".csv"))
    attrs <- c("code_table", "age_cat_labels")
    for (a in attrs) attr(data, a) <- NULL
    data <- as.data.frame(data)
    for (v in names(data)) if (inherits(data[[v]], "haven_labelled")) data[[v]] <- as.vector(haven::zap_labels(data[[v]]))
    vroom::vroom_write(data, path, delim = ",", na = "", progress = FALSE)
    type <- vapply(data, function(x) if (is.character(x)) "string" else "numeric", "")
    utils::write.csv(data.frame(variable = names(data), type = unname(type)), schema_path(path),
                     row.names = FALSE, quote = FALSE)
  }
  invisible(file.path(dir, paste0(stem, ".", format)))
}

#' Write a schema for CSV input files
#'
#' A CSV input file comes with a schema, `<file>_schema.csv`: one row per
#' column of the file, with columns `variable` (the column name) and `type`
#' (`numeric`, `integer` or `string`). The package reads the CSV file with
#' these types, so that codes keep their leading zeros and letters, and
#' numbers are numbers. `write_input_schema()` writes the schema next to
#' each data file, as a template to check:
#'
#' * if the CSV file is already in `dir`, one row per column of the file,
#'   with the type of the [variable_dictionary] where the column is in it and
#'   `string` otherwise (a message lists those columns: check their type);
#' * otherwise, one row per variable of the dictionary for that file.
#'
#' CSV files are comma-separated, with a decimal point, no thousands
#' separator, UTF-8, and missing values written as an empty field, `.` or
#' `NA`.
#'
#' @param config A `scaleup_config` from [config_scaleup()].
#' @param datasets The files to write a schema for: any of
#'   `"baseline_financials"`, `"baseline_plants"`, `"trade_transactions"`.
#' @param dir The folder of the data files; by default `config$input_dir`.
#' @param overwrite Replace a schema that is already there.
#' @return Invisibly, the paths of the schemas written.
#' @examples
#' dir <- tempfile(); dir.create(dir)
#' cfg <- config_scaleup(country = "FRA", input_dir = dir, output_dir = dir, nace_revision = "2")
#' p <- write_input_schema(cfg, "baseline_financials")
#' head(read.csv(p))
#' @export
write_input_schema <- function(config, datasets = c("baseline_financials", "baseline_plants", "trade_transactions"),
                               dir = config$input_dir, overwrite = FALSE) {
  datasets <- match.arg(datasets, c("baseline_financials", "baseline_plants", "trade_transactions"), several.ok = TRUE)
  written <- character()
  for (ds in datasets) {
    csv <- file.path(dir, paste0(ds, "_", config$country, ".csv"))
    sp <- schema_path(csv)
    if (file.exists(sp) && !overwrite) {
      message(sprintf("%s exists: not replaced (overwrite = TRUE replaces it).", basename(sp)))
      next
    }
    dict <- variable_dictionary[variable_dictionary$dataset == ds, ]
    dict_type <- stats::setNames(ifelse(dict$format == "numeric", "numeric", "string"), dict$variable)
    vars <- if (file.exists(csv)) csv_header(csv) else dict$variable
    type <- unname(dict_type[vars])
    guess <- is.na(type)
    type[guess] <- "string"
    if (any(guess)) {
      message(sprintf("%s: columns not in the variable dictionary, written as string; check their type: %s.",
                      basename(sp), paste(vars[guess], collapse = ", ")))
    }
    utils::write.csv(data.frame(variable = vars, type = type), sp, row.names = FALSE, quote = FALSE)
    written <- c(written, sp)
  }
  invisible(written)
}
