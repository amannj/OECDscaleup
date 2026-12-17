#' Check the input data against the variable dictionary
#'
#' Run before [run_baseline()] or [run_trade()]: checks the
#' input files of a country against [variable_dictionary] and the rules of
#' the build, and lists what would stop the build (errors), what looks wrong
#' or will be lost (warnings) and what the build will do to the data (notes).
#' The data are not changed.
#'
#' The report holds counts, shares and years only, never firm records or
#' values, so it can be shared, e.g. with the OECD team.
#'
#' With `baseline_financials = NULL` (the default) the files are read from
#' `config$input_dir`, as the pipelines read them: `baseline_financials_<CTY>`
#' and, where they exist, `baseline_plants_<CTY>` and `trade_transactions_<CTY>`, each a
#' `.dta` or a `.csv` file with
#' its schema (see [write_input_schema()]; only the columns the checks need).
#' A file in both formats, a CSV file without a schema or with a column not
#' in it, and values that do not fit their type are errors. Otherwise the
#' data frames given are checked, as the pure functions
#' ([build_indicator_panel()], [build_trade_indicator_panel()]) take
#' them.
#'
#' Checks:
#' * every variable of the dictionary: present, of the right type, not all
#'   missing; share missing; negative values of the variables the build sets
#'   to missing; values of the 0/1 indicators and of `trade_type`; the form of
#'   the country, region and product codes;
#' * `baseline_financials`: duplicate firm-years; sector codes (NACE divisions,
#'   groups within their division, section letters against the declared
#'   `nace_revision`, the sectors the analysis leaves out); `birth_year`
#'   after `year`; the monetary unit (turnover per employee, after
#'   `monetary_unit`); the reference data: the region codes against the
#'   TL3 typology of the declared `tl_classification` (and how many are found
#'   under TL2024 and TL2021), the years of a non-euro country against the
#'   exchange rates, and which tables are used (the package's, unless
#'   `config_scaleup()` or the arguments set others); ownership over time:
#'   whether `independent` and `foreign_owned` (from `uco`) ever change within
#'   a firm, and in which years. The breakdowns by ownership at t-3
#'   (`L3independent`, `L3foreign_owned`) need the owner of each year: a value
#'   that never changes is probably the owner at the date of the data, copied
#'   to every year (a warning), and changes bunched in one year point to a
#'   change of coding or source (a warning);
#' * `baseline_plants` and `trade_transactions`: firms not in `baseline_financials`; for trade,
#'   whether exports fit EUR thousand next to turnover (after
#'   `trade_monetary_unit`).
#'
#' @param config A `scaleup_config` from [config_scaleup()].
#' @param baseline_financials,baseline_plants,trade_transactions Data frames to check; `NULL`
#'   reads them from `config$input_dir` (`baseline_plants` and `trade_transactions` only
#'   when `baseline_financials` is `NULL` too).
#' @param tl3_typology,exchange_rates Reference data replacing the package's
#'   [tl3_typology] and [exchange_rates], as in [build_indicator_panel()].
#'   `NULL` (the default) uses the tables set in [config_scaleup()], else the
#'   package's.
#' @return Invisibly, a data frame of class `scaleup_input_check` with one
#'   row per check: `dataset`, `variable` (`""` for checks of a whole file),
#'   `priority` (of the dictionary), `check`, `result` (`"error"`,
#'   `"warning"`, `"note"` or `"ok"`) and `detail`. Printing it lists the
#'   errors, warnings and notes.
#' @examples
#' cfg <- config_scaleup(country = "FRA", input_dir = tempdir(), output_dir = tempdir(),
#'                       nace_revision = "2")
#' bf <- data.frame(idf = 1:3, year = 2020, sector_1d = "C", sector_2d = 26, sector_3d = 262,
#'                  region_2d = "FR10", employment = c(10, 20, 30), turnover = c(1000, 2500, 4000),
#'                  birth_year = 2010)
#' check_inputs(cfg, bf)
#' @export
check_inputs <- function(config, baseline_financials = NULL, baseline_plants = NULL, trade_transactions = NULL,
                         tl3_typology = NULL, exchange_rates = NULL) {
  ct <- config$country
  rep <- new_check_rows()
  add <- function(dataset, variable, check, result, detail, priority = "") {
    rep <<- rbind(rep, data.frame(dataset = dataset, variable = variable, priority = priority, check = check,
                                  result = result, detail = detail, stringsAsFactors = FALSE))
  }

  from_files <- is.null(baseline_financials)
  if (from_files) {
    dir <- config$input_dir
    # find and read one input file; a problem (both formats, no schema, a column not in the schema,
    # values that do not fit their type) is an error row, not a stop
    get <- function(dataset, stem, absent, columns = TRUE) {
      p <- tryCatch(find_input(dir, stem), OECDscaleup_data_error = function(e) e)
      if (inherits(p, "condition")) {
        add(dataset, "", "file", "error", one_line(p))
        return(NULL)
      }
      if (is.null(p)) {
        if (!is.null(absent)) add(dataset, "", "file", if (dataset == "baseline_financials") "error" else "note", absent)
        return(NULL)
      }
      d <- tryCatch(if (columns) read_check_columns(p, dataset) else read_input(p),
                    OECDscaleup_data_error = function(e) e)
      if (inherits(d, "condition")) {
        add(dataset, "", "file", "error", one_line(d))
        return(NULL)
      }
      if (is_csv(p)) {
        s <- read_schema(p)
        extra <- setdiff(s$variable, csv_header(p))
        if (length(extra)) add(dataset, "", "schema", "note", sprintf("schema rows without a column in %s: %s.", basename(p),
                                                                      paste(extra, collapse = ", ")))
      }
      if (dataset %in% c("baseline_financials", "baseline_plants", "trade_transactions")) {
        add(dataset, "", "file", "ok", sprintf("%s read (%s).", basename(p), input_format(p)))
      }
      d
    }
    baseline_financials <- get("baseline_financials", paste0("baseline_financials_", ct),
                           sprintf("baseline_financials_%s.dta or .csv not found in input_dir.", ct))
    if (is.null(baseline_financials)) return(finish_check(rep, ct))
    baseline_plants <- get("baseline_plants", paste0("baseline_plants_", ct),
                      sprintf("baseline_plants_%s.dta or .csv not found: optional, no multiplant indicator.", ct))
    trade_transactions <- get("trade_transactions", paste0("trade_transactions_", ct),
                     sprintf("trade_transactions_%s.dta or .csv not found: needed for the trade extension only.", ct))
  }
  given <- c(tl3_typology = !is.null(tl3_typology), exchange_rates = !is.null(exchange_rates))
  if (is.null(tl3_typology)) tl3_typology <- config_reference(config, "tl3_typology")
  if (is.null(exchange_rates)) exchange_rates <- config_reference(config, "exchange_rates")
  ref_name <- function(x) if (given[[x]]) sprintf("the `%s` argument", x) else sprintf("the table set in config_scaleup(%s = )", x)
  plain <- function(d) {
    d <- as.data.frame(d)
    for (v in names(d)) if (inherits(d[[v]], "haven_labelled")) d[[v]] <- haven::zap_labels(d[[v]])
    d
  }

  bf <- plain(baseline_financials)
  rep <- rbind(rep, check_variables(bf, "baseline_financials"))
  check_base_panel(bf, config, add, tl3_typology, exchange_rates, ref_name)
  check_ownership(bf, config, add)
  if (!is.null(baseline_plants)) {
    pl <- plain(baseline_plants)
    rep <- rbind(rep, check_variables(pl, "baseline_plants"))
    check_linked_firms(pl, bf, "baseline_plants", add, "plant records whose firm is not in baseline_financials (not used)")
  }
  if (!is.null(trade_transactions)) {
    tr <- plain(trade_transactions)
    rep <- rbind(rep, check_variables(tr, "trade_transactions"))
    check_linked_firms(tr, bf, "trade_transactions", add, "trade records whose firm-year is not in baseline_financials (dropped)",
                       by_year = TRUE)
    check_trade_unit(tr, bf, config, add)
  }
  finish_check(rep, ct)
}

new_check_rows <- function() {
  data.frame(dataset = character(), variable = character(), priority = character(), check = character(),
             result = character(), detail = character(), stringsAsFactors = FALSE)
}

finish_check <- function(rep, country) {
  rep <- dplyr::as_tibble(rep)
  attr(rep, "country") <- country
  class(rep) <- c("scaleup_input_check", class(rep))
  print(rep)
  invisible(rep)
}

#' @export
print.scaleup_input_check <- function(x, ...) {
  n <- table(factor(x$result, c("error", "warning", "note", "ok")))
  cat(sprintf("Input check for %s: %d error(s), %d warning(s), %d note(s); %d check(s) ok.\n",
              attr(x, "country"), n[["error"]], n[["warning"]], n[["note"]], n[["ok"]]))
  for (r in c("error", "warning", "note")) {
    s <- x[x$result == r, ]
    if (!nrow(s)) next
    cat(sprintf("\n%s:\n", c(error = "Errors (the build stops)", warning = "Warnings", note = "Notes")[[r]]))
    lab <- ifelse(s$variable == "", s$dataset, paste0(s$dataset, "$", s$variable))
    cat(paste0("  ", format(lab), "  ", s$detail), sep = "\n")
  }
  invisible(x)
}

# Read only the columns the checks use (the whole file of a large panel need not be in memory).
read_check_columns <- function(file, dataset) {
  want <- c(variable_dictionary$variable[variable_dictionary$dataset == dataset],
            if (dataset == "baseline_financials") "age_cat")
  read_input(file, columns = want)
}

is_missing_value <- function(x) {
  if (is.character(x)) is.na(x) | x %in% c("", ".") else is.na(x)
}

pct <- function(k, n) if (n == 0) "0 %" else sprintf("%s %%", format(round(100 * k / n, 1), nsmall = 1))
count_share <- function(k, n) sprintf("%s of %s (%s)", format(k, big.mark = ","), format(n, big.mark = ","), pct(k, n))

# Columns the build stops on when their type is wrong (build_accounts_core() step 4, aggregate_trade_flows()).
type_stops_build <- list(
  baseline_financials = c("idf", "year", "sector_3d", "sector_2d", "employment", "turnover", "birth_year",
                      "region_2d", "sector_1d"),
  trade_transactions = c("idf", "year", "trade_value", "trade_type", "code_destin", "prod_code")
)

check_variables <- function(data, dataset) {
  dict <- variable_dictionary[variable_dictionary$dataset == dataset, ]
  out <- new_check_rows()
  add <- function(v, prio, check, result, detail) {
    out <<- rbind(out, data.frame(dataset = dataset, variable = v, priority = prio, check = check, result = result,
                                  detail = detail, stringsAsFactors = FALSE))
  }
  n <- nrow(data)
  for (i in seq_len(nrow(dict))) {
    v <- dict$variable[i]
    prio <- dict$priority[i]
    req <- dict$package_requirement[i]
    required <- startsWith(req, "required")
    if (!v %in% names(data)) {
      if (v == "birth_year" && has_column(data, "age_cat")) {
        add(v, prio, "presence", "note", "absent: age_cat is used for age and entry instead.")
      } else if (required) {
        add(v, prio, "presence", "error",
            if (v == "birth_year") "absent, and no age_cat either: the build needs one of them." else "absent: the build needs it.")
      } else {
        add(v, prio, "presence", "note", sprintf("absent (%s; package: %s).", prio, req))
      }
      next
    }
    x <- data[[v]]
    rows_of <- "rows"
    if (v == "code_destin" && is.numeric(data$trade_type)) {
      x <- x[as.double(data$trade_type) %in% 2] # imports have no destination
      rows_of <- "export rows"
      if (!length(x)) next
    }
    want_num <- dict$format[i] == "numeric"
    if (want_num != is.numeric(x)) {
      stops <- v %in% type_stops_build[[dataset]]
      add(v, prio, "type", if (stops) "error" else "warning",
          sprintf("is %s, expected %s%s.", if (is.numeric(x)) "numeric" else "a string",
                  if (want_num) "numeric" else "a string", if (stops) ": the build stops" else ""))
      next
    }
    miss <- is_missing_value(x)
    if (all(miss)) {
      add(v, prio, "values", if (required) "error" else "warning",
          sprintf("present but missing in every row: %s.", if (required) "the build needs values" else "treated as absent"))
      next
    }
    add(v, prio, "missing", if (any(miss)) "note" else "ok",
        if (any(miss)) sprintf("missing in %s %s.", count_share(sum(miss), length(x)), rows_of) else "no missing values.")
    xv <- x[!miss]
    if (dict$negatives_missing[i]) {
      k <- sum(xv < 0)
      if (k) add(v, prio, "negative", "note", sprintf("negative in %s non-missing rows: set to missing by the build.",
                                                     count_share(k, length(xv))))
    }
    if (grepl("^1 = .*0 = ", dict$coding[i]) || v %in% c("exit", "exit_acq", "exit_close", "independent", "hq")) {
      k <- sum(!as.double(xv) %in% c(0, 1))
      if (k) add(v, prio, "coding", "warning", sprintf("values other than 0 and 1 in %s non-missing rows.",
                                                       count_share(k, length(xv))))
    }
    pattern <- switch(v,
      uco = , code_destin = "^[A-Z]{3}$",
      region_2d = , p_region_2d = "^[A-Z]{2}[A-Z0-9]{2}$",
      region_3d = , p_region_3d = "^[A-Z]{2}[A-Z0-9]{3}$",
      sector_1d = "^[A-V]$",
      NULL
    )
    if (!is.null(pattern)) {
      k <- sum(!grepl(pattern, xv))
      if (k) add(v, prio, "codes", "warning", sprintf("not of the expected form (%s) in %s non-missing rows.",
                                                      code_form(v), count_share(k, length(xv))))
    }
  }
  if (dataset == "trade_transactions" && "trade_type" %in% names(data) && is.numeric(data$trade_type)) {
    tt <- as.double(data$trade_type)
    if (anyNA(tt)) add("trade_type", MUST_PRIORITY, "coding", "error",
                       sprintf("missing in %s rows: the build stops.", count_share(sum(is.na(tt)), n)))
    if (!any(tt %in% c(1, 2))) {
      add("trade_type", MUST_PRIORITY, "coding", "error", "neither imports (1) nor exports (2): the build stops.")
    } else {
      for (t in c(1, 2)) if (!any(tt %in% t)) {
        add("trade_type", MUST_PRIORITY, "coding", "warning",
            sprintf("no %s (%d) at all: their variables are missing for every firm.", c("imports", "exports")[t], t))
      }
      k <- sum(!is.na(tt) & !tt %in% c(1, 2))
      if (k) add("trade_type", MUST_PRIORITY, "coding", "warning",
                 sprintf("values other than 1 and 2 in %s rows: not used.", count_share(k, n)))
    }
  }
  if (dataset == "trade_transactions" && "prod_code" %in% names(data) && is.character(data$prod_code)) {
    pc <- data$prod_code[!is_missing_value(data$prod_code)]
    k <- sum(!grepl("^[0-9]{8}$", trimws(pc)))
    if (k) add("prod_code", MUST_PRIORITY, "codes", "note",
               sprintf("not an 8-digit CN code in %s non-missing rows (the first 6 characters are used).",
                       count_share(k, length(pc))))
  }
  out
}
MUST_PRIORITY <- "must-have"

# The message of a build error (rlang bullets) on one line
one_line <- function(cnd) {
  m <- c(rlang::cnd_header(cnd), rlang::cnd_body(cnd))
  paste(trimws(gsub("\\s+", " ", m[nzchar(m)])), collapse = " ")
}

code_form <- function(v) {
  switch(v, uco = , code_destin = "three capital letters (ISO3), e.g. SWE",
         region_2d = , p_region_2d = "NUTS2, e.g. FR10", region_3d = , p_region_3d = "NUTS3, e.g. FR101",
         sector_1d = "one section letter A-V", "")
}

check_base_panel <- function(bf, config, add, tl3_typology, exchange_rates, ref_name) {
  B <- "baseline_financials"
  n <- nrow(bf)
  ok_num <- function(v) v %in% names(bf) && is.numeric(bf[[v]])
  if (ok_num("idf") && ok_num("year")) {
    k <- sum(duplicated(bf[c("idf", "year")]))
    add(B, "", "panel", if (k) "error" else "ok",
        if (k) sprintf("%s duplicate (idf, year) rows: a firm may appear only once per year.", format(k, big.mark = ","))
        else "one row per firm and year.")
    yr <- as.double(bf$year)
    add(B, "", "panel", "note", sprintf("%s firm-years of %s firms, years %s to %s.", format(n, big.mark = ","),
                                        format(length(unique(bf$idf)), big.mark = ","),
                                        min(yr, na.rm = TRUE), max(yr, na.rm = TRUE)))
  }
  if (ok_num("sector_2d") && ok_num("year")) {
    s2 <- as.double(bf$sector_2d)
    rev21 <- if (identical(config$nace_revision, "2.1")) rep(TRUE, n) else if (!is.null(config$nace_rev21_from)) {
      !is.na(bf$year) & as.double(bf$year) >= config$nace_rev21_from
    } else rep(FALSE, n)
    known <- !is.na(s2)
    div_ok <- ifelse(rev21, !is.na(nace_section(s2, "2.1")), !is.na(nace_section(s2, "2")))
    k <- sum(known & !div_ok)
    if (k) add(B, "sector_2d", "codes", "warning",
               sprintf("not a NACE division of the declared revision in %s non-missing rows (no sector group).",
                       count_share(k, sum(known))), MUST_PRIORITY)
    if (ok_num("sector_3d")) {
      s3 <- as.double(bf$sector_3d)
      both <- known & !is.na(s3)
      k <- sum(both & floor(s3 / 10) != s2)
      if (k) add(B, "sector_3d", "codes", "warning",
                 sprintf("group not within its division (sector_3d %%/%% 10 != sector_2d) in %s rows with both.",
                         count_share(k, sum(both))), MUST_PRIORITY)
    }
    if ("sector_1d" %in% names(bf) && is.character(bf$sector_1d)) {
      d <- bf[c("year", "sector_1d", "sector_2d")]
      d$sector_3d <- if (ok_num("sector_3d")) bf$sector_3d else NA_real_
      res <- tryCatch({ nace_to_rev2(d, config); NULL }, OECDscaleup_data_error = function(e) e)
      if (is.null(res)) {
        add(B, "sector_1d", "revision", "ok", sprintf("section letters match their divisions under NACE Rev. %s%s.",
                                                     config$nace_revision,
                                                     if (is.null(config$nace_rev21_from)) "" else sprintf(" (Rev. 2.1 from %d)", config$nace_rev21_from)),
            MUST_PRIORITY)
      } else {
        add(B, "sector_1d", "revision", "error", one_line(res), MUST_PRIORITY)
      }
      s1 <- bf$sector_1d
      s1[s1 %in% c(".", "")] <- NA
      # the exclusion works on Rev. 2 codes; in Rev. 2.1 the excluded divisions are the same
      k <- sum(nace_excluded(s1, s2) & !(rev21 & is.na(s2)))
      add(B, "", "sectors", "note", sprintf("%s firm-years in sectors the analysis leaves out (agriculture, finance, public administration, households, extraterritorial).",
                                            count_share(k, n)))
    }
  }
  if (ok_num("birth_year") && ok_num("year")) {
    k <- sum(!is.na(bf$birth_year) & !is.na(bf$year) & bf$birth_year > bf$year)
    if (k) add(B, "birth_year", "values", "warning", sprintf("after year in %s rows (negative age, set to missing).",
                                                             count_share(k, n)), MUST_PRIORITY)
  }
  if (ok_num("employment") && ok_num("turnover")) {
    d <- data.frame(employment = as.double(bf$employment), turnover = as.double(bf$turnover))
    d$turnover[!is.na(d$turnover) & d$turnover < 0] <- NA
    if (identical(config$monetary_unit, "EUR")) d$turnover <- d$turnover / 1000
    small <- sum(!is.na(d$employment) & d$employment >= 10 & d$employment < 50 & !is.na(d$turnover))
    res <- tryCatch({ check_monetary_unit(d, config); NULL }, OECDscaleup_data_error = function(e) e)
    unit <- sprintf("monetary_unit = \"%s\"%s", config$monetary_unit,
                    if (isTRUE(config$monetary_unit_default)) " (the default for this country)" else "")
    if (!is.null(res)) {
      add(B, "turnover", "unit", "error", one_line(res), MUST_PRIORITY)
    } else if (small < 30) {
      add(B, "turnover", "unit", "note", sprintf("too few firm-years with 10-49 employees to check the monetary unit (%s).", unit),
          MUST_PRIORITY)
    } else {
      add(B, "turnover", "unit", "ok", sprintf("turnover per employee fits EUR thousand with %s.", unit), MUST_PRIORITY)
    }
  }
  if (has_column(bf, "region_3d") && is.character(bf$region_3d)) {
    P1 <- "nice-to-have, first order"
    cls <- if (is.null(config$tl_classification)) "TL2024" else config$tl_classification
    r3 <- bf$region_3d[!is_missing_value(bf$region_3d)]
    if (is.null(tl3_typology)) {
      # the package's table: report the match under both classifications
      pkg <- OECDscaleup::tl3_typology
      share_in <- function(k) count_share(sum(r3 %in% pkg$region_3d[pkg$classification == k]), length(r3))
      miss <- vapply(c("TL2024", "TL2021"), function(k) sum(!r3 %in% pkg$region_3d[pkg$classification == k]), 0)
      src <- sprintf("the package's %s typology (OECD territorial correspondence table, version of 20 November 2026)", cls)
      add(B, "region_3d", "reference", if (miss[[cls]]) "warning" else "ok",
          if (miss[[cls]]) sprintf("not in %s in %s non-missing rows (no urban/rural type).", src, count_share(miss[[cls]], length(r3)))
          else sprintf("every region_3d is in %s.", src), P1)
      add(B, "region_3d", "reference", "note", sprintf("region codes found in TL2024: %s; in TL2021: %s.",
                                                       share_in("TL2024"), share_in("TL2021")), P1)
      other <- setdiff(c("TL2024", "TL2021"), cls)
      if (miss[[other]] < miss[[cls]]) {
        add(B, "region_3d", "reference", "warning",
            sprintf("more region codes are found in %s than in the declared %s: set tl_classification = \"%s\" in config_scaleup() if the data use %s codes.",
                    other, cls, other, other), P1)
      }
    } else {
      tl <- tl3_for_config(tl3_typology, config)
      k <- sum(!r3 %in% as.character(tl$region_3d))
      add(B, "region_3d", "reference", if (k) "warning" else "ok",
          if (k) sprintf("not in the TL3 typology of %s in %s non-missing rows (no urban/rural type).", ref_name("tl3_typology"),
                         count_share(k, length(r3)))
          else sprintf("every region_3d is in the TL3 typology of %s.", ref_name("tl3_typology")), P1)
      if (!"classification" %in% names(tl3_typology)) {
        add(B, "region_3d", "reference", "warning",
            sprintf("%s is used instead of the package's TL2024/TL2021 typology; it has no `classification` column (a table of an earlier release?). Leave config_scaleup(tl3_typology = ) empty to use the package's table (version of 20 November 2026).",
                    ref_name("tl3_typology")), P1)
      }
    }
  }
  if (config$country %in% country_settings$non_euro && ok_num("year")) {
    rates <- rates_or_default(exchange_rates)
    src <- if (is.null(exchange_rates)) "the package's exchange rates (2008-2025)" else ref_name("exchange_rates")
    if (!is.null(exchange_rates)) {
      add(B, "", "reference", "note", sprintf("%s is used instead of the package's exchange rates (2008-2025).", src))
    }
    have <- as.double(rates$year[rates$country == config$country & !is.na(rates$rate)])
    yrs <- sort(unique(as.double(bf$year)))
    gap <- setdiff(yrs, have)
    add(B, "", "reference", if (length(gap)) "warning" else "ok",
        if (length(gap)) sprintf("no exchange rate for %s in %s (%s): turnover growth is missing there.", config$country,
                                 paste(gap, collapse = ", "), src)
        else sprintf("%s cover every year.", src))
  }
}

# Ownership recorded over time. The breakdowns L3independent / L3foreign_owned read ownership three
# years back, so they need the owner of each year. Two patterns make them misleading: a value that
# never changes within any firm (the owner at the date of the data, copied to every year), and
# changes bunched in one year (a change of coding or source).
check_ownership <- function(bf, config, add) {
  if (!all(c("idf", "year") %in% names(bf)) || !is.numeric(bf$idf) || !is.numeric(bf$year)) return(invisible())
  vars <- list()
  if (has_column(bf, "independent") && is.numeric(bf$independent)) vars$independent <- as.double(bf$independent)
  if (has_column(bf, "uco") && is.character(bf$uco)) {
    fo <- as.double(!bf$uco %in% config$country)
    fo[is_missing_value(bf$uco)] <- NA
    vars$uco <- fo
  }
  P1 <- "nice-to-have, first order"
  for (v in names(vars)) {
    lab <- if (v == "uco") "foreign_owned (from uco)" else "independent"
    bd <- if (v == "uco") "L3foreign_owned" else "L3independent"
    as_owned <- if (v == "uco") "foreign-owned" else "part of a group"
    s <- ownership_variation(as.double(bf$idf), as.double(bf$year), vars[[v]])
    if (s$firms2 < 30) {
      add("baseline_financials", v, "over time", "note",
          sprintf("%s: too few firms with a value in two or more years to check whether it changes over time (%d).",
                  lab, s$firms2), P1)
    } else if (s$changed == 0) {
      add("baseline_financials", v, "over time", "warning",
          sprintf("%s never changes within a firm (%s firms with a value in two or more years): probably the owner at the date of the data, copied to every year. The breakdowns by ownership at t-3 (%s) then show ownership at that date, not at t-3: a firm bought after it grew counts as %s before it grew.",
                  lab, format(s$firms2, big.mark = ","), bd, as_owned), P1)
    } else if (!is.null(s$break_year)) {
      add("baseline_financials", v, "over time", "warning",
          sprintf("%s: %s of the year-on-year changes fall in %d (%s of firms that year, %s in a typical other year): probably a change of coding or source in %d. The breakdowns by ownership at t-3 (%s) are not comparable across it.",
                  lab, pct(s$break_changes, s$changes), s$break_year, pct1(s$break_rate), pct1(s$median_rate),
                  s$break_year, bd), P1)
    } else {
      add("baseline_financials", v, "over time", "ok",
          sprintf("%s changes within %s of the firms with a value in two or more years%s.",
                  lab, pct(s$changed, s$firms2),
                  if (length(s$rates)) sprintf("; year-on-year change rate %s to %s by year", pct1(min(s$rates)), pct1(max(s$rates)))
                  else ""), P1)
    }
  }
}
pct1 <- function(x) sprintf("%s %%", format(round(100 * x, 2), nsmall = 2))

# How a firm-level variable changes over time: firms with a value in 2+ years, firms whose value ever
# changes, and the year-on-year change rate by year (consecutive years, value known in both). A year is
# a break when it holds at least half of all changes and its rate is at least 2 % and 10 times the
# median rate of the other years (years with at least 30 firm pairs). A change of owner concerns far
# fewer firms in a normal year, so a few real takeovers in a small panel do not count as a break.
ownership_variation <- function(id, year, x) {
  ok <- !is.na(x) & !is.na(id) & !is.na(year)
  id <- id[ok]; year <- year[ok]; x <- x[ok]
  o <- order(id, year)
  id <- id[o]; year <- year[o]; x <- x[o]
  n <- length(id)
  out <- list(firms2 = 0L, changed = 0L, changes = 0L, rates = numeric(), break_year = NULL)
  if (n < 2) return(out)
  same <- c(FALSE, id[-1] == id[-n])
  diff <- same & c(FALSE, x[-1] != x[-n])
  runs <- rle(id)
  out$firms2 <- sum(runs$lengths >= 2)
  out$changed <- length(unique(id[diff]))
  pair <- same & c(FALSE, year[-1] - year[-n] == 1)
  yr <- year[pair]
  ch <- diff[pair]
  out$changes <- sum(ch)
  if (!length(yr)) return(out)
  npair <- tapply(ch, yr, length)
  rate <- tapply(ch, yr, mean)
  nch <- tapply(ch, yr, sum)
  keep <- npair >= 30
  out$rates <- if (any(keep)) as.numeric(rate[keep]) else as.numeric(rate)
  if (sum(keep) >= 3 && out$changes > 0) {
    r <- rate[keep]; k <- nch[keep]
    top <- which.max(r)
    med <- stats::median(r[-top])
    if (k[top] >= 0.5 * out$changes && r[top] >= 0.02 && r[top] >= 10 * med) {
      out$break_year <- as.integer(names(r)[top])
      out$break_rate <- as.numeric(r[top])
      out$break_changes <- as.numeric(k[top])
      out$median_rate <- med
    }
  }
  out
}

check_linked_firms <- function(data, bf, dataset, add, what, by_year = FALSE) {
  if (!all(c("idf", "year") %in% names(data)) || !all(c("idf", "year") %in% names(bf))) return(invisible())
  key <- if (by_year) list(as.double(data$idf), as.double(data$year)) else list(as.double(data$idf))
  bkey <- if (by_year) list(as.double(bf$idf), as.double(bf$year)) else list(as.double(bf$idf))
  k <- sum(is.na(collapse::fmatch(key, bkey)))
  add(dataset, "idf", "link", if (k) "note" else "ok",
      if (k) sprintf("%s: %s.", what, count_share(k, nrow(data))) else "every record links to baseline_financials.",
      MUST_PRIORITY)
}

# Exports next to turnover: summed per firm-year in the declared units, a median above 10 times turnover
# among exporters means trade values are in euros, not EUR thousand.
check_trade_unit <- function(tr, bf, config, add) {
  need <- c("idf", "year", "trade_type", "trade_value")
  if (!all(need %in% names(tr)) || !all(vapply(tr[need], is.numeric, TRUE)) ||
      !all(c("idf", "year", "turnover") %in% names(bf)) || !is.numeric(bf$turnover)) return(invisible())
  ex <- tr[as.double(tr$trade_type) %in% 2 & !is.na(tr$trade_value), c("idf", "year", "trade_value")]
  if (!nrow(ex)) return(invisible())
  ex <- stats::aggregate(list(exports = as.double(ex$trade_value)), list(idf = as.double(ex$idf), year = as.double(ex$year)), sum)
  if (identical(config$trade_monetary_unit, "EUR")) ex$exports <- ex$exports / 1000
  to <- as.double(bf$turnover)
  if (identical(config$monetary_unit, "EUR")) to <- to / 1000
  tm <- to[collapse::fmatch(list(ex$idf, ex$year), list(as.double(bf$idf), as.double(bf$year)))]
  ok <- !is.na(tm) & tm > 0
  ratio <- ex$exports[ok] / tm[ok]
  unit <- sprintf("trade_monetary_unit = \"%s\"", config$trade_monetary_unit)
  if (length(ratio) < 30) {
    add("trade_transactions", "trade_value", "unit", "note", sprintf("too few exporters with turnover to check the unit (%s).", unit), MUST_PRIORITY)
  } else if (stats::median(ratio) > 10) {
    add("trade_transactions", "trade_value", "unit", "warning",
        sprintf("the median exporter exports more than 10 times its turnover (%s): trade values look like euros; set trade_monetary_unit = \"EUR\".", unit),
        MUST_PRIORITY)
  } else {
    add("trade_transactions", "trade_value", "unit", "ok", sprintf("exports fit EUR thousand next to turnover (%s).", unit), MUST_PRIORITY)
  }
}
