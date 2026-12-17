test_that("a panel too short for either gate produces neither transitions nor evolutions", {
  cfg <- config_scaleup(nace_revision = "2", country = "FRA", input_dir = tempdir(), output_dir = tempdir(),
                        analysis_years = "fixed") # the gates of the original years
  # make_base_financials() spans 2010-2018 (9 years): long enough for the
  # transitions gate but not the evolutions gate (needs finyear >= 2020) --
  # and neither of its firms scales within the 2014-2016 transitions window.
  ai <- build_indicator_panel(cfg, make_base_financials())
  out <- compute_persistence(cfg, ai)

  expect_null(out$transitions) # no firm scales specifically in 2014-2016
  expect_null(out$evolutions)
  expect_null(out$evolutions_by_entry)
})

test_that("compute_persistence produces transitions and evolutions on a long-enough panel", {
  cfg <- config_scaleup(nace_revision = "2", country = "FRA", input_dir = tempdir(), output_dir = tempdir())
  ai <- build_indicator_panel(cfg, make_base_financials_long())
  out <- compute_persistence(cfg, ai)

  expect_false(is.null(out$transitions)) # firm 12 scales in 2015
  expect_false(is.null(out$evolutions)) # firm 10 scales in 2017
  expect_false(is.null(out$evolutions_by_entry))
})

test_that("transitions output has the expected columns and only covers the 2014-2016 cohort", {
  cfg <- config_scaleup(nace_revision = "2", country = "FRA", input_dir = tempdir(), output_dir = tempdir(),
                        analysis_years = "fixed")
  ai <- build_indicator_panel(cfg, make_base_financials_long())
  tr <- compute_persistence(cfg, ai)$transitions

  expect_true(all(c("year", "follow", "follow_other", "category", "group", "scaler", "variable", "firm_count") %in% names(tr)))
  expect_true(all(tr$year %in% 2014:2016))
  # every row has exactly one of follow / follow_other populated (see collapse_by_group_year)
  expect_true(all(xor(!is.na(tr$follow), !is.na(tr$follow_other))))
})

test_that("evolutions small-cell-suppresses a lone scaler to 'Aggregated' (9)", {
  cfg <- config_scaleup(nace_revision = "2", country = "FRA", input_dir = tempdir(), output_dir = tempdir())
  ai <- build_indicator_panel(cfg, make_base_financials_long())
  p1 <- compute_persistence(cfg, ai)$evolutions

  expect_true(all(c("lead", "lead_other", "follow", "follow_other", "category", "group", "firm_count", "mean_years_growing") %in% names(p1)))
  # this fixture has exactly 1 scaling firm per hg-definition (firm_count <= 5),
  # so every cell must be suppressed to the "Aggregated" tier (9) on all four
  # classification dimensions -- see collapse_evolution_cell()'s suppress step.
  expect_true(all(p1$firm_count <= 5))
  # written as the value label, not the code
  expect_true(all(p1$lead == "Aggregated" & p1$lead_other == "Aggregated" &
    p1$follow == "Aggregated" & p1$follow_other == "Aggregated"))
})

test_that("evolutions_by_entry classifies the scaling firm as an incumbent (continuous panel presence)", {
  cfg <- config_scaleup(nace_revision = "2", country = "FRA", input_dir = tempdir(), output_dir = tempdir())
  ai <- build_indicator_panel(cfg, make_base_financials_long())
  p2 <- compute_persistence(cfg, ai)$evolutions_by_entry

  expect_true(all(c("entrant", "incumbent", "exiting", "category", "group", "firm_count") %in% names(p2)))
  all_cell <- p2[p2$category == "ALL", ]
  expect_true(any(all_cell$incumbent == 1 & all_cell$firm_count > 0))
})

test_that("dominance columns appear in persistence outputs only when dominance = TRUE", {
  ai_cfg <- config_scaleup(nace_revision = "2", country = "FRA", input_dir = tempdir(), output_dir = tempdir())
  ai <- build_indicator_panel(ai_cfg, make_base_financials_long())

  cfg_on <- config_scaleup(nace_revision = "2",
    country = "FRA", input_dir = tempdir(), output_dir = tempdir(),
    dominance = TRUE, dominance_vars = "employment", dominance_n = 1
  )
  out_on <- compute_persistence(cfg_on, ai)
  expect_true("dom_employment" %in% names(out_on$transitions))
  expect_true("dom_employment" %in% names(out_on$evolutions))
})
