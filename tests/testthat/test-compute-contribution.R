test_that("compute_contribution runs end-to-end with the expected shape", {
  cfg <- config_scaleup(nace_revision = "2", country = "FRA", input_dir = tempdir(), output_dir = tempdir())
  ai <- build_indicator_panel(cfg, make_base_financials())
  out <- compute_contribution(cfg, ai)

  expect_false(is.null(out$contribution))
  expect_false(is.null(out$contribution_totals))
  expect_true(all(c("year", "category", "group", "sample", "direction", "variable", "firm_count", "sum_S3", "sum_L3") %in% names(out$contribution)))
  expect_true(all(c("year", "category", "group", "sample", "variable", "firm_count", "sum_L3") %in% names(out$contribution_totals)))
  expect_true(all(out$contribution$year %in% table_years(cfg, 2010, 2018, "contribution"))) # 2013-2018
})

test_that("an entrant's full current value is attributed as job creation", {
  cfg <- config_scaleup(nace_revision = "2", country = "FRA", input_dir = tempdir(), output_dir = tempdir())
  ai <- build_indicator_panel(cfg, make_base_financials())
  p1 <- compute_contribution(cfg, ai)$contribution

  # firm 4 enters in 2014 with employment=15 and no prior record -> S3employment
  # = employment = 15 for that firm; it should appear as a creation row in the
  # ALL/employment cell for year 2014.
  cell <- p1[p1$year == 2014 & p1$category == "ALL" & p1$sample == "entrants" &
    p1$direction == "creation" & p1$variable == "employment", ]
  expect_equal(nrow(cell), 1)
  expect_true(cell$sum_S3 >= 15)
})

test_that("an exiting firm's full prior value is attributed as job destruction", {
  cfg <- config_scaleup(nace_revision = "2", country = "FRA", input_dir = tempdir(), output_dir = tempdir())
  ai <- build_indicator_panel(cfg, make_base_financials())
  p1 <- compute_contribution(cfg, ai)$contribution

  # firm 5's last real year is 2015 (employment=30); 3 years later (2017) it
  # has no employment record, so S3employment = -L3employment = -30, a
  # destruction row in the ALL/employment cell for year 2017.
  cell <- p1[p1$year == 2017 & p1$category == "ALL" & p1$sample == "exiting" &
    p1$direction == "destruction" & p1$variable == "employment", ]
  expect_equal(nrow(cell), 1)
  expect_true(cell$sum_S3 <= -30)
})

test_that("entrants never have a destruction row, and exiting firms never have a creation row", {
  cfg <- config_scaleup(nace_revision = "2", country = "FRA", input_dir = tempdir(), output_dir = tempdir())
  ai <- build_indicator_panel(cfg, make_base_financials())
  p1 <- compute_contribution(cfg, ai)$contribution

  expect_equal(nrow(p1[p1$sample == "entrants" & p1$direction == "destruction", ]), 0)
  expect_equal(nrow(p1[p1$sample == "exiting" & p1$direction == "creation", ]), 0)
})

test_that("entrants are excluded from the L3age_cat category (explicit source exclusion)", {
  cfg <- config_scaleup(nace_revision = "2", country = "FRA", input_dir = tempdir(), output_dir = tempdir())
  ai <- build_indicator_panel(cfg, make_base_financials())
  p1 <- compute_contribution(cfg, ai)$contribution

  expect_equal(nrow(p1[p1$sample == "entrants" & p1$category == "L3age_cat", ]), 0)
})

test_that("the SMEs sample is relabelled non_micro_sme in the output", {
  cfg <- config_scaleup(nace_revision = "2", country = "FRA", input_dir = tempdir(), output_dir = tempdir())
  ai <- build_indicator_panel(cfg, make_base_financials())
  out <- compute_contribution(cfg, ai)

  expect_false("SMEs" %in% out$contribution$sample)
  expect_true("non_micro_sme" %in% out$contribution$sample || nrow(out$contribution) == 0)
})

test_that("dominance columns are consolidated from the exiting sample's L3 variant", {
  ai_cfg <- config_scaleup(nace_revision = "2", country = "FRA", input_dir = tempdir(), output_dir = tempdir())
  ai <- build_indicator_panel(ai_cfg, make_base_financials())

  cfg_on <- config_scaleup(nace_revision = "2",
    country = "FRA", input_dir = tempdir(), output_dir = tempdir(),
    dominance = TRUE, dominance_vars = "employment", dominance_n = 1
  )
  out <- compute_contribution(cfg_on, ai)
  expect_true("dom_employment" %in% names(out$contribution))
  expect_false(any(grepl("^dom_L3", names(out$contribution))))
  # the exiting/destruction rows must have a non-missing dom_employment,
  # sourced from dom_L3employment internally and consolidated into dom_employment
  exiting_rows <- out$contribution[out$contribution$sample == "exiting" & out$contribution$variable == "employment", ]
  expect_true(nrow(exiting_rows) > 0)
  expect_true(all(!is.na(exiting_rows$dom_employment)))
})
