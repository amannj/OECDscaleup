test_that("run_baseline reads/writes files and produces the expected CSVs", {
  input_dir <- local_test_dir()
  output_dir <- local_test_dir()

  haven::write_dta(make_base_financials(), file.path(input_dir, "baseline_financials_FRA.dta"))

  cfg <- config_scaleup(nace_revision = "2", country = "FRA", input_dir = input_dir, output_dir = output_dir)
  result <- run_baseline(cfg)

  expect_true(file.exists(file.path(input_dir, "baseline_indicator_panel_FRA.dta")))
  expect_true(file.exists(file.path(output_dir, "baseline_characteristics_FRA.csv")))
  expect_true(is.list(result))
  expect_true("characteristics" %in% names(result))

  # a re-read of the written CSV should round-trip the same row count
  written <- utils::read.csv(file.path(output_dir, "baseline_characteristics_FRA.csv"))
  expect_equal(nrow(written), nrow(result$characteristics))
})

test_that("run_baseline picks up plants, exchange_rates, and tl3_typology when present", {
  input_dir <- local_test_dir()
  output_dir <- local_test_dir()

  bf <- make_base_financials()
  bf$region_3d <- "FR101"
  haven::write_dta(bf, file.path(input_dir, "baseline_financials_FRA.dta"))
  haven::write_dta(
    data.frame(idf = c(1, 1), idp = c(1, 2), year = c(2010, 2010)),
    file.path(input_dir, "baseline_plants_FRA.dta")
  )
  typ_path <- file.path(output_dir, "my_tl3_typology.dta")
  haven::write_dta(tl3_typology, typ_path)

  cfg <- config_scaleup(nace_revision = "2", country = "FRA", input_dir = input_dir, output_dir = output_dir,
                        tl3_typology = typ_path)
  result <- run_baseline(cfg)

  ai <- haven::read_dta(file.path(input_dir, "baseline_indicator_panel_FRA.dta"))
  expect_true("multiplant" %in% names(ai))
  expect_true("typology_UR" %in% names(ai))
})

test_that("run_baseline errors clearly when baseline_financials is missing", {
  input_dir <- local_test_dir()
  output_dir <- local_test_dir()
  cfg <- config_scaleup(nace_revision = "2", country = "FRA", input_dir = input_dir, output_dir = output_dir)
  expect_error(run_baseline(cfg), class = "OECDscaleup_data_error")
})

test_that("run_baseline writes no CSV for an output that was never produced", {
  input_dir <- local_test_dir()
  output_dir <- local_test_dir()
  # a panel far too short for persistence's transitions/evolutions gates
  # (finyear < 2017), and missing the 3 financial variables
  # compute_predictors() requires. Truncate at 2014, not earlier, so firm 4
  # (the only firm with a non-missing birth_year, at its 2014 entry row)
  # survives the filter - otherwise build_indicator_panel() correctly
  # rejects the fixture for having neither age_cat nor birth_year at all.
  bf <- make_base_financials()
  bf <- bf[bf$year <= 2014, ]
  haven::write_dta(bf, file.path(input_dir, "baseline_financials_FRA.dta"))

  cfg <- config_scaleup(nace_revision = "2", country = "FRA", input_dir = input_dir, output_dir = output_dir)
  run_baseline(cfg)

  expect_false(file.exists(file.path(output_dir, "baseline_transitions_FRA.csv")))
  expect_false(file.exists(file.path(output_dir, "baseline_predictor_regressions_FRA.csv")))
})
