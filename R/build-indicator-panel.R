#' Build the firm-year analytical panel and its derived indicators
#'
#' Cleans the raw firm-level
#' panel, optionally folds in establishment-level plant data, and constructs
#' every derived variable the other 4 pipeline stages depend on: growth
#' rates, high-growth-firm (HGF) flags, age/size/sector/region categories,
#' the TL3 urbanisation typology, labour productivity, multi-factor
#' productivity (Solow residual), and the acquisition indicator.
#'
#' This is a pure function: it takes already-loaded data frames and returns
#' the built panel ([run_baseline()] reads and writes the files).
#' Lags and leads are taken by `(idf, year)`, not by row position, so a gap
#' in a firm's years gives a missing value.
#'
#' @param config A `scaleup_config` from [config_scaleup()].
#' @param baseline_financials A data frame of raw firm-level financials, as
#'   described in [variable_dictionary] and `vignette("input-data")`. Must
#'   contain `idf, year, sector_1d, sector_2d, sector_3d, employment,
#'   turnover, region_2d`; every other column is optional and used only if
#'   present.
#' @param baseline_plants Optional data frame of establishment-level data
#'   (`baseline_plants` in [variable_dictionary]), with columns `idf, idp, year`.
#'   If `NULL` (the default), no `multiplant` indicator is produced.
#' @param exchange_rates Optional data frame with columns `year, country,
#'   rate`, used for the non-euro countries in `country_settings$non_euro`.
#'   `NULL` (the default) uses the package's [exchange_rates].
#' @param tl3_typology Optional data frame with columns `region_3d,
#'   typology_access_cities` (and `classification`, to select
#'   `config$tl_classification`), used when `baseline_financials` has a
#'   `region_3d` column. `NULL` (the default) uses the package's
#'   [tl3_typology].
#' @param storage_types Optional named character vector giving the
#'   storage type (`"byte"`, `"int"`, `"long"`, `"float"`, `"double"`) of the
#'   columns of `baseline_financials`, as stored in its `.dta` file.
#'   [run_baseline()] reads it from the file header. A `float` (or
#'   `byte`/`int`) variable rescaled to EUR thousand is rounded to single
#'   precision, as the file stores it. `NULL` (the
#'   default) treats every column as `double`.
#'
#' @return A data frame, one row per `(idf, year)`, ready to be passed to
#'   [compute_characteristics()], [compute_persistence()],
#'   [compute_contribution()], and [compute_predictors()].
#' @export
build_indicator_panel <- function(config,
                                       baseline_financials,
                                       baseline_plants = NULL,
                                       exchange_rates = NULL,
                                       tl3_typology = NULL,
                                       storage_types = NULL) {
  build_accounts_core(config, baseline_financials,
    baseline_plants = baseline_plants, exchange_rates = exchange_rates,
    tl3_typology = tl3_typology, storage_types = storage_types
  )
}

# Money variables of baseline_financials: divided by 1000 when config$monetary_unit is "EUR" (step 6).
# Kept in sync with the `money` column of `variable_dictionary` (tested).
base_money_vars <- c(
  "turnover", "added_value", "labour_costs", "operating_costs",
  "services_costs", "exp_revenues_goods", "exp_revenues_services",
  "depr_amort", "interest_costs", "intangible_fixed_assets",
  "tangible_fixed_assets", "fixed_assets", "current_assets",
  "total_assets", "loans", "total_liabilities", "cash_flow", "gross_profit"
)
# Variables whose negative values are set to missing (step 5); the `negatives_missing` column.
base_negatives_missing <- c(
  "employment", "turnover", "added_value", "exp_revenues_goods",
  "exp_revenues_services", "labour_costs", "operating_costs", "services_costs",
  "depr_amort", "interest_costs", "intangible_fixed_assets",
  "tangible_fixed_assets", "fixed_assets", "current_assets", "total_assets",
  "loans", "total_liabilities"
)
# Columns the build stops without (step 4); the "required" rows of `variable_dictionary`.
base_required_vars <- c(
  "idf", "year", "sector_3d", "sector_2d", "employment", "turnover",
  "sector_1d", "region_2d"
)

#' Shared body of the baseline and the trade indicator builds
#'
#' The trade build is the baseline build with a trade block added and a few
#' steps changed. With `trade_panel = NULL` this builds the baseline panel;
#' with the firm-year trade panel from [aggregate_trade_flows()] it builds the
#' trade panel. The differences are marked `trade:` below.
#' @noRd
build_accounts_core <- function(config,
                                baseline_financials,
                                baseline_plants = NULL,
                                exchange_rates = NULL,
                                tl3_typology = NULL,
                                storage_types = NULL,
                                trade_panel = NULL) {
  trade <- !is.null(trade_panel)
  data <- baseline_financials

  # --- Step 2: optional plant-count / multiplant flag ------------------------
  if (!is.null(baseline_plants)) {
    plant_counts <- baseline_plants %>%
      dplyr::distinct(.data$idf, .data$idp, .data$year) %>%
      dplyr::count(.data$idf, .data$year, name = "number_plants") %>%
      dplyr::mutate(multiplant = dplyr::if_else(.data$number_plants > 1, 1, 0))
    # Where a firm-year has plant records the computed counts win; a
    # baseline_financials that already carries number_plants/multiplant keeps its
    # own values elsewhere.
    data <- dplyr::left_join(
      data, dplyr::rename(plant_counts, .number_plants = "number_plants", .multiplant = "multiplant"),
      by = c("idf", "year")
    )
    for (v in c("number_plants", "multiplant")) {
      fresh <- data[[paste0(".", v)]]
      data[[v]] <- if (has_column(data, v)) dplyr::coalesce(as.numeric(fresh), as.numeric(data[[v]])) else fresh
      data[[paste0(".", v)]] <- NULL
    }
  }

  # --- trade: merge the firm-year trade panel onto baseline_financials -------------
  # Every baseline_financials firm-year is kept, trade-only firm-years are dropped.
  # Firm-years with no trade record are non-exporters / non-importers (value 0).
  if (trade) {
    in_trade <- !is.na(collapse::fmatch(list(as.double(data$idf), as.double(data$year)),
                                        list(as.double(trade_panel$idf), as.double(trade_panel$year))))
    flows <- attr(trade_panel, "flows")
    if (is.null(flows)) flows <- c(1, 2)
    data <- dplyr::left_join(data, trade_panel, by = c("idf", "year"))
    # a flow absent from the whole trade file stays unknown, also for non-traders
    for (v in c("imp_value", "exp_value")[c(1, 2) %in% flows]) data[[v]][!in_trade] <- 0
  }

  # --- Step 4: validation and normalization -----------------------------------
  data$country <- NULL # Orbis JY artifact

  missing_vars <- setdiff(base_required_vars, names(data))
  if (length(missing_vars) > 0) {
    rlang::abort(
      sprintf(
        "Missing required column(s): %s. See vignette(\"input-data\", package = \"OECDscaleup\").",
        paste(missing_vars, collapse = ", ")
      ),
      class = "OECDscaleup_data_error"
    )
  }

  string_vars <- c("region_2d", "sector_1d")
  numeric_vars <- c("idf", "year", "sector_3d", "sector_2d", "employment", "turnover")
  if (has_column(data, "birth_year")) numeric_vars <- c(numeric_vars, "birth_year")
  for (v in string_vars) {
    if (!is.character(data[[v]])) {
      rlang::abort(sprintf("`%s` must be a string column.", v), class = "OECDscaleup_data_error")
    }
  }
  for (v in numeric_vars) {
    if (!is.numeric(data[[v]])) {
      rlang::abort(sprintf("`%s` must be numeric.", v), class = "OECDscaleup_data_error")
    }
  }

  # Excluded sectors. The section letters differ between NACE revisions (in Rev. 2.1, K, O, T and
  # U are other sections than in Rev. 2), so the declared revision is checked, Rev. 2.1 codes are
  # brought to Rev. 2 (nace_to_rev2()), and the excluded sectors are found by division (the same
  # divisions in both revisions), by letter only when the division is missing.
  data <- nace_to_rev2(data, config)
  data <- data[!nace_excluded(data$sector_1d, data$sector_2d), ]

  # sector_L: computed on the *raw* sector_1d, before any "." -> NA normalization,
  # so a missing sector_1d yields 0 here, not a missing value.
  # trade: no sector_L
  if (!trade) data$sector_L <- as.integer(!is.na(data$sector_1d) & data$sector_1d == "L")

  # "." and "" become missing. The code table of sector_1d (its codes in the
  # stored panel) is fixed here, before the year trimming below drops rows.
  data$sector_1d[data$sector_1d %in% c(".", "")] <- NA_character_
  encode_levels <- list(sector_1d = code_table(data$sector_1d))

  # --- Step 5: clean implausible negative financial values --------------------
  negative_clean_vars <- base_negatives_missing
  # trade: the trade values are cleaned too (the export-revenue variables are
  # cleaned and rescaled as in the baseline build).
  if (trade) negative_clean_vars <- c(negative_clean_vars, "exp_value", "imp_value")
  for (v in intersect(negative_clean_vars, names(data))) {
    data[[v]] <- dplyr::if_else(data[[v]] < 0, NA_real_, data[[v]])
  }

  # --- Step 6: money variables in EUR thousand -------------------------------
  # Every money variable (base_money_vars, including cash_flow and gross_profit,
  # so that ratios such as findep_rat4 do not mix units) is divided by 1000 when
  # config$monetary_unit is "EUR". The trade build uses the same list.
  if (identical(config$monetary_unit, "EUR")) {
    rescale_vars <- base_money_vars
    # a float (or byte/int) variable is stored as float after the division, so
    # the stored result is the single-precision rounding of the quotient
    for (v in intersect(rescale_vars, names(data))) {
      orig_type <- if (v %in% names(storage_types)) storage_types[[v]] else NA_character_
      to_float <- type_after_rescale(orig_type) == "float"
      data[[v]] <- if (to_float) as_float32(data[[v]] / 1000) else data[[v]] / 1000
    }
  }
  check_monetary_unit(data, config)

  # --- Step 7: trim implausible years -----------------------------------------
  year_bounds <- stats::quantile(data$year, probs = c(0.01, 0.99), na.rm = TRUE, type = 2)
  data$year <- dplyr::if_else(
    data$year < year_bounds[[1]] | data$year > year_bounds[[2]],
    NA_real_, data$year
  )
  data <- dplyr::filter(data, !is.na(.data$year))
  ymin <- min(data$year)
  ymax <- max(data$year)

  # --- Step 8: national-currency turnover for non-Euro countries --------------
  if (config$country %in% country_settings$non_euro) {
    rates <- rates_or_default(exchange_rates, config) %>%
      dplyr::filter(.data$country == config$country) %>%
      dplyr::select("year", "rate")
    data <- dplyr::left_join(data, rates, by = "year")
    data$turnover_nat <- as_float32(data$turnover * data$rate)
    if (trade) data$exports_nat <- as_float32(data$exp_value * data$rate)
    data$rate <- NULL
  }

  # --- Step 9: panel integrity check ------------------------------------------
  if (anyDuplicated(data[c("idf", "year")]) > 0) {
    rlang::abort(
      "Duplicate (idf, year) pairs found - a firm must appear at most once per year.",
      class = "OECDscaleup_data_error"
    )
  }

  # --- Step 10: drop implausible growth "jumps" -------------------------------
  # A spike (e.g. 20-200-20) or dip is a year whose growth in and growth out are
  # both above 150% (mid-point growth rate) with opposite signs, for firms
  # averaging 20+ employees over the year before, the spike and the year after.
  # The value of the spike year itself is set to missing.
  turnover_type <- if (config$country %in% country_settings$non_euro) "turnover_nat" else "turnover"
  for (v in c("employment", turnover_type)) {
    gr <- as_float32(panel_diff1(data[[v]], data$idf, data$year) /
      (0.5 * (data[[v]] + panel_lag(data[[v]], 1, data$idf, data$year))))
    f1_gr <- panel_lead(gr, 1, data$idf, data$year)
    avg3 <- (panel_lag(data$employment, 1, data$idf, data$year) + data$employment +
      panel_lead(data$employment, 1, data$idf, data$year)) / 3
    jump <- !is.na(gr) & !is.na(f1_gr) & abs(gr) > 1.5 & abs(f1_gr) > 1.5 &
      (gr * f1_gr) < 0 & !is.na(avg3) & avg3 >= 20
    data[[v]] <- dplyr::if_else(jump, NA_real_, data[[v]])
    if (v == "turnover_nat") {
      data$turnover <- dplyr::if_else(jump, NA_real_, data$turnover)
    }
  }

  # --- Step 11: entry (first appearance) and exit (last appearance) ----------
  data$.max_y <- group_fill(data$year, data$idf, "max") # (year is never missing here)
  data$.min_y <- group_fill(data$year, data$idf, "min")

  age_cat_supplied <- has_column(data, "age_cat")
  # With both age_cat and birth_year supplied, birth_year is used (exact age,
  # entry and L3age); the supplied age_cat is kept as the age category.
  birth_year_supplied <- has_column(data, "birth_year") && any(!is.na(data$birth_year))
  if (age_cat_supplied && !birth_year_supplied) {
    # Branch A: age_cat supplied directly in the raw data.
    # na_as_largest(): a missing age_cat compares FALSE to 0, it does not give NA (see na_as_largest()).
    data$entry <- as.integer(data$year == data$.min_y & data$year > ymin & na_as_largest(data$age_cat) == 0)
    birth_year_at_entry <- dplyr::if_else(data$entry == 1, data$year, NA_real_)
    data$birth_year <- group_fill(birth_year_at_entry, data$idf, "mean")
    data$birth_year[is.nan(data$birth_year)] <- NA_real_
    data$entry <- dplyr::if_else(data$year == ymin, NA_real_, data$entry)
  } else {
    # Branch B: birth_year supplied directly in the raw data (required here).
    if (!has_column(data, "birth_year")) {
      rlang::abort(
        "Either `age_cat` or `birth_year` must be present in the raw data.",
        class = "OECDscaleup_data_error"
      )
    }
    data$birth_year <- group_fill(data$birth_year, data$idf, "min")
    data$birth_year[is.infinite(data$birth_year)] <- NA_real_
    if (!has_column(data, "age")) {
      data$age <- data$year - data$birth_year
    }
    data$age <- dplyr::if_else(data$age < 0, NA_real_, data$age)
    data$L3age <- panel_lag(data$age, 3, data$idf, data$year)

    data$entry <- as.integer(
      na_as_largest(data$year) == na_as_largest(data$birth_year) |
        (na_as_largest(data$age) < 2 & data$year == data$.min_y & data$year > ymin)
    )
    # rows sorted by idf, then year; only a firm's first entry counts, and the
    # years before it are dropped
    data <- data[order(data$idf, data$year), ]
    cumsum_entry <- collapse::fcumsum(data$entry, g = data$idf)
    data$entry <- dplyr::if_else(cumsum_entry > 1, 0L, data$entry)
    entry_tot <- group_fill(data$entry, data$idf, "sum")
    data <- data[!(cumsum_entry == 0 & entry_tot >= 1), ]
    data$entry <- dplyr::if_else(is.na(data$birth_year) & data$.min_y == ymin, NA_real_, data$entry)
  }

  if (!has_column(data, "birth_year")) {
    birth_year_at_entry <- dplyr::if_else(data$entry == 1, data$year, NA_real_)
    data$birth_year <- group_fill(birth_year_at_entry, data$idf, "mean")
    data$birth_year[is.nan(data$birth_year)] <- NA_real_
  }
  data$birth_year <- dplyr::if_else(data$birth_year > ymax, NA_real_, data$birth_year)

  if (!has_column(data, "exit")) {
    data$exit <- as.integer(data$year == data$.max_y & data$year < ymax)
    data$exit <- dplyr::if_else(data$year == ymax, NA_real_, data$exit)
  }
  data$.max_y <- NULL
  data$.min_y <- NULL

  # --- trade: exporters, importers, first-time exporters ------------------------
  if (trade) {
    for (pr in c("exp", "imp")) {
      v <- data[[paste0(pr, "_value")]]
      flag <- as.integer(!is.na(v) & v > 0)
      flag[is.na(v)] <- NA # a missing value (e.g. an import-only firm's exports) is not a 0
      data[[paste0(pr, "orter")]] <- flag
    }
    # 3-year lags, stored as float
    for (v in intersect(c("exporter", "importer", "exp_value", "exp_products", "exp_all_partners",
                          "exp_eu_partners", "exp_core_prod"), names(data))) {
      data[[paste0("L3", v)]] <- as_float32(panel_lag(data[[v]], 3, data$idf, data$year))
    }
    # first year a firm is seen exporting; y4 = within t-3..t
    data$f_exporter <- first_occurrence_flag(data$idf, data$year, data$exporter)
    f <- data$f_exporter
    y4 <- f == 1
    for (k in 1:3) y4 <- y4 | na_as_largest(panel_lag(f, k, data$idf, data$year)) == 1
    y4 <- as.integer(y4)
    never_known <- group_fill(as.integer(!is.na(data$exporter)), data$idf, "max") == 0
    y4[never_known] <- NA
    # A firm already exporting in its first observed year may have exported
    # before the data start, so whether it is a first-time exporter in t-3..t is
    # unknown while that year lies in the window (unless it is the firm's entry
    # year).
    first_year <- group_fill(data$year, data$idf, "min")
    at_first <- data$year == first_year
    exports_at_first <- group_fill(as.integer(at_first & na_as_largest(data$exporter) == 1 &
                                                na_as_largest(data$entry) != 1), data$idf, "max") == 1
    y4[exports_at_first & first_year >= data$year - 3] <- NA
    data$y4_exporter <- y4
  }

  # --- Step 12: growth rates and HGF flags ------------------------------------
  for (spec in list(
    list(lab = "employment", var = "employment"),
    list(lab = "turnover", var = turnover_type)
  )) {
    lab <- spec$lab
    v <- spec$var
    l3v <- panel_lag(data[[v]], 3, data$idf, data$year)
    l1v <- panel_lag(data[[v]], 1, data$idf, data$year)
    f1v <- panel_lead(data[[v]], 1, data$idf, data$year)
    l3emp <- panel_lag(data$employment, 3, data$idf, data$year)

    # stored as float, then values above the p99 of the stored values set to missing
    growth3y <- winsorize_upper(as_float32(data[[v]] / l3v - 1))
    growth1y <- winsorize_upper(as_float32(data[[v]] / l1v - 1))
    futgrowth <- winsorize_upper(as_float32(f1v / data[[v]] - 1))
    data[[paste0(lab, "_growth3y")]] <- growth3y
    data[[paste0(lab, "_growth1y")]] <- growth1y
    data[[paste0(lab, "_futgrowth")]] <- futgrowth

    # in-expression ratio (double); x/0 is missing, so l3.var == 0 never qualifies
    ratio3y <- finite_or_na(data[[v]] / l3v)
    eligible <- !is.na(ratio3y) & !is.na(l3emp) & l3emp >= 10
    # micro = employers with fewer than 10 employees at t-3 (0 < l3emp < 10)
    eligible_micro <- !is.na(ratio3y) & !is.na(l3emp) & l3emp > 0 & l3emp < 10
    cagr <- pow_exp_log(ratio3y, 1 / 3) - 1 # see pow_exp_log()
    hg20 <- as.integer(eligible & cagr > 0.2)
    hg10 <- as.integer(eligible & cagr > 0.1)
    mhg20 <- as.integer(eligible_micro & cagr > 0.2)
    # the pool does not involve the ratio: var and l3.var non-missing, l3.employment >= 10
    pool <- as.integer(!is.na(data[[v]]) & !is.na(l3v) & !is.na(l3emp) & l3emp >= 10)
    missing_mask <- is.na(data[[v]]) | is.na(l3v)
    hg20[missing_mask] <- NA
    hg10[missing_mask] <- NA
    mhg20[missing_mask] <- NA
    pool[missing_mask] <- NA

    data[[paste0("HG_", lab, "20")]] <- hg20
    data[[paste0("HG_", lab, "10")]] <- hg10
    data[[paste0("MHG_", lab, "20")]] <- mhg20
    data[[paste0("HG_", lab, "_pool")]] <- pool
  }
  if (!trade) data$turnover_nat <- NULL # the trade build drops it only after the HGX flags

  # --- Step 13: rename and combine HGF flags ----------------------------------
  names(data) <- gsub("HG_employment", "HGE", names(data), fixed = TRUE)
  names(data) <- gsub("HG_turnover", "HGT", names(data), fixed = TRUE)
  for (i in c("10", "20")) {
    e <- data[[paste0("HGE", i)]]
    t <- data[[paste0("HGT", i)]]
    b <- as.integer(e == 1 & t == 1)
    b[is.na(e) | is.na(t)] <- NA
    data[[paste0("HGB", i)]] <- b
  }
  # na_as_largest(): HGE/HGT can be missing; `== 1` on a missing flag is FALSE, not NA (see na_as_largest()).
  data$HGET20 <- as.integer(na_as_largest(data$HGE20) == 1 | na_as_largest(data$HGT20) == 1)
  data$HGET10 <- as.integer(na_as_largest(data$HGE10) == 1 | na_as_largest(data$HGT10) == 1)
  data$HGET_pool <- as.integer(na_as_largest(data$HGE_pool) == 1 | na_as_largest(data$HGT_pool) == 1)
  emp_missing <- is.na(data$employment) | is.na(panel_lag(data$employment, 3, data$idf, data$year))
  data$HGET10[emp_missing] <- NA
  data$HGET20[emp_missing] <- NA

  # --- trade: heavy (HGX) and light (HGNX) exporting turnover scalers -------------
  # Export growth over t-3..t of at least half the turnover growth needed to be HGT
  # (0.331 = 1.1^3 - 1, 0.728 = 1.2^3 - 1). A missing value compares as larger
  # than any number (na_as_largest()).
  if (trade) {
    exports_type <- if (config$country %in% country_settings$non_euro) "exports_nat" else "exp_value"
    ex <- data[[exports_type]]
    l3ex <- panel_lag(ex, 3, data$idf, data$year)
    l3turn <- panel_lag(data[[turnover_type]], 3, data$idf, data$year)
    for (spec in list(list(rate = "10", min_gr = 0.331), list(rate = "20", min_gr = 0.728))) {
      hgt <- data[[paste0("HGT", spec$rate)]]
      d <- na_as_largest(ex - l3ex)
      rhs <- na_as_largest((spec$min_gr / 2) * l3turn)
      known <- !is.na(ex) & !is.na(l3ex) & na_as_largest(hgt) == 1
      hgx <- as.integer(d >= rhs & known)
      hgnx <- as.integer(d < rhs & known)
      hgnx[!is.na(ex) & !is.na(l3ex) & ex == 0 & l3ex == 0] <- 0L
      unknown <- is.na(ex) | is.na(l3ex) | is.na(hgt)
      hgx[unknown] <- NA
      hgnx[unknown] <- NA
      data[[paste0("HGX", spec$rate)]] <- hgx
      data[[paste0("HGNX", spec$rate)]] <- hgnx
    }
    data$turnover_nat <- NULL
    data$exports_nat <- NULL
  }

  # --- Step 14: age and size categories ---------------------------------------
  if (!has_column(data, "age_cat")) {
    data$age_cat <- cut_lower(data$age, at = c(0, 6, 11, 9999))
  }
  data$size_cat <- cut_lower(data$employment, at = c(0, 10, 20, 50, 100, 250, 999999))
  data$size_age <- dplyr::case_when(
    data$size_cat %in% c(10, 20) & data$age_cat %in% c(0, 6) ~ "small_young",
    data$size_cat %in% c(10, 20) & data$age_cat == 11 ~ "small_old",
    TRUE ~ NA_character_
  )

  # --- Step 15: technology/sector grouping (tech_grad) ------------------------
  # replace_where(): sequential overwrite rules, in this exact order (a later
  # rule wins on overlap) - a bare if_else here would wrongly null out an
  # earlier rule's assignment whenever a later rule's condition involves a
  # missing sector_2d/sector_3d (see replace_where()'s docs).
  data$tech_grad <- NA_real_
  s2 <- data$sector_2d
  s3 <- data$sector_3d
  data$tech_grad <- replace_where(data$tech_grad, s2 %in% c(20, 21) | (s2 > 25 & s2 < 31), 1)
  data$tech_grad <- replace_where(
    data$tech_grad,
    (s2 > 4 & s2 < 10) | (s2 > 9 & s2 < 20) | (s2 > 21 & s2 < 26) | (s2 > 30 & s2 < 34), 2
  )
  # 58-63 are Advanced services, 77 Other services tradable, 90-94 and 96 Other
  # services non-tradable. 01-03, 64-66 and 84 have no group.
  data$tech_grad <- replace_where(data$tech_grad, s3 == 582 | (s2 >= 58 & s2 <= 63) | (s2 >= 69 & s2 <= 74), 3)
  data$tech_grad <- replace_where(
    data$tech_grad,
    (s2 >= 49 & s2 < 54) | (s2 > 54 & s2 < 57) | s2 == 75 | s2 == 77 | (s2 >= 78 & s2 <= 82), 4
  )
  data$tech_grad <- replace_where(data$tech_grad, s2 >= 85 & s2 <= 88, 5)
  data$tech_grad <- replace_where(data$tech_grad, s2 >= 41 & s2 <= 43, 6)
  data$tech_grad <- replace_where(
    data$tech_grad,
    (s2 > 44 & s2 < 48) | s2 == 68 | s2 == 95 | (s2 >= 35 & s2 <= 39) | (s2 >= 90 & s2 <= 94) | s2 == 96, 7
  )

  # --- trade: sector group x exporter (string, coded in the stored panel) -------
  if (trade) {
    tg <- data$tech_grad
    se <- rep(NA_character_, nrow(data))
    se <- replace_where(se, tg %in% 1:2 & na_as_largest(data$exporter) == 1, "manufact_export")
    se <- replace_where(se, tg %in% 1:2 & na_as_largest(data$exporter) == 0, "manufact_not_export")
    se <- replace_where(se, tg %in% 3:4 & na_as_largest(data$exporter) == 1, "tradable_serv_export")
    se <- replace_where(se, tg %in% 3:4 & na_as_largest(data$exporter) == 0, "tradable_serv_not_export")
    data$sector_exporter <- se
  }

  # --- Step 16: OECD STAN a38 industry grouping (ind_a38) ---------------------
  # Kept as a plain string throughout (no numeric code needed - see labels.R).
  # The list holds A38 groups only (no aggregates such as "D68T82"), so the
  # ranges do not overlap and the order of the list does not matter.
  stan_a38_codes <- c(
    "D26", "D72", "D21", "D27", "D13T15", "D85", "D28", "D05T09", "D20", "D36T39",
    "D19", "D29T30", "D84", "D62T63", "D61", "D69T71", "D16T18", "D58T60", "D22T23",
    "D24T25", "D10T12", "D73T75", "D31T33", "D94T96", "D55T56", "D90T93",
    "D35", "D41T43", "D45T47", "D77T82", "D86", "D49T53", "D87T88", "D01T03", "D68",
    "D64T66", "D97T98"
  )
  data$ind_a38 <- NA_character_
  for (code in stan_a38_codes) {
    if (nchar(code) == 3) {
      digits <- substr(code, 2, 3)
      data$ind_a38 <- replace_where(data$ind_a38, !is.na(s2) & sprintf("%02d", s2) == digits, code)
    } else {
      start <- as.numeric(substr(code, 2, 3))
      end <- as.numeric(substr(code, 5, 6))
      data$ind_a38 <- replace_where(data$ind_a38, !is.na(s2) & s2 >= start & s2 <= end, code)
    }
  }

  # --- trade: sector groups by digital intensity of the A38 industry -------------
  if (trade) {
    a38 <- data$ind_a38
    dg <- rep(NA_real_, nrow(data))
    dg[a38 %in% c("D01T03", "D05T09", "D10T12", "D35", "D36T39", "D41T43", "D49T53", "D55T56", "D68")] <- 1
    dg[a38 %in% c("D13T15", "D19", "D20", "D21", "D22T23", "D24T25", "D85", "D86", "D87T88")] <- 2
    dg[a38 %in% c("D16T18", "D26", "D27", "D28", "D31T33", "D45T47", "D58T60", "D84", "D90T93")] <- 3
    dg[a38 %in% c("D29T30", "D61", "D62T63", "D64T66", "D69T71", "D72", "D73T75", "D77T82", "D94T96")] <- 4
    data$digit_sect <- dg
  }

  # --- Step 17: region aggregation for small TL2 regions, then region x tech --
  # trade: neither the aggregation nor reg_techgrad
  if (!trade) {
    if (config$country %in% country_settings$aggregate_small_regions) {
      data <- dplyr::left_join(data, small_region_map(data), by = "region_2d")
    } else {
      data$region_adj <- data$region_2d
    }
    tech_grad_str <- decode_category(data$tech_grad, "tech_grad")
    # A missing region (empty, "." or NA) gives a missing pair, not a
    # pseudo-region "_<sector group>".
    region_known <- !is.na(data$region_adj) & !data$region_adj %in% c("", ".")
    data$reg_techgrad <- dplyr::if_else(
      region_known & !is.na(tech_grad_str),
      paste0(data$region_adj, "_", tech_grad_str), NA_character_
    )
    data$region_adj <- NULL
  }
  # "." and "" become missing
  data$region_2d[data$region_2d %in% c(".", "")] <- NA_character_

  # --- Step 18: TL3 urbanisation typology --------------------------------------
  if (has_column(data, "region_3d")) {
    # the table given, else the package's; the rows of config$tl_classification
    typ <- tl3_for_config(tl3_typology, config) %>% dplyr::select("region_3d", "typology_access_cities")
    typ$typology_access_cities <- access_code(typ$typology_access_cities)
    data <- dplyr::left_join(data, typ, by = "region_3d")
    # Only the five documented groups exist; any other value (the ".." of
    # regions without a typology) is missing.
    data$typology_UR <- dplyr::case_when(
      data$typology_access_cities == "MR-L" ~ "Large metropolitan region",
      data$typology_access_cities == "MR-M" ~ "Metropolitan region",
      data$typology_access_cities == "NMR-M" ~ "Region near a metropolitan area",
      data$typology_access_cities == "NMR-S" ~ "Region with/near a small-medium city",
      data$typology_access_cities == "NMR-R" ~ "Remote region",
      TRUE ~ NA_character_
    )
    data$typology_access_cities <- NULL
    if (!has_column(data, "typology_UR")) {
      data$typology_UR <- NULL
    } else {
      data$L3typology_UR <- panel_lag(data$typology_UR, 3, data$idf, data$year)
    }
  }

  # --- Step 19: foreign ownership -----------------------------------------------
  if (has_column(data, "uco")) {
    data$foreign_owned <- as.integer(!data$uco %in% c("", ".", config$country) & !is.na(data$uco))
    data$foreign_owned[is.na(data$uco) | data$uco %in% c("", ".")] <- NA
  }

  # --- Step 20: labour productivity ---------------------------------------------
  for (v in intersect(c("added_value", "turnover"), names(data))) {
    log_var <- as_float32(log(data[[v]] / data$employment)) # ln(0) and x/0 are missing
    bounds <- stats::quantile(log_var, probs = c(0.01, 0.99), na.rm = TRUE, type = 2)
    log_var <- dplyr::if_else(!is.na(log_var) & (log_var < bounds[[1]] | log_var > bounds[[2]]),
      NA_real_, log_var
    )
    data[[paste0("log_", v, "_emp")]] <- log_var
    data[[paste0("L3log_", v, "_emp")]] <- panel_lag(log_var, 3, data$idf, data$year)
    data[[paste0("S3log_", v, "_emp")]] <- as_float32(panel_sdiff(log_var, 3, data$idf, data$year))
  }
  # log_added_value_emp (and its L3) is renamed labour_prod; S3log_added_value_emp keeps its name
  names(data)[names(data) == "log_added_value_emp"] <- "labour_prod"
  names(data)[names(data) == "L3log_added_value_emp"] <- "L3labour_prod"
  for (v in c("employment", "turnover")) {
    data[[paste0("L3", v)]] <- as_float32(panel_lag(data[[v]], 3, data$idf, data$year))
    data[[paste0("S3", v)]] <- as_float32(panel_sdiff(data[[v]], 3, data$idf, data$year))
  }

  # --- Step 21: labour share, average wage, capital intensity --------------------
  # Labour share is labour costs over turnover, not value added, by design; it
  # is also used for the MFP weights below.
  if (has_column(data, "labour_costs")) {
    data$labour_share <- as_float32(data$labour_costs / data$turnover)
    data$avg_wage <- as_float32(data$labour_costs / data$employment)
    data$L3labour_share <- panel_lag(data$labour_share, 3, data$idf, data$year)
    data$L3avg_wage <- panel_lag(data$avg_wage, 3, data$idf, data$year)
  }
  if (has_column(data, "tangible_fixed_assets")) {
    data$phys_assets <- as_float32(data$tangible_fixed_assets / data$turnover)
    data$L3phys_assets <- panel_lag(data$phys_assets, 3, data$idf, data$year)
  }

  # --- Step 22: multi-factor productivity (Solow residual) ------------------------
  # Each intermediate is stored as float and stays in the panel.
  if (has_column(data, "added_value") && has_column(data, "tangible_fixed_assets") &&
    has_column(data, "labour_share")) {
    data$va <- as_float32(log(data$added_value))
    data$sl <- as_float32(1 - data$labour_share)
    data$k <- as_float32(log(data$tangible_fixed_assets))
    data$slk <- as_float32(data$sl * data$k)
    data$l <- as_float32(log(data$employment))
    data$sll <- as_float32(data$labour_share * data$l)
    data$MFP <- as_float32(exp(data$va - data$slk - data$sll))
    data$L3MFP <- panel_lag(data$MFP, 3, data$idf, data$year)
    data$MFP_gr <- as_float32((data$MFP - data$L3MFP) / data$L3MFP)
  }

  # --- Step 23: acquisition indicator -----------------------------------------------
  d1emp <- as_float32(panel_diff1(data$employment, data$idf, data$year))
  sharegr1 <- as_float32(d1emp / data$S3employment)
  sharegr2 <- as_float32(panel_lag(d1emp, 1, data$idf, data$year) / data$S3employment)
  sharegr3 <- as_float32(panel_lag(d1emp, 2, data$idf, data$year) / data$S3employment)
  acquisition <- as.integer(
    (!is.na(sharegr1) & sharegr1 > 0.8) | (!is.na(sharegr2) & sharegr2 > 0.8) |
      (!is.na(sharegr3) & sharegr3 > 0.8)
  ) * as.integer(!is.na(data$S3employment) & data$S3employment > 10)
  acquisition[is.na(data$S3employment) | is.na(sharegr1) | is.na(sharegr2) | is.na(sharegr3)] <- NA
  data$acquisition <- acquisition

  # --- Step 25: lag a broad set of category/context variables 3 years --------------
  groups <- c(
    "year", "sector_1d", "sector_2d", "sector_3d", "tech_grad", "age_cat", "size_cat",
    "region_2d", "multiplant", "independent", "foreign_owned", "reg_techgrad", "ind_a38",
    "size_age"
  )
  if (trade) groups <- c(setdiff(groups, "reg_techgrad"), "sector_exporter", "digit_sect")
  for (gr in intersect(groups, names(data))) {
    data[[paste0("L3", gr)]] <- panel_lag(data[[gr]], 3, data$idf, data$year)
  }
  data$L3young <- as.integer(data$L3age_cat == 0)
  data$L3young[is.na(data$L3age_cat)] <- NA

  # --- Step 26: drop always-missing columns -----------------------------------------
  keep_always <- c("year", "idf")
  for (v in setdiff(names(data), keep_always)) {
    if (sum(!is.na(data[[v]])) == 0) {
      data[[v]] <- NULL
    }
  }

  # Code tables of the string categories (sector_1d was fixed before the year
  # trimming; no rows are dropped after this point). Used to store the
  # categories as labelled codes in the .dta panel and for the regression term
  # names.
  for (v in c("size_age", "ind_a38", "reg_techgrad", "region_2d", "sector_exporter")) {
    if (v %in% names(data)) encode_levels[[v]] <- code_table(data[[v]])
  }
  if ("typology_UR" %in% names(data)) {
    # a typology file with its own `typology_UR` value label: its codes are kept and extended
    existing <- if (!is.null(tl3_typology)) attr(tl3_typology[["typology_UR"]], "labels") else NULL
    if (!is.null(existing)) existing <- stats::setNames(as.double(existing), names(existing))
    encode_levels$typology_UR <- code_table(data$typology_UR, existing)
  }
  out <- dplyr::as_tibble(data)
  attr(out, "code_table") <- encode_levels
  # A user-supplied age_cat keeps the value label it arrived with (none if it
  # had none); the package's age labels apply only to an age_cat it builds itself.
  if (age_cat_supplied) attr(out, "age_cat_labels") <- list(attr(baseline_financials$age_cat, "labels"))
  out
}

#' Which TL2 regions are merged into their TL1 region (small-region aggregation)
#'
#' A TL2 region is "small" when it averages fewer than 100 HGET10 firms a year.
#' All TL2 regions of a TL1 are merged into the TL1 when the small ones hold
#' more than half of the TL1's HGET10 firms.
#'
#' A TL1 without any small TL2 has share 0 (not merged); a TL1 whose regions
#' are all small but have no HGET10 firm at all (0/0) has share 1 (merged).
#'
#' @param data Panel with `region_2d`, `year` and `HGET10`.
#' @return Data frame with `region_2d` and `region_adj` (TL1 code or `region_2d`).
#' @noRd
small_region_map <- function(data) {
  region_avg <- data %>%
    dplyr::group_by(.data$region_2d, .data$year) %>%
    dplyr::summarise(HGET10 = sum(.data$HGET10, na.rm = TRUE), .groups = "drop") %>%
    dplyr::group_by(.data$region_2d) %>%
    dplyr::summarise(HGET10 = mean(.data$HGET10, na.rm = TRUE), .groups = "drop") %>%
    dplyr::mutate(region_1d = substr(.data$region_2d, 1, 3), small = .data$HGET10 < 100)
  shares <- region_avg %>%
    dplyr::group_by(.data$region_1d) %>%
    dplyr::summarise(
      n_total = sum(.data$HGET10, na.rm = TRUE),
      n_small = sum(.data$HGET10[.data$small], na.rm = TRUE),
      any_small = any(.data$small),
      .groups = "drop"
    ) %>%
    dplyr::mutate(share_small = dplyr::case_when(
      !.data$any_small ~ 0,
      .data$n_total == 0 ~ 1,
      TRUE ~ .data$n_small / .data$n_total
    ))
  region_avg %>%
    dplyr::left_join(shares, by = "region_1d") %>%
    dplyr::mutate(region_adj = dplyr::if_else(.data$share_small > 0.5, .data$region_1d, .data$region_2d)) %>%
    dplyr::select("region_2d", "region_adj")
}

#' Convert indicator_panel to its .dta storage (labelled numeric categories)
#'
#' String categories become numeric codes in byte sort order; categories with
#' a value label (`value_labels`) keep their codes and gain the labels; the
#' `L3` copies share their base variable's codes and labels.
#'
#' @param data Output of [build_indicator_panel()].
#' @return `data` with category columns as `haven_labelled` doubles.
#' @noRd
to_dta_panel <- function(data) {
  levels <- attr(data, "code_table")
  for (v in c("sector_1d", "size_age", "ind_a38", "reg_techgrad", "region_2d", "typology_UR", "sector_exporter")) {
    if (!v %in% names(data)) next
    lv <- levels[[v]]
    if (is.null(lv)) lv <- code_table(data[[v]])
    for (col in intersect(c(v, paste0("L3", v)), names(data))) data[[col]] <- encode_codes(data[[col]], lv)
  }
  user_age <- attr(data, "age_cat_labels")
  for (v in c("age_cat", "size_cat", "tech_grad", "multiplant", "independent", "foreign_owned", "digit_sect")) {
    map <- value_labels[[v]]
    labs <- stats::setNames(as.double(names(map)), unname(map))
    if (v == "age_cat" && !is.null(user_age)) labs <- user_age[[1]]
    for (col in intersect(c(v, paste0("L3", v)), names(data))) {
      x <- as.double(haven::zap_labels(data[[col]]))
      data[[col]] <- if (is.null(labs)) x else haven::labelled(x, labels = labs)
    }
  }
  data
}

#' Read back the string categories of a stored indicators panel
#'
#' The inverse of the first loop of `to_dta_panel()`: the categories that
#' are strings in [build_indicator_panel()] (sector, size-age, A38
#' industry, region, region-sector, urban/rural type, sector-exporter group)
#' are stored as labelled codes in the .dta panel and become their label text
#' again, so the tables computed from the file carry the same group labels as
#' those computed in memory.
#'
#' @param data A panel read with `haven::read_dta()`.
#' @return `data` with those columns as character.
#' @noRd
from_dta_panel <- function(data) {
  for (v in c("sector_1d", "size_age", "ind_a38", "reg_techgrad", "region_2d", "typology_UR", "sector_exporter")) {
    for (col in intersect(c(v, paste0("L3", v)), names(data))) {
      if (inherits(data[[col]], "haven_labelled")) {
        data[[col]] <- as.character(haven::as_factor(data[[col]], levels = "default"))
      }
    }
  }
  data
}
