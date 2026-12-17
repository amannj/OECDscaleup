#' Country-specific settings
#'
#' Four country lists set defaults of the build that depend on the national
#' data source (steps 6, 8 and 17 of [build_indicator_panel()]): which
#' countries deliver money in euros, which have a national currency other
#' than the euro, and where small TL2 regions are merged. Countries are ISO3
#' codes. A new country is added by editing these lists.
#'
#' @format A named list with four character vectors:
#' \describe{
#'   \item{rescale_to_thousands}{Countries whose raw financial variables are
#'     supplied in EUR and divided by 1000, unless the configuration says
#'     otherwise ([config_scaleup()]'s `monetary_unit`): `PRT, ESP, ROU, SVN, HUN`.}
#'   \item{non_euro}{Countries with a national currency other than the euro:
#'     their turnover is converted back to national currency with the
#'     exchange rates (see `exchange_rates` in [config_scaleup()]) before
#'     growth is computed, so that growth does not move with the exchange
#'     rate: `DNK, HUN, ROU, CAN, HRV`.}
#'   \item{aggregate_small_regions}{Countries where TL2 regions with a thin
#'     count of HGET10 scalers get coarsened up to the TL1 level:
#'     `AUT, CAN, HUN, ITA, NLD, ESP, ROU`.}
#'   \item{trade_values_in_eur}{Trade extension: countries whose `trade_value`
#'     is supplied in EUR and divided by 1000, unless the configuration says
#'     otherwise ([config_scaleup()]'s `trade_monetary_unit`): `PRT, HUN`.}
#' }
#' @export
country_settings <- list(
  rescale_to_thousands = c("PRT", "ESP", "ROU", "SVN", "HUN"),
  non_euro = c("DNK", "HUN", "ROU", "CAN", "HRV"),
  aggregate_small_regions = c("AUT", "CAN", "HUN", "ITA", "NLD", "ESP", "ROU"),
  trade_values_in_eur = c("PRT", "HUN")
)
