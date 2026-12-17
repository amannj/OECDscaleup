# Shared look of the tables and figures in the articles (sourced by each .Rmd; not part of the
# package).
# Every table generated in an article goes through article_table(), so all tables look the same:
# column labels in words (with the column name under it where the reader needs it), numbers
# formatted by kind, code in monospace, an optional note under the table.

# Words for the columns of the output tables shown in Get started. A column without an entry
# keeps its name as the label.
COLUMN_WORDS <- c(
  idf = "Firm", year = "Year", birth_year = "Birth year", sector_1d = "NACE section",
  sector_2d = "NACE division", sector_3d = "NACE group", region_2d = "TL2 region",
  region_3d = "TL3 region",
  sample = "Sample", category = "Breakdown", group = "Group", firm_count = "Firms",
  median_L3age = "Age at t-3", median_L3employment = "Employment at t-3",
  median_L3turnover = "Turnover at t-3", median_employment = "Employment at t",
  median_employment_growth3y = "Employment growth t-3 to t", share_L3young = "Share young at t-3",
  follow = "After scaling, t to t+3", firm_count = "Scalers", employment = "Employment at t",
  F3employment = "Employment at t+3",
  firm_count = "Firms", sum_S3 = "Change t-3 to t", share_of_creation = "Share of creation (%)",
  scaler = "Scalers", type = "Type", share = "Share of classified (%)",
  model = "Model", controls = "Controls", indepvar = "Term", b = "Coefficient",
  se = "Standard error", obs = "Firms", mean_depvar = "Share of scalers",
  n_ranked = "Scalers ranked", rank_cutoff = "Last rank kept",
  share_creation_employment = "Share of job creation",
  definition = "Definition", step = "Years since t-3", at_risk = "At risk",
  cif_mid = "Crossed (cumulative)", cif_exit = "Exited first (cumulative)",
  window = "Window", odds_ratio = "Odds ratio", ame_scaler = "Marginal effect",
  pval = "p-value", firms = "Firms", events = "Crossings",
  median_exp_value = "Exports at t", share_HGX = "Share heavy exporters"
)

# A data frame as a gt table.
# * words: label each column with its words from COLUMN_WORDS and its name in code under them
#   (for output tables, where the reader needs the column name); FALSE keeps the names as given.
# * code: columns whose values are code (shown in monospace); md: columns holding markdown.
# * note: a sentence under the table; full_width: the table spans the page (long text tables).
article_table <- function(x, words = TRUE, code = character(), md = character(), note = NULL,
                          decimals = 2, full_width = FALSE) {
  x <- as.data.frame(x)
  rownames(x) <- NULL
  is_num <- vapply(x, is.numeric, logical(1))
  is_frac <- vapply(x, function(v) is.double(v) && any(v != round(v), na.rm = TRUE), logical(1))
  small <- vapply(x, function(v) is.numeric(v) && all(abs(v) < 0.1, na.rm = TRUE), logical(1))
  code_like <- grepl("year|^idf$|^model$|^step$", names(x))  # whole numbers printed as they are
  for (col in md) x[[col]] <- md_escape(x[[col]])

  tab <- gt::gt(x)
  whole <- names(x)[is_num & !is_frac & !code_like]
  if (length(whole) > 0) tab <- gt::fmt_number(tab, columns = whole, decimals = 0)
  if (any(is_frac & !small)) tab <- gt::fmt_number(tab, columns = names(x)[is_frac & !small], decimals = decimals)
  if (any(is_frac & small)) tab <- gt::fmt_number(tab, columns = names(x)[is_frac & small], n_sigfig = 3)
  if (length(md) > 0) tab <- gt::fmt_markdown(tab, columns = md)
  if (any(!is_num)) tab <- gt::cols_align(tab, "left", columns = names(x)[!is_num])
  if (length(code) > 0) {
    tab <- gt::tab_style(tab, gt::cell_text(font = gt::system_fonts("monospace-code"), size = "95%"),
                         locations = gt::cells_body(columns = code))
  }
  tab <- gt::sub_missing(tab, missing_text = "")

  if (isTRUE(words)) {
    lab <- lapply(names(x), function(col) {
      w <- COLUMN_WORDS[col]
      if (is.na(w)) gt::html(sprintf("<code>%s</code>", col))
      else gt::html(sprintf("%s<br><code style='font-weight:normal;font-size:85%%'>%s</code>",
                            gsub("t-([0-9])", "t&#8209;\\1", w), col))  # no line break in "t-3"
    })
    names(lab) <- names(x)
    tab <- gt::cols_label(tab, .list = lab)
  }
  tab <- gt::tab_style(tab, gt::cell_text(v_align = "bottom"), locations = gt::cells_column_labels())
  if (full_width) tab <- gt::tab_style(tab, gt::cell_text(v_align = "top"), locations = gt::cells_body())
  if (!is.null(note)) tab <- gt::tab_source_note(tab, note)

  gt::tab_options(
    tab,
    table.align = "left", table.width = if (full_width) gt::pct(100) else "auto", table.font.size = "90%",
    table.border.top.style = "none", table.border.bottom.style = "none",
    column_labels.font.weight = "bold",
    column_labels.border.bottom.color = "#7a7a7a", data_row.padding = gt::px(4),
    source_notes.font.size = "85%"
  )
}

# Markdown text with placeholders such as <CT> or <var> outside code spans: escape the "<" so
# that markdown does not read them as HTML tags.
md_escape <- function(x) {
  vapply(as.character(x), function(s) {
    if (is.na(s)) return("")
    parts <- strsplit(s, "`", fixed = TRUE)[[1]]
    outside <- seq_along(parts) %% 2 == 1
    parts[outside] <- gsub("<", "&lt;", parts[outside], fixed = TRUE)
    out <- paste(parts, collapse = "`")
    if (endsWith(s, "`")) out <- paste0(out, "`")
    out
  }, character(1), USE.NAMES = FALSE)
}

# Printing data frames as tables in a chunk: knitr's `render` option. A chunk option `note`
# puts a sentence under the table.
render_tables <- function(x, options, ...) {
  if (is.data.frame(x)) knitr::knit_print(article_table(x, note = options$note))
  else knitr::knit_print(x, options = options, ...)
}

# Long output folded: chunk option `fold = "summary text"` puts the output in a <details> block.
fold_output <- function() {
  default <- knitr::knit_hooks$get("output")
  knitr::knit_hooks$set(output = function(x, options) {
    out <- default(x, options)
    if (is.null(options$fold)) return(out)
    paste0("\n<details><summary>", options$fold, "</summary>\n\n", out, "\n</details>\n")
  })
}

# Figures: the colours of the diagrams (scalers green, comparison groups orange, all firms blue),
# grey axes and text, and a transparent background, so a figure reads on a light and a dark page.
FIG_COL <- c(scalers = "#2e7d46", pool = "#b7791f", all = "#2f5c9a", grey = "#7a7a7a")
fig_par <- function() {
  graphics::par(bg = NA, fg = FIG_COL[["grey"]], col.axis = FIG_COL[["grey"]], col.lab = FIG_COL[["grey"]],
                col.main = FIG_COL[["grey"]], mar = c(4, 4.5, 1, 1), las = 1, bty = "l", cex = 0.95)
}