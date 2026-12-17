# config_scaleup(analysis_years = ) and table_years().

cfg_years <- function(years = "all") {
  config_scaleup(country = "FRA", input_dir = tempdir(), output_dir = tempdir(), nace_revision = "2",
                 analysis_years = years)
}

test_that("table_years() gives every feasible year, the original years, or the years asked for", {
  all <- cfg_years()
  expect_equal(table_years(all, 2010, 2022, "transitions"), 2013:2019)
  expect_equal(table_years(all, 2010, 2022, "evolutions"), 2016:2019)
  expect_equal(table_years(all, 2010, 2022, "contribution"), 2013:2022)
  expect_equal(table_years(all, 2010, 2022, "regressions"), 2013:2022)
  expect_length(table_years(all, 2018, 2022, "transitions"), 0)
  orig <- cfg_years("fixed")
  expect_equal(table_years(orig, 2010, 2022, "transitions"), 2014:2016)
  expect_equal(table_years(orig, 2010, 2022, "evolutions"), 2017L)
  expect_equal(table_years(orig, 2010, 2022, "contribution"), c(2014L, 2017L, 2019L, 2020L, 2021L))
  expect_equal(table_years(orig, 2012, 2020, "contribution"), c(2017L, 2019L, 2020L))
  expect_length(table_years(orig, 2014, 2022, "transitions"), 0) # the original needs a panel from 2013
  some <- cfg_years(c(2015, 2021, 2015))
  expect_equal(some$analysis_years, c(2015L, 2021L))
  expect_equal(table_years(some, 2010, 2022, "transitions"), 2015L) # 2021 + 3 is not in the panel
  expect_equal(table_years(some, 2010, 2022, "contribution"), c(2015L, 2021L))
  expect_error(cfg_years("latest"), class = "OECDscaleup_config_error")
  expect_error(cfg_years(2015.5), class = "OECDscaleup_config_error")
})

test_that("with all years, the rows of the original years equal the original tables", {
  skip_on_cran()
  ex <- example_scaleup_data(n_firms = 1500) # enough firms per division and year for the quartiles
  ai <- build_indicator_panel(cfg_years(), ex$baseline_financials, baseline_plants = ex$baseline_plants)
  same_rows <- function(new, old, label) {
    expect_gt(nrow(old), 0)
    new <- as.data.frame(new); old <- as.data.frame(old)
    new <- new[names(old)]
    key <- function(d) do.call(paste, c(d, sep = "\r"))
    expect_setequal(key(new), key(old))
  }
  run <- function(years) {
    cfg <- cfg_years(years)
    c(compute_persistence(cfg, ai), compute_contribution(cfg, ai), compute_predictors(cfg, ai))
  }
  all <- run("all")
  orig <- run("fixed")
  tr <- all$transitions
  expect_setequal(unique(tr$year), 2013:2019)
  same_rows(tr[tr$year %in% 2014:2016, ], orig$transitions)
  for (p in c("evolutions", "evolutions_by_entry")) {
    expect_setequal(unique(all[[p]]$year), 2016:2019)
    same_rows(all[[p]][all[[p]]$year == 2017, ], orig[[p]])
  }
  for (p in c("contribution", "contribution_totals")) {
    same_rows(all[[p]][all[[p]]$year %in% c(2014, 2017, 2019:2021), ], orig[[p]])
  }
  rg <- all$predictor_regressions
  expect_true(all(c(2014, 2017, 2020) %in% rg$year))
  same_rows(rg[rg$year %in% c(2014, 2017, 2020), ], orig$predictor_regressions)
  # predictor_types does not depend on the analysis years
  expect_equal(all$predictor_types, orig$predictor_types)
})
