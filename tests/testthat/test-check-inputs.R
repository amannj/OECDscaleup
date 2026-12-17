cfg_ci <- function(...) {
  config_scaleup(country = "FRA", input_dir = tempdir(), output_dir = tempdir(), nace_revision = "2", ...)
}
# 40 firms of 10-49 employees over 2 years, turnover per employee 100 (EUR thousand)
small_panel <- function() {
  d <- data.frame(idf = rep(1:40, each = 2), year = rep(2019:2020, 40), sector_1d = "C", sector_2d = 26,
                  sector_3d = 262, region_2d = "FR10", birth_year = 2005, stringsAsFactors = FALSE)
  d$employment <- 10 + d$idf
  d$turnover <- d$employment * 100
  d
}
quiet_check <- function(...) {
  out <- NULL
  utils::capture.output(out <- check_inputs(...))
  out
}
results <- function(rep, variable, check = NULL) {
  r <- rep[rep$variable == variable & (is.null(check) | rep$check %in% check), ]
  r$result
}

test_that("clean input gives no errors or warnings, and prints a summary", {
  out <- utils::capture.output(rep <- check_inputs(cfg_ci(), small_panel()))
  expect_s3_class(rep, "scaleup_input_check")
  expect_false(any(rep$result %in% c("error", "warning")))
  expect_match(out[1], "Input check for FRA: 0 error\\(s\\), 0 warning\\(s\\)")
  expect_true("ok" %in% results(rep, "turnover", "unit"))
  expect_true("ok" %in% results(rep, "sector_1d", "revision"))
  expect_equal(results(rep, "exit_close", "presence"), "note")
  expect_false(any(rep$result %in% "error"))
  # the fixture of the build tests passes too
  expect_false(any(quiet_check(cfg_ci(), make_base_financials())$result == "error"))
})

test_that("what stops the build is an error", {
  d <- small_panel(); d$region_2d <- NULL
  expect_equal(results(quiet_check(cfg_ci(), d), "region_2d", "presence"), "error")
  d <- small_panel(); d$birth_year <- NULL
  expect_equal(results(quiet_check(cfg_ci(), d), "birth_year", "presence"), "error")
  d$age_cat <- 0
  expect_equal(results(quiet_check(cfg_ci(), d), "birth_year", "presence"), "note")
  d <- small_panel(); d$employment <- as.character(d$employment)
  expect_equal(results(quiet_check(cfg_ci(), d), "employment", "type"), "error")
  d <- small_panel(); d <- rbind(d, d[1, ])
  rep <- quiet_check(cfg_ci(), d)
  expect_true("error" %in% rep$result[rep$check == "panel"])
  d <- small_panel(); d$turnover <- NA_real_
  expect_equal(results(quiet_check(cfg_ci(), d), "turnover", "values"), "error")
})

test_that("sector codes are checked against the declared revision", {
  d <- small_panel(); d$sector_1d[d$year == 2020] <- "D" # division 26 is C
  rep <- quiet_check(cfg_ci(), d)
  expect_equal(results(rep, "sector_1d", "revision"), "error")
  expect_match(rep$detail[rep$variable == "sector_1d" & rep$check == "revision"], "2020: 40")
  d <- small_panel(); d$sector_2d <- 62; d$sector_3d <- 620; d$sector_1d <- "K" # Rev. 2.1 letters
  expect_equal(results(quiet_check(cfg_ci(), d), "sector_1d", "revision"), "error")
  expect_equal(results(quiet_check(config_scaleup(country = "FRA", input_dir = tempdir(), output_dir = tempdir(),
                                                  nace_revision = "2.1"), d), "sector_1d", "revision"), "ok")
  d <- small_panel(); d$sector_3d <- 271
  expect_equal(results(quiet_check(cfg_ci(), d), "sector_3d", "codes"), "warning")
  d <- small_panel(); d$sector_2d[1:8] <- 64; d$sector_1d[1:8] <- "K"; d$sector_3d[1:8] <- 641
  rep <- quiet_check(cfg_ci(), d)
  expect_match(rep$detail[rep$check == "sectors"], "^8 of 80 \\(10.0 %\\)")
})

test_that("the money units are checked", {
  d <- small_panel(); d$turnover <- d$turnover * 1000
  expect_equal(results(quiet_check(cfg_ci(), d), "turnover", "unit"), "error")
  expect_equal(results(quiet_check(cfg_ci(monetary_unit = "EUR"), d), "turnover", "unit"), "ok")
  tr <- data.frame(idf = 1:40, year = 2020, trade_type = 2, trade_value = 500 * 1000, code_destin = "DEU",
                   prod_code = "12345678", stringsAsFactors = FALSE)
  rep <- quiet_check(cfg_ci(), small_panel(), trade_transactions = tr)
  expect_equal(results(rep, "trade_value", "unit"), "warning")
  expect_true("warning" %in% results(rep, "trade_type", "coding")) # no imports at all
  rep <- quiet_check(cfg_ci(trade_monetary_unit = "EUR"), small_panel(), trade_transactions = tr)
  expect_equal(results(rep, "trade_value", "unit"), "ok")
  # imports have no destination: code_destin is checked on the export rows only
  tr2 <- rbind(tr, transform(tr, trade_type = 1, code_destin = ""))
  rep <- quiet_check(cfg_ci(trade_monetary_unit = "EUR"), small_panel(), trade_transactions = tr2)
  expect_equal(results(rep, "code_destin", "missing"), "ok")
  tr2$code_destin[1] <- "."
  rep <- quiet_check(cfg_ci(trade_monetary_unit = "EUR"), small_panel(), trade_transactions = tr2)
  expect_match(rep$detail[rep$variable == "code_destin" & rep$check == "missing"], "1 of 40 .* export rows")
  tr$trade_type[1] <- NA
  expect_true("error" %in% results(quiet_check(cfg_ci(), small_panel(), trade_transactions = tr), "trade_type", "coding"))
})

test_that("values, codings and codes are reported as counts, never as values", {
  d <- small_panel()
  d$turnover[1:4] <- -1
  d$exit <- 0; d$exit[1] <- 2
  d$uco <- "DEU"; d$uco[1:2] <- "XYZQ"
  d$independent <- 1
  rep <- quiet_check(cfg_ci(), d)
  expect_equal(results(rep, "turnover", "negative"), "note")
  expect_match(rep$detail[rep$variable == "turnover" & rep$check == "negative"], "negative in 4 of 80")
  expect_equal(results(rep, "exit", "coding"), "warning")
  expect_equal(results(rep, "uco", "codes"), "warning")
  expect_false(any(grepl("XYZQ", rep$detail)))
  expect_equal(results(rep, "independent", "missing"), "ok")
})

test_that("reference data: the package's TL3 typology and exchange rates by default", {
  ref <- function(rep, v = "region_3d") rep[rep$variable == v & rep$check == "reference", ]
  d <- small_panel(); d$region_3d <- "FR101"
  r <- ref(quiet_check(cfg_ci(), d))
  expect_false(any(r$result %in% c("error", "warning")))
  expect_true(any(grepl("TL2024: 80 of 80 .*TL2021: 80 of 80", r$detail)))
  d$region_3d[1:2] <- "FR999"
  expect_true("warning" %in% ref(quiet_check(cfg_ci(), d))$result)
  # codes of TL2021 only: the check suggests declaring TL2021
  only21 <- setdiff(tl3_typology$region_3d[tl3_typology$classification == "TL2021"],
                    tl3_typology$region_3d[tl3_typology$classification == "TL2024"])
  d$region_3d <- only21[1]
  r <- ref(quiet_check(cfg_ci(), d))
  expect_true(any(grepl("tl_classification = \"TL2021\"", r$detail)))
  r <- ref(quiet_check(cfg_ci(tl_classification = "TL2021"), d))
  expect_false(any(r$result %in% c("error", "warning")))
  # an old-format table given instead of the package's
  old <- data.frame(region_3d = "FR101", typology_access_cities = "MR-L")
  d$region_3d <- "FR101"
  r <- ref(quiet_check(cfg_ci(), d, tl3_typology = old))
  expect_true(any(r$result == "warning" & grepl("no `classification` column", r$detail)))
  # exchange rates: the package's cover 2008-2025
  hr <- config_scaleup(country = "HRV", input_dir = tempdir(), output_dir = tempdir(), nace_revision = "2")
  rep <- quiet_check(hr, small_panel())
  expect_equal(rep$result[rep$check == "reference"], "ok")
  late <- small_panel(); late$year <- late$year + 7 # 2026-2027
  rep <- quiet_check(hr, late)
  expect_true(any(rep$result == "warning" & grepl("no exchange rate for HRV in 2026, 2027", rep$detail)))
})

test_that("plants and trade records are linked to baseline_financials", {
  pl <- data.frame(idf = c(1, 1, 99), idp = c(1, 2, 3), year = 2020)
  rep <- quiet_check(cfg_ci(), small_panel(), baseline_plants = pl)
  expect_equal(results(rep[rep$dataset == "baseline_plants", ], "idf", "link"), "note")
  expect_equal(results(rep[rep$dataset == "baseline_plants", ], "hq", "presence"), "note")
  pl$idp <- NULL
  rep <- quiet_check(cfg_ci(), small_panel(), baseline_plants = pl)
  expect_equal(results(rep[rep$dataset == "baseline_plants", ], "idp", "presence"), "error")
})

test_that("ownership over time: snapshot, break year and plausible changes", {
  # 200 firms over 2012-2021
  own <- function() {
    d <- data.frame(idf = rep(1:200, each = 10), year = rep(2012:2021, 200), sector_1d = "C", sector_2d = 26,
                    sector_3d = 262, region_2d = "FR10", birth_year = 2005, stringsAsFactors = FALSE)
    d$employment <- 20
    d$turnover <- 2000
    d$independent <- as.integer(d$idf %% 4 != 0)
    d$uco <- ifelse(d$idf %% 10 == 0, "DEU", "FRA")
    d
  }
  over_time <- function(rep, v) rep[rep$variable == v & rep$check == "over time", ]
  # a snapshot: the same value in every year of every firm
  rep <- quiet_check(cfg_ci(), own())
  expect_equal(over_time(rep, "independent")$result, "warning")
  expect_match(over_time(rep, "independent")$detail, "never changes within a firm \\(200 firms")
  expect_match(over_time(rep, "uco")$detail, "foreign_owned \\(from uco\\) never changes")
  # a break: 60 firms join a group in 2020, nothing else changes
  d <- own()
  d$independent[d$idf %in% 1:60 & d$year >= 2020] <- 0L
  d$independent[d$idf %% 4 == 0] <- 0L
  r <- over_time(quiet_check(cfg_ci(), d), "independent")
  expect_equal(r$result, "warning")
  expect_match(r$detail, "fall in 2020")
  # plausible changes: a few firms each year
  d <- own()
  for (y in 2013:2021) d$independent[d$idf == (y - 2012) * 3 & d$year >= y] <- 0L
  d$uco[d$idf %in% c(5, 15, 25) & d$year >= 2016] <- "USA"
  d$uco[d$idf %in% c(35, 45) & d$year >= 2018] <- "USA"
  rep <- quiet_check(cfg_ci(), d)
  expect_equal(over_time(rep, "independent")$result, "ok")
  expect_match(over_time(rep, "independent")$detail, "changes within")
  expect_equal(over_time(rep, "uco")$result, "ok")
  # too few firms to tell, and a missing uco is not a change
  d <- own()[own()$idf <= 10, ]
  expect_equal(over_time(quiet_check(cfg_ci(), d), "independent")$result, "note")
  d <- own(); d$uco[d$year == 2015] <- "."
  expect_equal(over_time(quiet_check(cfg_ci(), d), "uco")$result, "warning")
})

test_that("check_inputs() reads the files of input_dir", {
  dir <- local_test_dir()
  cfg <- config_scaleup(country = "FRA", input_dir = dir, output_dir = dir, nace_revision = "2")
  rep <- quiet_check(cfg)
  expect_equal(rep$result, "error")
  haven::write_dta(small_panel(), file.path(dir, "baseline_financials_FRA.dta"))
  rep <- quiet_check(cfg)
  expect_false(any(rep$result == "error"))
  expect_true(all(c("baseline_plants", "trade_transactions") %in% rep$dataset[rep$check == "file"]))
})
