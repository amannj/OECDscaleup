#' @keywords internal
persistence_hg_combinations <- function() {
  list(
    list(hgstub = "HGE", def = "10"), list(hgstub = "HGE", def = "20"),
    list(hgstub = "HGT", def = "10"), list(hgstub = "HGT", def = "20"),
    list(hgstub = "HGET", def = "10"), list(hgstub = "HGET", def = "20"),
    list(hgstub = "MHGE", def = "20"),
    list(hgstub = "MHGT", def = "20")
  )
}

#' @keywords internal
persistence_hg_spec <- function(hgstub, def) {
  hg <- paste0(hgstub, def)
  if (hgstub %in% c("HGE", "HGET", "MHGE")) {
    lab <- "employment"
    othlab <- "turnover"
  } else {
    lab <- "turnover"
    othlab <- "employment"
  }
  othhg <- switch(hgstub,
    HGE = paste0("HGT", def), HGET = paste0("HGT", def), MHGE = paste0("MHGT", def),
    HGT = paste0("HGE", def), MHGT = paste0("MHGE", def)
  )
  list(
    hg = hg, lab = lab, othlab = othlab, othhg = othhg,
    grvar3y = paste0(lab, "_growth3y"), othgrvar3y = paste0(othlab, "_growth3y"),
    grvar1y = paste0(lab, "_growth1y"), othgrvar1y = paste0(othlab, "_growth1y")
  )
}

#' @keywords internal
persistence_category_groups <- function() {
  c(
    "ALL", "L3size_cat", "L3age_cat", "L3tech_grad", "L3region_2d", "L3typology_UR",
    "L3independent", "L3foreign_owned", "L3multiplant"
  )
}

#' 6-tier follow/lead classification (sequential-overwrite rules: a later rule wins)
#' @keywords internal
classify_scaling_var <- function(f_hg, f_grvar3y, f_rev) {
  x <- rep(NA_real_, length(f_hg))
  x <- replace_where(x, na_as_largest(f_hg) == 1, 6)
  x <- replace_where(x, !is.na(f_grvar3y) & f_grvar3y > 0.10 & na_as_largest(f_hg) == 0, 5)
  x <- replace_where(x, na_as_largest(f_grvar3y) >= -0.10 & na_as_largest(f_grvar3y) <= 0.10, 4)
  x <- replace_where(x, na_as_largest(f_grvar3y) < -0.10 & na_as_largest(f_rev) == 0, 3)
  x <- replace_where(x, na_as_largest(f_rev) == 1, 2)
  x <- replace_where(x, is.na(f_grvar3y), 1)
  x
}

#' 5-tier follow_other/lead_other-without-birth_year classification (no "reversal" tier)
#' @keywords internal
classify_other_var <- function(f_othhg, f_othgrvar3y) {
  x <- rep(NA_real_, length(f_othhg))
  x <- replace_where(x, na_as_largest(f_othhg) == 1, 6)
  x <- replace_where(x, !is.na(f_othgrvar3y) & f_othgrvar3y > 0.10 & na_as_largest(f_othhg) == 0, 5)
  x <- replace_where(x, na_as_largest(f_othgrvar3y) >= -0.10 & na_as_largest(f_othgrvar3y) <= 0.10, 4)
  x <- replace_where(x, na_as_largest(f_othgrvar3y) < -0.10, 3)
  x <- replace_where(x, is.na(f_othgrvar3y), 1)
  x
}

#' 6-tier lead/lead_other classification (birth_year-based "Entry" tier, used pre-scaling only):
#' "Entry" for firms born after `born_after` = t-6, the start of the lead window
#' @keywords internal
classify_pre_scaling_var <- function(l_hg, l_grvar3y, birth_year, born_after = 2011) {
  x <- rep(NA_real_, length(l_hg))
  x <- replace_where(x, na_as_largest(l_hg) == 1, 6)
  x <- replace_where(x, !is.na(l_grvar3y) & l_grvar3y > 0.10 & na_as_largest(l_hg) == 0, 5)
  x <- replace_where(x, na_as_largest(l_grvar3y) >= -0.10 & na_as_largest(l_grvar3y) <= 0.10, 4)
  x <- replace_where(x, na_as_largest(l_grvar3y) < -0.10, 3)
  x <- replace_where(x, !is.na(birth_year) & birth_year > born_after, 2)
  x <- replace_where(x, is.na(l_grvar3y) & na_as_largest(birth_year) <= born_after, 1)
  x
}

#' The columns of indicator_panel one (hgstub, def) pass uses
#' @keywords internal
persistence_columns <- function(data, spec, config) {
  used <- c(
    "idf", "year", "employment", "turnover", "L3employment", "L3turnover", "entry", "exit",
    "birth_year", "exit_acq", spec$hg, spec$othhg, spec$grvar3y, spec$othgrvar3y,
    spec$grvar1y, spec$othgrvar1y, persistence_category_groups(),
    if (isTRUE(config$dominance)) config$dominance_vars
  )
  data[intersect(names(data), used)]
}

#' @keywords internal
persistence_exit_acq_f3 <- function(data) {
  if (!has_column(data, "exit_acq")) {
    return(NULL)
  }
  f1 <- panel_lead(data$exit_acq, 1, data$idf, data$year)
  f2 <- panel_lead(data$exit_acq, 2, data$idf, data$year)
  as.integer(na_as_largest(data$exit_acq) == 1 | na_as_largest(f1) == 1 | na_as_largest(f2) == 1)
}

#' @keywords internal
collapse_by_group_year <- function(data, follow_col, group, hg, config) {
  vars <- intersect(
    c(hg, "L3employment", "employment", "F3employment", "L3turnover", "turnover", "F3turnover"),
    names(data)
  )
  grp <- data %>% dplyr::group_by(dplyr::across(dplyr::all_of(c(follow_col, group, "year"))))
  cell <- grp %>%
    dplyr::summarise(dplyr::across(dplyr::all_of(vars), ~ sum(.x, na.rm = TRUE)), .groups = "drop")
  if (isTRUE(config$dominance)) {
    dom <- grp %>%
      dplyr::summarise(
        dplyr::across(dplyr::all_of(config$dominance_vars), ~ dominance_share(.x, config$dominance_n), .names = "dom_{.col}"),
        .groups = "drop"
      )
    cell <- dplyr::left_join(cell, dom, by = c(follow_col, group, "year"))
  }
  cell <- cell[!is.na(cell[[group]]), ]
  if (nrow(cell) == 0) {
    return(NULL)
  }
  cell$category <- group
  cell$group_label <- decode_category(cell[[group]], group)
  cell[[group]] <- NULL
  names(cell)[names(cell) == hg] <- "firm_count"
  cell
}

#' Growth trajectories before/after a scaling event ("transitions" and "evolutions")
#'
#' Computes
#' two related classification schemes: **transitions** (scaler cohorts
#' followed for three years) and **evolutions** (scaler cohorts followed from
#' six years before to three years after, further split by
#' entrant/incumbent/exiting status). The cohorts are set by
#' `config_scaleup(analysis_years = )`, see [table_years()]. Iterates
#' over 8 `(hgstub, def)` HGF-definition combinations, each starting fresh
#' from `indicator_panel` — nothing computed for one combination carries
#' into the next.
#'
#' @param config A `scaleup_config` from [config_scaleup()].
#' @param indicator_panel The output of [build_indicator_panel()].
#' @return A named list with up to 3 elements — `transitions`,
#'   `evolutions`, `evolutions_by_entry` — each a data frame (see
#'   `vignette("output-tables")`), or absent from the list if this country's
#'   panel was too short to satisfy any `(hgstub, def)` combination's length
#'   requirement for that output (a short panel may produce none of the 3
#'   CSVs).
#' @export
compute_persistence <- function(config, indicator_panel) {
  list(
    transitions = compute_transitions(config, indicator_panel),
    evolutions = compute_evolutions(config, indicator_panel)
  ) -> parts

  out <- list()
  if (!is.null(parts$transitions)) out$transitions <- parts$transitions
  if (!is.null(parts$evolutions$evolutions)) out$evolutions <- parts$evolutions$evolutions
  if (!is.null(parts$evolutions$evolutions_by_entry)) out$evolutions_by_entry <- parts$evolutions$evolutions_by_entry
  out
}

#' @keywords internal
compute_transitions <- function(config, indicator_panel) {
  groups <- persistence_category_groups()
  accumulator <- list()

  for (combo in persistence_hg_combinations()) {
    spec <- persistence_hg_spec(combo$hgstub, combo$def)
    data <- persistence_columns(indicator_panel, spec, config) # fresh, unmodified copy every iteration

    cohorts <- table_years(config, min(data$year), max(data$year), "transitions")
    if (!length(cohorts)) next

    for (v in c("employment", "turnover", "idf", spec$hg, spec$othhg)) {
      data[[paste0("F3", v)]] <- as_float32(panel_lead(data[[v]], 3, data$idf, data$year)) # stored as float
    }
    f3grvar3y <- panel_lead(data[[spec$grvar3y]], 3, data$idf, data$year)
    f3othgrvar3y <- panel_lead(data[[spec$othgrvar3y]], 3, data$idf, data$year)

    f3_exit_acq <- persistence_exit_acq_f3(data)

    l6lab <- panel_lag(data[[spec$lab]], 6, data$idf, data$year)
    rev <- as.integer(data[[spec$lab]] <= l6lab)
    rev[is.na(data[[spec$lab]]) | is.na(l6lab)] <- NA
    f3rev <- panel_lead(rev, 3, data$idf, data$year)

    data$ALL <- 1L
    keep <- first_occurrence_flag(data$idf, data$year, data[[spec$hg]]) == 1 &
      data$year %in% cohorts &
      !is.na(data$L3employment) & data$L3employment > 0 & data$L3employment < 250 # employers below 250 at t-3
    data <- data[keep, ]
    if (nrow(data) == 0) next
    f3grvar3y <- f3grvar3y[keep]
    f3othgrvar3y <- f3othgrvar3y[keep]
    f3rev <- f3rev[keep]
    if (!is.null(f3_exit_acq)) f3_exit_acq <- f3_exit_acq[keep]

    data$follow <- classify_scaling_var(data[[paste0("F3", spec$hg)]], f3grvar3y, f3rev)
    data$follow_other <- classify_other_var(data[[paste0("F3", spec$othhg)]], f3othgrvar3y)
    if (!is.null(f3_exit_acq)) {
      data$follow <- ifelse(na_as_largest(f3_exit_acq) == 1, 0, data$follow)
      data$follow_other <- ifelse(na_as_largest(f3_exit_acq) == 1, 0, data$follow_other)
    }

    for (group in intersect(groups, names(data))) {
      own <- collapse_by_group_year(data, "follow", group, spec$hg, config)
      if (!is.null(own)) {
        own$scaler <- spec$hg
        own$variable <- spec$lab
        accumulator[[length(accumulator) + 1]] <- own
      }
      oth <- collapse_by_group_year(data, "follow_other", group, spec$hg, config)
      if (!is.null(oth)) {
        oth$scaler <- spec$hg
        oth$variable <- spec$othlab
        accumulator[[length(accumulator) + 1]] <- oth
      }
    }
  }

  if (length(accumulator) == 0) {
    return(NULL)
  }
  out <- dplyr::bind_rows(accumulator)
  names(out)[names(out) == "group_label"] <- "group"
  out$follow <- export_label(out$follow, output_labels$follow_transitions)
  out$follow_other <- export_label(out$follow_other, output_labels$follow_oth_transitions)
  front <- c("category", "group", "scaler", "variable")
  follow_cols <- intersect(c("follow", "follow_other"), names(out))
  rest <- setdiff(names(out), c(front, follow_cols, "year"))
  out[c("year", follow_cols, front, rest)]
}

#' @keywords internal
collapse_evolution_cell <- function(data, by_cols, hg, config, suppress = FALSE) {
  if (suppress) {
    n_hg <- data %>%
      dplyr::group_by(dplyr::across(dplyr::all_of(by_cols))) %>%
      dplyr::transmute(.n_hg = sum(.data[[hg]], na.rm = TRUE)) %>%
      dplyr::pull(".n_hg")
    for (col in c("lead", "lead_other", "follow", "follow_other")) {
      data[[col]] <- ifelse(n_hg <= 5, 9, data[[col]])
    }
  }

  vars <- intersect(
    c(
      "L6employment", "L3employment", "employment", "F3employment",
      "L6turnover", "L3turnover", "turnover", "F3turnover", hg
    ),
    names(data)
  )
  grp <- data %>% dplyr::group_by(dplyr::across(dplyr::all_of(by_cols)))
  cell <- grp %>%
    dplyr::summarise(
      dplyr::across(dplyr::all_of(vars), ~ sum(.x, na.rm = TRUE)),
      nb_years_grow = mean(.data$nb_years_grow, na.rm = TRUE),
      .groups = "drop"
    )
  if (isTRUE(config$dominance)) {
    dom <- grp %>%
      dplyr::summarise(
        dplyr::across(dplyr::all_of(config$dominance_vars), ~ dominance_share(.x, config$dominance_n), .names = "dom_{.col}"),
        .groups = "drop"
      )
    cell <- dplyr::left_join(cell, dom, by = by_cols)
  }
  group_col <- setdiff(by_cols, c("lead", "lead_other", "follow", "follow_other", "entrant", "incumbent", "exiting"))
  cell <- cell[!is.na(cell[[group_col]]), ]
  if (nrow(cell) == 0) {
    return(NULL)
  }
  cell$category <- group_col
  cell$group_label <- decode_category(cell[[group_col]], group_col)
  cell[[group_col]] <- NULL
  names(cell)[names(cell) == hg] <- "firm_count"
  cell
}

#' @keywords internal
compute_evolutions <- function(config, indicator_panel) {
  groups <- persistence_category_groups()
  acc_p1 <- list()
  acc_p2 <- list()

  for (combo in persistence_hg_combinations()) {
    spec <- persistence_hg_spec(combo$hgstub, combo$def)
    panel <- persistence_columns(indicator_panel, spec, config) # fresh, unmodified copy every iteration
    for (t in table_years(config, min(panel$year), max(panel$year), "evolutions")) {
      cells <- evolution_cohort(panel, spec, t, groups, config)
      acc_p1 <- c(acc_p1, cells$p1)
      acc_p2 <- c(acc_p2, cells$p2)
    }
  }

  finalize <- function(accumulator, id_cols) {
    if (length(accumulator) == 0) {
      return(NULL)
    }
    out <- dplyr::bind_rows(accumulator)
    names(out)[names(out) == "group_label"] <- "group"
    names(out)[names(out) == "nb_years_grow"] <- "mean_years_growing"
    if ("lead" %in% names(out)) {
      out$lead <- export_label(out$lead, output_labels$lead_evolutions)
      out$lead_other <- export_label(out$lead_other, output_labels$lead_evolutions)
      out$follow <- export_label(out$follow, output_labels$follow_evolutions)
      out$follow_other <- export_label(out$follow_other, output_labels$follow_oth_evolutions)
    }
    front <- c("category", "group", "scaler", "firm_count", "mean_years_growing")
    rest <- setdiff(names(out), c(front, id_cols, "year"))
    out[c("year", id_cols, front, rest)]
  }

  list(
    evolutions = finalize(acc_p1, c("lead", "lead_other", "follow", "follow_other")),
    evolutions_by_entry = finalize(acc_p2, c("entrant", "incumbent", "exiting"))
  )
}

#' The evolution cells of one cohort: the scalers of year t, followed from t-6 to t+3
#'
#' With `analysis_years = "original"` there is one cohort, t = 2017 (so t-6 =
#' 2011, t+3 = 2020).
#' @keywords internal
evolution_cohort <- function(data, spec, t, groups, config) {
  acc_p1 <- list()
  acc_p2 <- list()
  {
    keep_tmp <- as.integer(na_as_largest(data[[spec$hg]]) == 1 & data$year == t)
    keep <- group_fill(keep_tmp, data$idf, "max")
    data <- data[keep == 1, ]
    if (nrow(data) == 0) return(list())

    # every copy is stored as float
    for (v in c("employment", "turnover", "idf", spec$hg, spec$othhg, spec$grvar3y, spec$othgrvar3y)) {
      data[[paste0("F3", v)]] <- as_float32(panel_lead(data[[v]], 3, data$idf, data$year))
    }
    for (v in c(spec$grvar3y, spec$othgrvar3y, spec$hg, spec$othhg)) {
      data[[paste0("L3", v)]] <- as_float32(panel_lag(data[[v]], 3, data$idf, data$year))
    }
    data[[paste0("L6", spec$lab)]] <- as_float32(panel_lag(data[[spec$lab]], 6, data$idf, data$year))
    data[[paste0("L6", spec$othlab)]] <- as_float32(panel_lag(data[[spec$othlab]], 6, data$idf, data$year))

    for (v in c("entry", "exit")) {
      v_year <- ifelse(na_as_largest(data[[v]]) == 1, data$year, NA_real_)
      # (stats::ave: a supplied `exit` may flag several years, whose mean must be R's)
      data[[paste0(v, "_year")]] <- stats::ave(v_year, data$idf, FUN = function(x) mean(x, na.rm = TRUE))
      data[[paste0(v, "_year")]][is.nan(data[[paste0(v, "_year")]])] <- NA_real_
      # missing where the flag itself is missing
      data[[paste0(v, "_year")]][is.na(data[[v]])] <- NA_real_
    }

    l6idf <- panel_lag(data$idf, 6, data$idf, data$year)
    f3idf <- panel_lead(data$idf, 3, data$idf, data$year)
    data$incumbent <- as.integer(!is.na(l6idf) & !is.na(f3idf))
    data$entrant <- as.integer(is.na(l6idf) & !is.na(data$entry_year) & data$entry_year > t - 6)
    data$exiting <- as.integer(is.na(f3idf) & na_as_largest(data$exit_year) < t + 3)

    f3_exit_acq <- persistence_exit_acq_f3(data)

    pos_grvar1y <- as.integer(!is.na(data[[spec$grvar1y]]) & data[[spec$grvar1y]] > 0.10)
    data$nb_years_grow <- group_fill(pos_grvar1y, data$idf, "sum")

    keep2 <- data$year == t & !is.na(data$L3employment) & data$L3employment > 0 & data$L3employment < 250 # employers below 250 at t-3
    data <- data[keep2, ]
    if (nrow(data) == 0) return(list())
    if (!is.null(f3_exit_acq)) f3_exit_acq <- f3_exit_acq[keep2]

    f3lab <- data[[paste0("F3", spec$lab)]]
    l3lab <- data[[paste0("L3", spec$lab)]]
    f3rev <- as.integer(f3lab <= l3lab)
    f3rev[is.na(f3lab) | is.na(l3lab)] <- NA

    data$lead <- classify_pre_scaling_var(data[[paste0("L3", spec$hg)]], data[[paste0("L3", spec$grvar3y)]], data$birth_year,
                                          born_after = t - 6)
    data$lead_other <- classify_pre_scaling_var(
      data[[paste0("L3", spec$othhg)]], data[[paste0("L3", spec$othgrvar3y)]], data$birth_year, born_after = t - 6
    )
    data$follow <- classify_scaling_var(data[[paste0("F3", spec$hg)]], data[[paste0("F3", spec$grvar3y)]], f3rev)
    if (!is.null(f3_exit_acq)) {
      data$follow <- ifelse(na_as_largest(f3_exit_acq) == 1, 0, data$follow)
    }
    data$follow_other <- classify_other_var(data[[paste0("F3", spec$othhg)]], data[[paste0("F3", spec$othgrvar3y)]])
    # NB: follow_other gets no exit_acq override in evolutions (unlike in transitions).

    data$ALL <- 1L

    for (group in intersect(groups, names(data))) {
      p1 <- collapse_evolution_cell(
        data, c("lead", "lead_other", "follow", "follow_other", group), spec$hg, config,
        suppress = TRUE
      )
      if (!is.null(p1)) {
        p1$scaler <- spec$hg
        p1$year <- t
        acc_p1[[length(acc_p1) + 1]] <- p1
      }
      p2 <- collapse_evolution_cell(data, c("entrant", "incumbent", "exiting", group), spec$hg, config, suppress = FALSE)
      if (!is.null(p2)) {
        p2$scaler <- spec$hg
        p2$year <- t
        acc_p2[[length(acc_p2) + 1]] <- p2
      }
    }
  }
  list(p1 = acc_p1, p2 = acc_p2)
}
