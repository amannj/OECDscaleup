# output_dictionary / output_codes (data-raw/output_dictionary.R) against the tables the pipelines write.

output_run <- local({
  cache <- NULL
  function() {
    if (!is.null(cache)) return(cache)
    ex <- example_scaleup_data(n_firms = 1500)
    dir <- tempfile("outdict")
    dir.create(dir)
    haven::write_dta(ex$base_financials, file.path(dir, "base_financials_FR.dta"))
    haven::write_dta(ex$plants, file.path(dir, "plants_FR.dta"))
    haven::write_dta(ex$trade_transactions, file.path(dir, "trade_transactions_FR.dta"))
    cfg <- config_scaleup(country = "FR", input_dir = dir, output_dir = dir, nace_revision = "2",
                          dominance = TRUE, dominance_vars = c("employment", "turnover"))
    utils::capture.output(suppressMessages({
      run_baseline(cfg)
      run_high_growth_scalers(cfg)
      run_trade(cfg)
    }))
    files <- list.files(dir, "\\.csv$", full.names = TRUE)
    tables <- lapply(files, utils::read.csv, check.names = FALSE, colClasses = "character")
    names(tables) <- sub("^(n13|n16|sa)_(trade_)?(.*)_FR\\.csv$", "\\3", basename(files))
    names(tables)[names(tables) %in% c("characteristics_p1", "characteristics_p2")] <-
      paste0("trade_", names(tables)[names(tables) %in% c("characteristics_p1", "characteristics_p2")])
    cache <<- tables
    cache
  }
})

test_that("every output table and column is in output_dictionary, and nothing else", {
  skip_on_cran()
  tables <- output_run()
  expect_setequal(names(tables), unique(output_dictionary$table))
  for (tb in names(tables)) {
    got <- sub("^dom_.*$", "dom_<var>", names(tables[[tb]]))
    documented <- output_dictionary$column[output_dictionary$table == tb]
    expect_setequal(unique(got), documented)
  }
  expect_false(any(output_dictionary$definition == ""))
  # the file names in the dictionary are those written
  f <- unique(output_dictionary[c("table", "file")])
  expect_true(all(grepl("^(n13|n16|sa)_.*_<CT>\\.csv$", f$file)))
})

test_that("every code the tables use is in output_codes", {
  skip_on_cran()
  tables <- output_run()
  scaler <- "(f_)?(HGE|HGT|HGET|HGB|MHGE|MHGT|HGX|HGNX)(10|20)"
  to_regex <- function(code) {
    r <- gsub("([.()+?^$|*\\[\\]{}])", "\\\\\\1", code, perl = TRUE)
    r <- gsub("<scaler>", scaler, r, fixed = TRUE)
    r <- gsub("<index>", "(rel|abs|bs)", r, fixed = TRUE)
    r <- gsub("<cutoff>", "(top50|p[0-9]+)", r, fixed = TRUE)
    r <- gsub("<sector group>", ".+", r, fixed = TRUE)
    r <- gsub("<level>", "[0-9]+[bo]?", r, fixed = TRUE)
    r <- gsub("<term>", ".+", r, fixed = TRUE)
    r <- gsub("<control>", "(L3age_cat|L3size_cat|L3region_2d)", r, fixed = TRUE)
    paste0("^", r, "$")
  }
  documented <- function(field) {
    rx <- vapply(output_codes$code[output_codes$field %in% field], to_regex, "")
    function(x) vapply(x, function(v) any(grepl(paste(rx, collapse = "|"), v)), TRUE)
  }
  check <- list(
    sample = c("sample", "scaler definition"), category = "category", hg = "scaler definition",
    depvar = "scaler definition", scalertype = "scaler definition",
    FOLLOW = "persistence class", FOLLOW_othvar = "persistence class", LEAD = "persistence class",
    LEAD_othvar = "persistence class", indepvar = "regression term", term = "regression term",
    definition = "mid-cap definition", window = "hazard window"
  )
  for (tb in names(tables)) {
    for (col in intersect(names(check), names(tables[[tb]]))) {
      v <- unique(tables[[tb]][[col]])
      v <- v[!is.na(v) & v != ""]
      ok <- documented(check[[col]])(v)
      expect(all(ok), sprintf("%s$%s: undocumented %s", tb, col, paste(v[!ok], collapse = ", ")))
    }
  }
  # predictor types and contribution types
  types <- unique(c(tables$desc_predictors$type, tables$contribution_p1$type))
  expect_true(all(types %in% output_codes$code[output_codes$field %in% c("scaler type", "contribution type")]))
})
