test_that("config_scaleup builds a valid config with sensible defaults", {
  cfg <- config_scaleup(nace_revision = "2", country = "fra", input_dir = tempdir(), output_dir = tempdir())
  expect_s3_class(cfg, "scaleup_config")
  expect_equal(cfg$country, "FRA") # uppercased
  expect_false(cfg$dominance)
  expect_equal(cfg$dominance_vars, c("employment", "turnover"))
  expect_equal(cfg$dominance_n, 2L)
})

test_that("config_scaleup accepts only ISO3 country codes", {
  expect_error(
    config_scaleup(nace_revision = "2", country = "FR", input_dir = tempdir(), output_dir = tempdir()),
    class = "OECDscaleup_config_error"
  )
  expect_error(
    config_scaleup(nace_revision = "2", country = "FRAN", input_dir = tempdir(), output_dir = tempdir()),
    class = "OECDscaleup_config_error"
  )
  expect_error(
    config_scaleup(nace_revision = "2", country = "F", input_dir = tempdir(), output_dir = tempdir()),
    class = "OECDscaleup_config_error"
  )
})

test_that("config_scaleup rejects nonexistent directories", {
  expect_error(
    config_scaleup(nace_revision = "2", country = "FRA", input_dir = "Z:/does/not/exist", output_dir = tempdir()),
    class = "OECDscaleup_config_error"
  )
  expect_error(
    config_scaleup(nace_revision = "2", country = "FRA", input_dir = tempdir(), output_dir = "Z:/does/not/exist"),
    class = "OECDscaleup_config_error"
  )
})

test_that("config_scaleup rejects a non-boolean dominance flag", {
  expect_error(
    config_scaleup(nace_revision = "2", country = "FRA", input_dir = tempdir(), output_dir = tempdir(), dominance = "yes"),
    class = "OECDscaleup_config_error"
  )
})

test_that("config_scaleup requires dominance_vars when dominance is TRUE", {
  expect_error(
    config_scaleup(nace_revision = "2", country = "FRA", input_dir = tempdir(), output_dir = tempdir(), dominance = TRUE, dominance_vars = character(0)),
    class = "OECDscaleup_config_error"
  )
})

test_that("config_scaleup rejects a non-positive dominance_n", {
  expect_error(
    config_scaleup(nace_revision = "2", country = "FRA", input_dir = tempdir(), output_dir = tempdir(), dominance_n = 0),
    class = "OECDscaleup_config_error"
  )
  expect_error(
    config_scaleup(nace_revision = "2", country = "FRA", input_dir = tempdir(), output_dir = tempdir(), dominance_n = -1),
    class = "OECDscaleup_config_error"
  )
})

test_that("the reference tables are the package's unless config_scaleup() sets others", {
  cfg <- config_scaleup(nace_revision = "2", country = "DNK", input_dir = tempdir(), output_dir = tempdir())
  expect_null(cfg$exchange_rates)
  expect_identical(rates_or_default(NULL, cfg), exchange_rates)
  mine <- data.frame(year = 2015, country = "DNK", rate = 7.5)
  cfg2 <- config_scaleup(nace_revision = "2", country = "DNK", input_dir = tempdir(), output_dir = tempdir(),
                         exchange_rates = mine)
  expect_identical(rates_or_default(NULL, cfg2), mine)
  path <- file.path(tempdir(), "my_rates.dta")
  haven::write_dta(mine, path)
  cfg3 <- config_scaleup(nace_revision = "2", country = "DNK", input_dir = tempdir(), output_dir = tempdir(),
                         exchange_rates = path)
  expect_equal(as.numeric(rates_or_default(NULL, cfg3)$rate), 7.5)
  expect_error(config_scaleup(nace_revision = "2", country = "DNK", input_dir = tempdir(), output_dir = tempdir(),
                              exchange_rates = file.path(tempdir(), "no_such_file.dta")),
               class = "OECDscaleup_config_error")
  # a file in input_dir is not picked up
  dir <- tempfile("ref"); dir.create(dir)
  haven::write_dta(mine, file.path(dir, "exchange_rates.dta"))
  cfg4 <- config_scaleup(nace_revision = "2", country = "DNK", input_dir = dir, output_dir = dir)
  expect_identical(rates_or_default(NULL, cfg4), exchange_rates)
})

test_that("print.scaleup_config runs without error and mentions the country", {
  cfg <- config_scaleup(nace_revision = "2", country = "FRA", input_dir = tempdir(), output_dir = tempdir())
  expect_output(print(cfg), "FRA")
})
