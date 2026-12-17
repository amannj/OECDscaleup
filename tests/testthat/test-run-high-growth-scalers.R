# run_high_growth_scalers(): reads the indicators panel, writes the scaler-analysis tables.

test_that("run_high_growth_scalers writes every table from baseline_indicator_panel_<CTY>.dta", {
  dir <- local_test_dir()
  cfg <- config_scaleup(nace_revision = "2", country = "FRA", input_dir = dir, output_dir = dir)
  expect_error(run_high_growth_scalers(cfg), class = "OECDscaleup_data_error")

  bf <- make_base_financials_wide()
  fast <- bf$idf <= 15
  bf$employment[fast] <- round(20 * 1.3^(bf$year[fast] - 2011) * (1 + bf$idf[fast] / 100))
  bf$turnover[fast] <- bf$employment[fast] * 100
  ai <- build_indicator_panel(cfg, bf)
  haven::write_dta(to_dta_panel(ai), file.path(dir, "baseline_indicator_panel_FRA.dta"))

  out <- run_high_growth_scalers(cfg)
  files <- sprintf("hgs_%s_FRA.csv", c("top_scalers", "midcap_incidence", "midcap_entry", "midcap_by_year", "midcap_coverage", "midcap_hazard"))
  expect_true(all(file.exists(file.path(dir, files))))
  expect_setequal(unique(out$top_scalers$joint_growth), c(FALSE, TRUE))
  expect_equal(nrow(utils::read.csv(file.path(dir, "hgs_top_scalers_FRA.csv"))), nrow(out$top_scalers))
  # the tables from the stored panel carry the same group labels as those computed in memory
  mem <- dplyr::bind_rows(compute_top_scalers(cfg, ai, joint_growth = FALSE),
                          compute_top_scalers(cfg, ai, joint_growth = TRUE))
  expect_equal(out$top_scalers, mem)
  expect_false(any(grepl("^[0-9]+$", out$top_scalers$group[out$top_scalers$category == "L3typology_UR"])))
})

test_that("from_dta_panel() turns stored codes back into their labels", {
  d <- data.frame(idf = 1:3, typology_UR = c("Remote region", "Metropolitan region", NA), age_cat = c(0, 6, 11),
                  stringsAsFactors = FALSE)
  d$L3typology_UR <- d$typology_UR
  back <- from_dta_panel(to_dta_panel(d))
  expect_identical(back$typology_UR, d$typology_UR)
  expect_identical(back$L3typology_UR, d$L3typology_UR)
  expect_s3_class(back$age_cat, "haven_labelled") # numeric categories keep their codes
})
