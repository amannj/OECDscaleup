# Storage and arithmetic helpers: float storage, missing values for
# out-of-range results, power, string codes and the robust regression.

test_that("as_float32() stores single precision and turns non-finite results into missing", {
  # 8/10 is exactly 0.8 in double but 0.800000011920929 as a float
  expect_false(8 / 10 > 0.8)
  expect_true(as_float32(8 / 10) > 0.8)
  expect_equal(as_float32(c(1, Inf, -Inf, NaN, NA)), c(1, NA, NA, NA, NA))
  expect_equal(as_float32(1 / 3), 0.3333333432674408, tolerance = 0)
})

test_that("finite_or_na() only maps x/0, ln(0) and 0/0 to missing", {
  expect_equal(finite_or_na(c(1 / 0, log(0), 0 / 0, 2.5)), c(NA, NA, NA, 2.5))
})

test_that("pow_exp_log() evaluates x^y as exp(y * ln(x))", {
  expect_identical(pow_exp_log(8, 1 / 3), 1.9999999999999998)
  # exactly 10% / 20% a year over three years is *not* above the threshold
  expect_false(pow_exp_log(1.331, 1 / 3) - 1 > 0.1)
  expect_false(pow_exp_log(1.728, 1 / 3) - 1 > 0.2)
  expect_true(1.331^(1 / 3) - 1 > 0.1) # ... while R's pow() says it is
  expect_equal(pow_exp_log(0, 1 / 3), 0)
  expect_true(is.na(pow_exp_log(-1, 1 / 3)))
})

test_that("code_table() uses byte order and extends an existing label", {
  codes <- code_table(c("FRB0", "FR10", "FRa1", NA, "", "FR10"))
  expect_equal(names(codes), c("FR10", "FRB0", "FRa1")) # digits < upper case < lower case
  expect_equal(unname(codes), c(1, 2, 3))
  # typology_UR: the typology file's own label (".." = 1, ...) is extended, not replaced
  ext <- code_table(c("Remote region", "..", "Metropolitan region"), existing = c(.. = 1, Intermediate = 2))
  expect_equal(ext[[".."]], 1)
  expect_equal(ext[["Metropolitan region"]], 3)
  expect_equal(ext[["Remote region"]], 4)
})

test_that("ols_robust() gives OLS with HC1 robust standard errors and the term names", {
  set.seed(3)
  n <- 120
  d <- data.frame(y = rbinom(n, 1, .3), x = rbinom(n, 1, .25), g = sample(c(0, 6, 11), n, TRUE))
  fit <- ols_robust(d$y, d["x"], list(L3age_cat = d$g))
  expect_equal(fit$table$indepvar, c("x", "L3age_cat_0", "L3age_cat_6", "L3age_cat_11", "intercept"))
  expect_equal(fit$table$base, c(FALSE, TRUE, FALSE, FALSE, FALSE))
  X <- model.matrix(~ x + factor(g), d)
  e <- resid(lm(y ~ x + factor(g), d))
  V <- solve(crossprod(X)) %*% crossprod(X * e) %*% solve(crossprod(X)) * n / (n - ncol(X))
  est <- fit$table[!fit$table$base, ]
  expect_equal(est$b, unname(coef(lm(y ~ x + factor(g), d)))[c(2, 3, 4, 1)], tolerance = 1e-10)
  expect_equal(est$se, unname(sqrt(diag(V)))[c(2, 3, 4, 1)], tolerance = 1e-10)
  expect_equal(fit$df_r, n - 4)
  base <- fit$table[fit$table$base, ]
  expect_equal(base$b, 0)
  expect_true(is.na(base$se))
})

test_that("ols_robust() drops collinear terms left to right (omitted) and rejects N < 2", {
  d <- data.frame(y = c(0, 1, 0, 1, 1, 0), x = c(1, 1, 0, 0, 1, 0))
  fit <- ols_robust(d$y, data.frame(x = d$x, x2 = 2 * d$x), list())
  expect_equal(fit$table$indepvar, c("x", "x2", "intercept"))
  expect_equal(fit$table$omitted, c(FALSE, TRUE, FALSE))
  expect_equal(fit$table$b[2], 0)
  expect_true(is.na(fit$table$se[2]))
  expect_null(ols_robust(1, data.frame(x = 1), list()))
  expect_null(ols_robust(numeric(0), data.frame(x = numeric(0)), list()))
})
