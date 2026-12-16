# Storage and arithmetic conventions of the indicator definitions: derived
# variables stored in single precision (the .dta `float` type), out-of-range
# results as missing values, and the power, rounding and coding rules below.

#' Value of a derived variable stored as `float`
#'
#' Every out-of-range arithmetic result is a missing value: `x/0`, `0/0`,
#' `ln(0)`, `ln(-1)` and overflow. R instead yields `Inf`, `-Inf` or `NaN`.
#' Derived variables are stored as 4-byte `float` unless stated otherwise,
#' which matters wherever the stored value is later compared with a threshold:
#' with integer employment, `8/10 > 0.8` is `FALSE` in double precision, but
#' `TRUE` once `0.8` is stored as the float `0.800000011920929`.
#'
#' @param x A numeric vector (the expression, evaluated in double precision).
#' @return `x` rounded to single precision, with non-finite values set to `NA`.
#' @noRd
stata_float <- function(x) {
  x <- as.double(x)
  ok <- is.finite(x)
  out <- rep(NA_real_, length(x))
  if (any(ok)) {
    out[ok] <- readBin(writeBin(x[ok], raw(), size = 4), "double", size = 4, n = sum(ok))
  }
  out[!is.finite(out)] <- NA_real_ # float overflow is missing too
  out
}

#' Value of an expression kept in double precision
#'
#' As `stata_float()` but without the float rounding: for a variable that is
#' already `double`, or for intermediate values that are never stored
#' (percentiles, group statistics).
#'
#' @param x A numeric vector.
#' @return `x` with non-finite values set to `NA`.
#' @noRd
stata_double <- function(x) {
  x <- as.double(x)
  x[!is.finite(x)] <- NA_real_
  x
}

#' Power `x^y` evaluated as `exp(y * ln(x))`
#'
#' The growth rates are computed as `exp(y * ln(x))`, not with a correctly
#' rounded `pow()`: `8^(1/3)` is `1.9999999999999998` this way but `2` with
#' R's `^`, and `1.331^(1/3) - 1` is `0.09999999999999987` but
#' `0.10000000000000009` with `^`. That decides the 10% / 20% high-growth
#' flags of firms growing at exactly 10% / 20% a year.
#'
#' @param x,y Numeric vectors.
#' @return `exp(log(x) * y)`, with non-finite results set to `NA`.
#' @noRd
stata_pow <- function(x, y) {
  stata_double(suppressWarnings(exp(log(x) * y)))
}

#' `x` rounded in units of `y`
#'
#' Evaluated as `floor(x / y + 0.5) * y`. Multiplying by `1 / y` instead (as
#' [round_half_up()] does) differs in the last bit and so at exact halves:
#' `round(0.04375, 0.0001)` is `0.0437` here.
#'
#' @param x Numeric vector.
#' @param y Rounding unit.
#' @return Numeric vector.
#' @noRd
stata_round <- function(x, y) {
  floor(x / y + 0.5) * y
}

#' Codes of a string category in the stored panel
#'
#' The distinct non-missing strings are numbered `1, 2, ...` in byte
#' (C-locale) sort order, which is not R's default locale-aware `sort()`.
#' Empty strings are missing and get no code. If a code table already exists
#' (`existing`), it is extended: strings it already covers keep their code,
#' new ones are appended after its largest code (this happens to
#' `typology_UR` when the typology file carries its own value label).
#'
#' @param x A character vector.
#' @param existing Optional named numeric vector (label -> code) already defined.
#' @return A named numeric vector: names are the strings, values their codes.
#' @noRd
stata_encode_levels <- function(x, existing = NULL) {
  x <- sort(unique(x[!is.na(x) & x != ""]), method = "radix")
  if (is.null(existing) || !length(existing)) return(stats::setNames(as.double(seq_along(x)), x))
  new <- setdiff(x, names(existing))
  c(existing, stats::setNames(max(existing) + as.double(seq_along(new)), new))
}

#' A string category as a labelled numeric vector
#'
#' @param x A character vector.
#' @param codes The code table, from `stata_encode_levels()`; defaults to `x`'s own.
#' @return A `haven_labelled` double vector.
#' @noRd
stata_encode <- function(x, codes = stata_encode_levels(x)) {
  haven::labelled(unname(codes[x]), labels = codes)
}
