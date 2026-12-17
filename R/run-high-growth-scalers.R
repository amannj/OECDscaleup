#' Run the scaler analysis (top scalers, scalers to mid-caps) from files
#'
#' New analysis, after [run_baseline()] (or [run_trade()]):
#' reads the indicators panel those write to `config$input_dir`, preferring
#' `trade_indicator_panel_<country>` (it adds exporter status as a
#' breakdown) over `indicator_panel_<country>`, `.dta` or `.csv`, runs
#' [compute_top_scalers()] twice (without and with `joint_growth`) and
#' [compute_midcap_crossings()], and writes to `config$output_dir`:
#' * `sa_top_scalers_<country>.csv` (both versions, column `joint_growth`);
#' * `sa_midcap_incidence_<country>.csv`, `sa_midcap_entry_<country>.csv`,
#'   `sa_midcap_by_year_<country>.csv`, `sa_midcap_coverage_<country>.csv`,
#'   `sa_midcap_hazard_<country>.csv`.
#'
#' The money variables of the indicators panel are in EUR thousand (the build
#' rescales them, see `monetary_unit` in [config_scaleup()]), as the mid-cap
#' thresholds need; [compute_midcap_crossings()] stops if they look like
#' euros.
#'
#' @param config A `scaleup_config` from [config_scaleup()].
#' @return Invisibly, a list of the tables written.
#' @export
run_high_growth_scalers <- function(config) {
  found <- NULL
  for (stem in paste0(c("trade_indicator_panel_", "indicator_panel_"), config$country)) {
    found <- find_input(config$input_dir, stem)
    if (!is.null(found)) break
  }
  if (is.null(found)) {
    rlang::abort(sprintf("No indicators panel in %s: run run_baseline() first.", config$input_dir),
                 class = "OECDscaleup_data_error")
  }
  ai <- from_dta_panel(read_input(found))

  top <- dplyr::bind_rows(
    compute_top_scalers(config, ai, joint_growth = FALSE),
    compute_top_scalers(config, ai, joint_growth = TRUE)
  )
  mid <- compute_midcap_crossings(config, ai)
  out <- c(list(top_scalers = top), stats::setNames(mid, paste0("midcap_", names(mid))))
  for (nm in names(out)) {
    utils::write.csv(out[[nm]], file.path(config$output_dir, sprintf("sa_%s_%s.csv", nm, config$country)),
                     row.names = FALSE, na = "")
  }
  invisible(out)
}
