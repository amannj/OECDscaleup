# Input files in .dta or .csv (R/input-files.R).

# full precision, as a country's export should be (write.csv keeps 15 digits only)
write_csv_input <- function(d, path) vroom::vroom_write(as.data.frame(d), path, delim = ",", na = "", progress = FALSE)
cfg_files <- function(dir) config_scaleup(country = "FRA", input_dir = dir, output_dir = dir, nace_revision = "2")

test_that("the pipelines give the same tables from .dta and from .csv files", {
  skip_on_cran()
  ex <- example_scaleup_data(n_firms = 700)
  dta <- tempfile("dta"); csv <- tempfile("csv")
  dir.create(dta); dir.create(csv)
  for (nm in c("baseline_financials", "baseline_plants", "trade_transactions")) {
    stem <- sub("_raw$", "_RAW", nm)
    haven::write_dta(ex[[nm]], file.path(dta, paste0(stem, "_FRA.dta")))
    write_csv_input(ex[[nm]], file.path(csv, paste0(stem, "_FRA.csv")))
  }
  expect_length(write_input_schema(cfg_files(csv)), 3)
  run_all <- function(dir) {
    cfg <- cfg_files(dir)
    utils::capture.output(suppressMessages({
      run_baseline(cfg); run_high_growth_scalers(cfg); run_trade(cfg)
    }))
  }
  run_all(dta); run_all(csv)
  # the intermediate panels follow the format of baseline_financials
  expect_true(file.exists(file.path(dta, "baseline_indicator_panel_FRA.dta")))
  expect_true(all(file.exists(file.path(csv, c("baseline_indicator_panel_FRA.csv", "baseline_indicator_panel_FRA_schema.csv",
                                               "trade_indicator_panel_FRA.csv")))))
  expect_false(file.exists(file.path(csv, "baseline_indicator_panel_FRA.dta")))
  outs <- list.files(dta, "^(baseline|hgs|trade)_.*\\.csv$")
  expect_gt(length(outs), 10)
  for (f in outs) {
    expect_identical(readLines(file.path(csv, f)), readLines(file.path(dta, f)), label = f)
  }
})

test_that("a file in both formats, a missing schema and unknown columns stop the run", {
  dir <- tempfile("both"); dir.create(dir)
  bf <- make_base_financials()
  haven::write_dta(bf, file.path(dir, "baseline_financials_FRA.dta"))
  write_csv_input(bf, file.path(dir, "baseline_financials_FRA.csv"))
  expect_error(run_baseline(cfg_files(dir)), "Both baseline_financials_FRA.dta and baseline_financials_FRA.csv",
               class = "OECDscaleup_data_error")
  file.remove(file.path(dir, "baseline_financials_FRA.dta"))
  expect_error(run_baseline(cfg_files(dir)), "has no schema", class = "OECDscaleup_data_error")
  write_input_schema(cfg_files(dir), "baseline_financials")
  s <- utils::read.csv(file.path(dir, "baseline_financials_FRA_schema.csv"))
  utils::write.csv(s[s$variable != "turnover", ], file.path(dir, "baseline_financials_FRA_schema.csv"), row.names = FALSE)
  expect_error(read_input(file.path(dir, "baseline_financials_FRA.csv")), "not in its schema .*: turnover",
               class = "OECDscaleup_data_error")
})

test_that("a CSV keeps codes as text and reports values that do not fit, by counts", {
  dir <- tempfile("codes"); dir.create(dir)
  tr <- data.frame(idf = c(1, 1, 2), year = 2020, trade_type = 2, trade_value = c("1.5", "2,5", "3"),
                   code_destin = c("DEU", "NA", "SWE"), prod_code = c("01012100", "02013000", "8471A000"))
  path <- file.path(dir, "trade_transactions_FRA.csv")
  write_csv_input(tr, path)
  write_input_schema(cfg_files(dir), "trade_transactions")
  err <- tryCatch(read_input(path), error = function(e) conditionMessage(e))
  expect_match(err, "not numbers in numeric columns of the schema: trade_value \\(1 rows\\)")
  expect_false(grepl("2,5", err, fixed = TRUE)) # the value itself is not printed
  tr$trade_value <- c(1.5, 2.5, 3)
  write_csv_input(tr, path)
  d <- read_input(path)
  expect_identical(d$prod_code, c("01012100", "02013000", "8471A000"))
  expect_type(d$trade_value, "double")
  # "NA" is missing in a CSV input: Namibia would need the code written differently
  expect_true(is.na(d$code_destin[2]))
})

test_that("check_inputs() reads CSV inputs and reports file problems as errors", {
  dir <- tempfile("chk"); dir.create(dir)
  bf <- make_base_financials()
  write_csv_input(bf, file.path(dir, "baseline_financials_FRA.csv"))
  rep <- NULL
  utils::capture.output(rep <- check_inputs(cfg_files(dir)))
  expect_true(any(rep$result == "error" & grepl("has no schema", rep$detail)))
  write_input_schema(cfg_files(dir), "baseline_financials")
  utils::capture.output(rep <- check_inputs(cfg_files(dir)))
  expect_true(any(rep$check == "file" & rep$result == "ok" & grepl("baseline_financials_FRA.csv read \\(CSV\\)", rep$detail)))
  expect_false(any(rep$result == "error"))
})

test_that("write_input_schema() writes a template and does not overwrite", {
  dir <- tempfile("schema"); dir.create(dir)
  p <- write_input_schema(cfg_files(dir), "baseline_financials")
  s <- utils::read.csv(p)
  expect_named(s, c("variable", "type"))
  dict <- variable_dictionary[variable_dictionary$dataset == "baseline_financials", ]
  expect_equal(s$variable, dict$variable)
  expect_equal(s$type[s$variable == "region_2d"], "string")
  expect_equal(s$type[s$variable == "employment"], "numeric")
  expect_message(out <- write_input_schema(cfg_files(dir), "baseline_financials"), "not replaced")
  expect_length(out, 0)
  # an existing CSV: its columns, unknown ones as string with a message
  utils::write.csv(data.frame(idf = 1, year = 2020, my_extra = 3), file.path(dir, "baseline_plants_FRA.csv"), row.names = FALSE)
  expect_message(p2 <- write_input_schema(cfg_files(dir), "baseline_plants"), "my_extra")
  expect_equal(utils::read.csv(p2)$type, c("numeric", "numeric", "string"))
})
