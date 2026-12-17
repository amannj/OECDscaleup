#' Collapse transaction-level trade data to a firm-year panel
#'
#' The raw trade file has one row per firm, year, flow (`trade_type`
#' 1 = import, 2 = export), destination country and CN8 product. The result
#' has one row per firm-year with, for each flow, the total value, the number
#' of distinct 6-digit products and the largest product's share; for exports
#' also the number of destination countries (all and EU). Imports have no
#' partner country in the data, so their partner counts are dropped.
#'
#' Values are stored as `float` totals and `double` sums; products whose 6-digit total is
#' below 1 (thousand EUR) are blanked before the counts; a flow whose values
#' were all missing stays missing after the collapse (which would sum them to
#' 0); a flow that is entirely absent stays missing for every firm.
#'
#' @param config A `scaleup_config` from [config_scaleup()].
#' @param trade_transactions Data frame with `idf, year, trade_type, trade_value`
#'   (numeric) and `code_destin, prod_code` (string), as in the `trade_transactions`
#'   rows of [variable_dictionary] (`vignette("input-trade-data")`).
#' @param storage_types Optional storage types of `trade_transactions`'s columns
#'   (see [build_indicator_panel()]); used for the PT/HU rescaling.
#' @return A data frame, one row per `(idf, year)` present in `trade_transactions`.
#' @export
aggregate_trade_flows <- function(config, trade_transactions, storage_types = NULL) {
  d <- as.data.frame(trade_transactions)
  required <- trade_required_vars
  miss <- setdiff(required, names(d))
  if (length(miss)) {
    rlang::abort(sprintf("Missing required trade column(s): %s. See vignette(\"input-trade-data\", package = \"OECDscaleup\").",
                         paste(miss, collapse = ", ")), class = "OECDscaleup_data_error")
  }
  for (v in c("code_destin", "prod_code")) {
    if (!is.character(d[[v]])) rlang::abort(sprintf("`%s` must be a string column.", v), class = "OECDscaleup_data_error")
  }
  for (v in c("idf", "year", "trade_value", "trade_type")) {
    if (!is.numeric(d[[v]])) rlang::abort(sprintf("`%s` must be numeric.", v), class = "OECDscaleup_data_error")
  }
  d <- d[required]
  for (v in c("idf", "year", "trade_value", "trade_type")) d[[v]] <- as.double(haven::zap_labels(d[[v]]))
  d$code_destin[is.na(d$code_destin)] <- ""
  d$prod_code[is.na(d$prod_code)] <- ""

  # Trade values to EUR thousand when supplied in EUR (config$trade_monetary_unit;
  # by default the countries in country_settings$trade_values_in_eur).
  unit <- if (is.null(config$trade_monetary_unit)) {
    if (config$country %in% country_settings$trade_values_in_eur) "EUR" else "EUR thousand"
  } else config$trade_monetary_unit
  if (identical(unit, "EUR")) {
    orig_type <- if ("trade_value" %in% names(storage_types)) storage_types[["trade_value"]] else NA_character_
    d$trade_value <- d$trade_value / 1000
    if (type_after_rescale(orig_type) == "float") d$trade_value <- as_float32(d$trade_value)
  }

  d$prod_code <- substr(d$prod_code, 1, 6)
  # group keys as integer ids (firm, year, flow)
  flow <- collapse::group(d$idf, d$year, d$trade_type)
  # the product total counts a missing value as 0 and is stored as float
  value_prod_total <- as_float32(group_sum(d$trade_value, collapse::group(flow, d$prod_code)))

  # Products are told apart by their 6-character code (as a string, so codes
  # with letters work and leading zeros count). "" and "." are a missing code.
  pc <- trimws(d$prod_code)
  pc[pc %in% c("", ".")] <- NA_character_
  d$prod_code <- pc

  # a flow whose values are all missing must not become 0 in the collapse
  miss_value <- group_all(is.na(d$trade_value), flow)

  # products below 1 (EUR thousand) are excluded
  small <- value_prod_total < 1
  d$prod_code[small] <- NA
  d$trade_value[small] <- NA
  d$code_destin[small] <- ""

  # destination country (exports only)
  country_code <- ifelse(na_as_largest(d$trade_type) == 2, d$code_destin, "")
  country_code[country_code == "."] <- ""

  # one row per distinct partner and product (the first; any one does)
  partner_key <- collapse::group(flow, country_code)
  unique_trade_partner <- ifelse(country_code != "", as.integer(!duplicated(partner_key)), NA_integer_)
  prod_key <- collapse::group(flow, d$prod_code)
  unique_product <- ifelse(!is.na(d$prod_code), as.integer(!duplicated(prod_key)), NA_integer_)

  # share of each product in the flow (totals and share stored as float)
  total_tmp <- as_float32(group_sum(d$trade_value, flow))
  total_prod <- as_float32(group_sum(d$trade_value, prod_key))
  share_product <- ifelse(na_as_largest(unique_product) == 1, as_float32(total_prod / total_tmp), NA_real_)
  share_product[!is.finite(share_product)] <- NA_real_

  # EU partner, by EU membership in the year: the UK up to 2020, Croatia from
  # 2013 (it joined in July 2013).
  eu27 <- c("AUT", "BEL", "BGR", "CZE", "DEU", "EST", "IRL", "GRC", "ESP", "FRA", "HRV", "HUN", "CYP", "ITA",
            "LVA", "LTU", "LUX", "MLT", "NLD", "POL", "PRT", "ROU", "SVK", "SVN", "DNK", "FIN", "SWE")
  in_eu <- country_code %in% eu27
  in_eu[country_code == "HRV" & d$year < 2013] <- FALSE
  in_eu[country_code == "GBR" & d$year <= 2020] <- TRUE
  EU <- as.integer(in_eu & na_as_largest(unique_trade_partner) == 1)
  EU[country_code == ""] <- NA

  g <- data.frame(idf = d$idf, year = d$year, trade_type = d$trade_type,
                  trade_value = d$trade_value, unique_trade_partner, EU, unique_product, share_product,
                  miss_value)
  out <- g %>%
    dplyr::group_by(.data$trade_type, .data$idf, .data$year) %>%
    dplyr::summarise(
      value = sum(.data$trade_value, na.rm = TRUE),
      all_partners = sum(.data$unique_trade_partner, na.rm = TRUE),
      eu_partners = sum(.data$EU, na.rm = TRUE),
      products = sum(.data$unique_product, na.rm = TRUE),
      core_prod = if (all(is.na(.data$share_product))) NA_real_ else max(.data$share_product, na.rm = TRUE),
      miss_value = all(.data$miss_value),
      miss_all_partners = all(is.na(.data$unique_trade_partner)),
      miss_eu_partners = all(is.na(.data$EU)),
      miss_products = all(is.na(.data$unique_product)),
      .groups = "drop"
    )
  # restore what was missing before the collapse summed it to 0
  for (v in c("all_partners", "eu_partners", "products")) out[[v]][out[[paste0("miss_", v)]]] <- NA
  out$value[out$miss_value] <- NA
  out <- out[c("trade_type", "idf", "year", "value", "all_partners", "eu_partners", "products", "core_prod")]

  # reshape wide by flow
  types <- sort(unique(out$trade_type))
  if (anyNA(types)) {
    rlang::abort("`trade_type` has missing values.", class = "OECDscaleup_data_error")
  }
  # A flow absent from the whole file (no import or no export rows) is unknown:
  # its variables are missing for every firm.
  flows <- intersect(c(1, 2), types)
  if (!length(flows)) {
    rlang::abort("The trade data have neither import (trade_type 1) nor export (trade_type 2) rows.",
                 class = "OECDscaleup_data_error")
  }
  vars <- c("value", "all_partners", "eu_partners", "products", "core_prod")
  wide <- dplyr::distinct(out[c("idf", "year")])
  for (t in union(c(1, 2), types)) {
    prefix <- if (t == 1) "imp_" else if (t == 2) "exp_" else NULL
    new_names <- if (is.null(prefix)) paste0("trade_", vars, t) else paste0(prefix, vars)
    if (!t %in% types) {
      for (v in new_names) wide[[v]] <- NA_real_
      next
    }
    part <- out[out$trade_type == t, setdiff(names(out), "trade_type")]
    names(part)[match(vars, names(part))] <- new_names
    wide <- dplyr::left_join(wide, part, by = c("idf", "year"))
    # a firm-year in the trade file without this flow has none of it, i.e. 0,
    # like a firm that does not appear in the trade file at all (so an
    # import-only firm is a non-exporter)
    no_flow <- is.na(collapse::fmatch(list(wide$idf, wide$year), list(part$idf, part$year)))
    wide[[new_names[1]]][no_flow] <- 0
  }
  attr(wide, "flows") <- flows
  # import partners come from code_origin, which the package does not use: always empty, dropped
  if (sum(!is.na(wide$imp_all_partners)) == 0) {
    wide$imp_all_partners <- NULL
    wide$imp_eu_partners <- NULL
  }
  out <- dplyr::as_tibble(wide)
  attr(out, "flows") <- flows
  out
}

# egen total(): group sums with missing as 0, broadcast to the rows. `g` holds
# integer group ids 1..n (collapse::group()). Each group is summed with base
# sum() in row order, as stats::ave() did (collapse::fsum() accumulates in
# double, not long double, and can differ in the last bit).
group_sum <- function(x, g) {
  x0 <- x
  x0[is.na(x0)] <- 0
  g <- as.integer(g)
  f <- structure(g, levels = as.character(seq_len(max(g, 0L))), class = "factor")
  vapply(split(x0, f), sum, numeric(1), USE.NAMES = FALSE)[g]
}

# TRUE on every row of a group whose x is TRUE on all rows
group_all <- function(x, g) {
  group_fill(as.integer(!x), as.integer(g), "max") == 0
}

#' Build the trade extension's firm-year panel (`trade_indicator_panel`)
#'
#' The panel of [build_indicator_panel()] with the firm-year
#' trade panel ([aggregate_trade_flows()]) merged in, and exporter/importer flags,
#' first-time exporters (`y4_exporter`), heavy/light exporting turnover
#' scalers (`HGX10/20`, `HGNX10/20`), `sector_exporter` and `digit_sect`
#' added. Regions are not aggregated and there is no `reg_techgrad`.
#'
#' @inheritParams build_indicator_panel
#' @param trade_transactions The transaction-level trade data (see [aggregate_trade_flows()]).
#' @param trade_storage_types Optional storage types of `trade_transactions`.
#' @return A data frame, one row per `(idf, year)` of `baseline_financials`, ready
#'   for [compute_trade_characteristics()].
#' @export
build_trade_indicator_panel <- function(config,
                                            baseline_financials,
                                            trade_transactions,
                                            baseline_plants = NULL,
                                            exchange_rates = NULL,
                                            tl3_typology = NULL,
                                            storage_types = NULL,
                                            trade_storage_types = NULL) {
  panel <- aggregate_trade_flows(config, trade_transactions, storage_types = trade_storage_types)
  build_accounts_core(config, baseline_financials,
    baseline_plants = baseline_plants, exchange_rates = exchange_rates,
    tl3_typology = tl3_typology, storage_types = storage_types, trade_panel = panel
  )
}

# Columns of trade_transactions the trade build stops without; the trade_transactions rows of `variable_dictionary` (tested).
trade_required_vars <- c("idf", "year", "trade_value", "trade_type", "code_destin", "prod_code")
