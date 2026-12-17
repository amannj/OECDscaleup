# Builds the `output_dictionary` and `output_codes` datasets (data/*.rda): every column of every
# output table, and every code those tables use (samples, categories, classes, types, model terms).
# This script is the source of truth: edit the rows below, then re-run it from the package root
#   Rscript --no-init-file data-raw/output_dictionary.R
# tests/testthat/test-output-dictionary.R runs the pipelines on example_scaleup_data() and checks
# that the columns and codes of the tables and of this dictionary agree.

# ---- shared vocabulary -------------------------------------------------------------------------
# Firm variables that the tables summarise (median_*, mean_*, share_* columns), and the input
# variables each one needs beyond the required ones (`needs`).
VARS <- list(
  age = c("age of the firm in years (year minus birth year)", ""),
  employment = c("employment (persons employed, as supplied)", ""),
  turnover = c("turnover, EUR thousand", ""),
  labour_share = c("labour share: labour costs over turnover", "labour_costs"),
  avg_wage = c("average wage: labour costs per person employed, EUR thousand", "labour_costs"),
  labour_prod = c("labour productivity: the logarithm of value added per person employed (values outside the 1st to 99th percentile of the panel are left out)", "added_value"),
  findep_rat1 = c("financial ratio 1: current assets over total assets", "current_assets, total_assets"),
  findep_rat2 = c("financial ratio 2: total liabilities over total assets", "total_liabilities, total_assets"),
  findep_rat3 = c("financial ratio 3: interest costs over total liabilities", "interest_costs, total_liabilities"),
  findep_rat4 = c("financial ratio 4: (investment - cash flow) / investment, with investment = tangible fixed assets - last year's tangible fixed assets + depreciation (missing when the firm does not invest)", "tangible_fixed_assets, depr_amort, cash_flow"),
  phys_assets = c("capital intensity: tangible fixed assets over turnover", "tangible_fixed_assets"),
  MFP = c("multi-factor productivity (Solow residual): value added divided by capital^(1 - s) x employment^s, with capital = tangible fixed assets and s = the labour share", "added_value, labour_costs, tangible_fixed_assets"),
  employment_growth3y = c("employment growth over the three years t-3 to t (employment at t / employment at t-3 - 1; values above the 99th percentile are left out)", ""),
  turnover_growth3y = c("turnover growth over the three years t-3 to t (turnover at t / turnover at t-3 - 1, in national currency for non-euro countries; values above the 99th percentile are left out)", ""),
  employment_futgrowth = c("employment growth over the next year, t to t+1 (values above the 99th percentile are left out)", ""),
  turnover_futgrowth = c("turnover growth over the next year, t to t+1 (values above the 99th percentile are left out)", ""),
  MFP_gr = c("MFP growth over the three years t-3 to t", "added_value, labour_costs, tangible_fixed_assets"),
  exp_value = c("exports of goods, EUR thousand", "trade_transactions"),
  exp_products = c("number of different exported goods (6-digit HS codes)", "trade_transactions"),
  exp_all_partners = c("number of export destination countries", "trade_transactions"),
  exp_eu_partners = c("number of export destination countries in the EU (EU membership of the year)", "trade_transactions"),
  exp_core_prod = c("share of the largest exported good (6-digit HS) in the firm's exports", "trade_transactions"),
  acquisition = c("growth by acquisition: one year's employment change is more than 80 % of the three-year change t-3 to t, and that change is more than 10 persons", ""),
  multiplant = c("firms with more than one plant", "plants"),
  independent = c("independent firms (not part of a business group)", "independent"),
  foreign_owned = c("foreign-owned firms (ultimate owner in another country)", "uco"),
  young = c("young firms (0 to 5 years old)", ""),
  y4_exporter = c("first-time exporters: the firm exported for the first time in t-3 to t (unknown while the firm's first year in the data lies in that window and it already exported then)", "trade_transactions"),
  importer = c("importers (imports of goods above zero)", "trade_transactions"),
  HGX = c("heavy exporters among the turnover scalers: export growth over t-3 to t of at least half the turnover growth that makes a turnover scaler (HGX10 in the rows of the 10 % samples, HGX20 in those of the 20 % samples)", "trade_transactions")
)
var_def <- function(v) VARS[[v]][1]
var_needs <- function(v) VARS[[v]][2]
OWN_NOTE <- " Read as ownership at t-3 only when ownership is recorded for each year: check_inputs() says whether it is."

# Definition of a summary column from its name: median_<x>, median_L3<x>, mean_<x>, mean_L3<x>,
# share_<x>, L3share_<x>, share_L3<x>.
stat_col <- function(col) {
  at <- function(lag) if (lag) " at t-3" else " at t"
  m <- regmatches(col, regexec("^(median|mean|L3share|share)_(L3)?(.*)$", col))[[1]]
  stat <- m[2]; lag <- m[3] == "L3" || stat == "L3share"; v <- m[4]
  growth <- grepl("growth|futgrowth|_gr$", v)
  when <- if (growth) "" else at(lag)
  d <- switch(stat,
    median = sprintf("Approximate median of %s%s, over the firms of the row (the mean of the five middle values, see 'Medians').", var_def(v), when),
    mean = if (v %in% c("exp_core_prod")) sprintf("Mean of the %s%s, over the firms of the row.", var_def(v), when)
           else sprintf("Mean of %s%s, over the firms of the row.", var_def(v), when),
    share = , L3share = sprintf("Share of %s%s among the firms of the row (0 to 1).", var_def(v), if (v %in% c("acquisition", "y4_exporter", "HGX")) "" else at(lag))
  )
  if (v %in% c("independent", "foreign_owned") && lag) d <- paste0(d, OWN_NOTE)
  list(definition = d, needs = var_needs(v))
}

# ---- columns shared by several tables ------------------------------------------------------------
COMMON <- list(
  year = "The year t of the row: the end of the three-year growth window t-3 to t.",
  sample = "The group of firms the row describes (see 'Samples').",
  category = "The breakdown of the row (see 'Categories'); ALL for all firms of the sample.",
  group = "The group within the breakdown, e.g. 'size 10-19' for category L3size_cat (see 'Categories'). Breakdowns are taken at t-3, the start of the growth window.",
  firm_count = "Number of firms in the row.",
  N_firms = "Number of firms in the row.",
  hg = "The scaler definition of the row (see 'Scaler definitions').",
  N_scalers = "Number of scalers in the row.",
  "dom_<var>" = "Dominance statistic of the row (only with config_scaleup(dominance = TRUE)): the share of the row's total of <var> (one column per variable in dominance_vars) held by its dominance_n largest firms. Used to decide which cells to suppress before publication; nothing is suppressed by the package."
)
common <- function(col) list(definition = COMMON[[col]], needs = "")
lvl <- function(var, when) sprintf("Sum of %s over the scalers of the row%s (missing values count as 0).", var, when)

col_def <- function(col, specific = list()) {
  if (!is.null(specific[[col]])) {
    s <- specific[[col]]
    return(list(definition = s[1], needs = if (length(s) > 1) s[2] else ""))
  }
  if (!is.null(COMMON[[col]])) return(common(col))
  if (grepl("^(median|mean|L3share|share)_", col)) return(stat_col(col))
  stop("no definition for column ", col)
}

# ---- the tables ------------------------------------------------------------------------------------
characteristics_cols <- c("year", "sample", "category", "group", "firm_count",
  paste0("median_", c("L3age", "L3employment", "L3turnover", "L3labour_share", "L3avg_wage", "L3labour_prod",
                      "L3findep_rat1", "L3findep_rat2", "L3findep_rat3", "L3findep_rat4", "L3phys_assets", "L3MFP",
                      "employment", "turnover", "labour_share", "avg_wage", "labour_prod", "findep_rat1",
                      "findep_rat2", "findep_rat3", "findep_rat4", "phys_assets", "MFP", "employment_growth3y",
                      "turnover_growth3y", "employment_futgrowth", "turnover_futgrowth", "MFP_gr")),
  paste0("mean_", c("employment_growth3y", "turnover_growth3y", "employment_futgrowth", "turnover_futgrowth")),
  "share_acquisition", paste0("L3share_", c("multiplant", "independent", "foreign_owned", "young")),
  paste0("share_", c("multiplant", "independent", "foreign_owned")), "dom_<var>")
SHARE_SAME <- " Empty in the rows broken down by the same variable."

persistence_levels <- function(prefixes) {
  out <- list()
  when <- c(L6 = " at t-6", L3 = " at t-3", T0 = " at t", F3 = " at t+3")
  for (p in prefixes) for (v in c("employment", "turnover")) out[[paste0(p, v)]] <- lvl(v, when[[if (p == "") "T0" else p]])
  out
}

TABLES <- list(
  characteristics = list(
    file = "n13_characteristics_<CT>.csv", part = "Baseline", fun = "compute_characteristics()",
    cols = characteristics_cols,
    specific = list(
      L3share_young = c(paste0("Share of young firms (0 to 5 years old) at t-3 among the firms of the row (0 to 1).", " Empty in the rows broken down by age class.")))
  ),
  transitions = list(
    file = "n13_transitions_<CT>.csv", part = "Baseline", fun = "compute_persistence()",
    cols = c("year", "FOLLOW", "FOLLOW_othvar", "category", "group", "hg", "var", "N_scalers",
             "L3employment", "employment", "F3employment", "L3turnover", "turnover", "F3turnover", "dom_<var>"),
    specific = c(list(
      year = "The cohort year t: the scalers of the row became scalers for the first time in t.",
      FOLLOW = "What happened to the scalers' own variable over the three years after t, t to t+3 (see 'Persistence classes'). Empty in the rows that classify the other variable.",
      FOLLOW_othvar = "The same for the other variable (turnover for employment scalers, employment for turnover scalers). Empty in the rows that classify the own variable.",
      var = "The variable the row classifies: employment or turnover."
    ), persistence_levels(c("L3", "", "F3")))
  ),
  evolutions_p1 = list(
    file = "n13_evolutions_p1_<CT>.csv", part = "Baseline", fun = "compute_persistence()",
    cols = c("year", "LEAD", "LEAD_othvar", "FOLLOW", "FOLLOW_othvar", "category", "group", "hg", "N_scalers", "avgN_years_gr",
             "L6employment", "L3employment", "employment", "F3employment", "L6turnover", "L3turnover", "turnover",
             "F3turnover", "dom_<var>"),
    specific = c(list(
      LEAD = "How the scalers' own variable grew over the three years before their growth window, t-6 to t-3 (see 'Persistence classes').",
      year = "The cohort year t: the scalers of the row are scalers (of definition hg) in t.",
      LEAD_othvar = "The same for the other variable.",
      FOLLOW = "What happened to the own variable over the three years after t, t to t+3 (see 'Persistence classes').",
      FOLLOW_othvar = "The same for the other variable.",
      avgN_years_gr = "Mean over the scalers of the number of years in the data in which their own variable grew by more than 10 % on the year before."
    ), persistence_levels(c("L6", "L3", "", "F3")))
  ),
  evolutions_p2 = list(
    file = "n13_evolutions_p2_<CT>.csv", part = "Baseline", fun = "compute_persistence()",
    cols = c("year", "entrant", "incumbent", "exiting", "category", "group", "hg", "N_scalers", "avgN_years_gr",
             "L6employment", "L3employment", "employment", "F3employment", "L6turnover", "L3turnover", "turnover",
             "F3turnover", "dom_<var>"),
    specific = c(list(
      year = "The cohort year t: the scalers of the row are scalers (of definition hg) in t.",
      entrant = "1 = the scalers of the row entered the market recently: not in the data at t-6, and an entry year after t-6.",
      incumbent = "1 = the scalers of the row are in the data at t-6 and at t+3.",
      exiting = "1 = the scalers of the row are not in the data at t+3 (they left it before t+3).",
      avgN_years_gr = "Mean over the scalers of the number of years in the data in which their own variable grew by more than 10 % on the year before."
    ), persistence_levels(c("L6", "L3", "", "F3")))
  ),
  contribution_p1 = list(
    file = "n13_contribution_p1_<CT>.csv", part = "Baseline", fun = "compute_contribution()",
    cols = c("year", "category", "group", "sample", "type", "variable", "N_firms", "S3sum", "L3sum", "dom_<var>"),
    specific = list(
      year = "The year t: changes are measured over the three years t-3 to t.",
      group = "The group within the breakdown, taken at t-3 (at t for firms not in the data at t-3, such as entrants).",
      sample = "The group of firms (see 'Samples'). The samples overlap: a high-growth firm is also in ALL and in its size class.",
      type = "creation: the firms whose variable grew over t-3 to t; destruction: those whose variable fell or did not change.",
      variable = "The variable: employment or turnover.",
      N_firms = "Number of firms of the sample with a change of this type.",
      S3sum = "Sum of the changes x(t) - x(t-3) of these firms: positive for creation, negative for destruction. A firm not in the data at t-3 (an entrant) counts with its whole value at t; a firm not in the data at t (an exit) with minus its value at t-3.",
      L3sum = "Sum of the values at t-3 of these firms."
    )
  ),
  contribution_p2 = list(
    file = "n13_contribution_p2_<CT>.csv", part = "Baseline", fun = "compute_contribution()",
    cols = c("year", "category", "group", "sample", "variable", "N_firms", "L3sum", "dom_<var>"),
    specific = list(
      year = "The year t: the start of the window is t-3.",
      group = "The group within the breakdown, taken at t-3 (at t for firms not in the data at t-3, such as entrants).",
      sample = "The group of firms (see 'Samples').",
      variable = "The variable: employment or turnover.",
      N_firms = "Number of firms of the sample.",
      L3sum = "Sum of the values at t-3 of the firms of the sample: the size of the sample at the start of the window, to which the changes of contribution_p1 compare."
    )
  ),
  desc_predictors = list(
    file = "n13_desc_predictors_<CT>.csv", part = "Baseline", fun = "compute_predictors()",
    needs = "added_value, labour_costs, tangible_fixed_assets",
    cols = c("year", "category", "group", "scalertype", "type", "N_firms",
             paste0("median_", c("L3age", "L3employment", "L3turnover", "employment", "turnover",
                                 "employment_growth3y", "turnover_growth3y")),
             "mean_employment_growth3y", "mean_turnover_growth3y", "Perc", "dom_<var>"),
    specific = list(
      group = "The group within the breakdown, taken at t-3; 'Total' for category ALL.",
      scalertype = "The scalers the row describes (see 'Scaler definitions'); f_ marks a firm's first year as a scaler.",
      type = "The scaler type, from where the firm stood at t-3 in its sector and year (see 'Scaler types').",
      N_firms = "Number of scalers of this type in the row's group and year.",
      Perc = "Share of this type among the classified scalers (types Strategic, Transformational and Expansionist) of the same group and year, in %. Empty for the other types."
    )
  ),
  regs_predictors = list(
    file = "n13_regs_predictors_<CT>.csv", part = "Baseline", fun = "compute_predictors()",
    needs = "added_value, labour_costs, tangible_fixed_assets",
    cols = c("model", "controls", "obs", "year", "sample", "depvar", "mean_depvar", "indepvar", "b", "se", "t",
             "pval", "lb95", "ub95", "df", "dom_<var>"),
    specific = list(
      model = "The predictor of the model (see 'Regression terms'): 1 = MFP at t-3 in the top quartile; 2 = MFP growth over t-3 to t in the top quartile; 3 = the average wage and capital intensity at t-3 in the top quartile.",
      controls = "yes = the model also controls for age class, size class and region at t-3; no = it does not.",
      obs = "Number of firms in the estimation: firms that could be scalers under depvar in year t (10 or more and fewer than 250 employees at t-3, growth known), in the sample, with every variable of the model known.",
      year = "The year t of the dependent variable.",
      sample = "The firms of the estimation (see 'Samples'): ALL, young firms, small firms, or one sector group.",
      depvar = "The dependent variable: 1 if the firm is a scaler in t under this definition (see 'Scaler definitions'), else 0. A linear probability model.",
      mean_depvar = "Mean of the dependent variable in the estimation: the share of scalers.",
      indepvar = "The term of the row (see 'Regression terms').",
      b = "Coefficient: the change in the probability of being a scaler (0 to 1) linked to the term.",
      se = "Standard error, robust to heteroskedasticity (HC1).",
      t = "t statistic, b / se.",
      pval = "p-value of b = 0 (two-sided).",
      lb95 = "Lower bound of the 95 % confidence interval of b.",
      ub95 = "Upper bound of the 95 % confidence interval of b.",
      df = "Residual degrees of freedom.",
      "dom_<var>" = "Dominance statistic of the estimation sample (only with config_scaleup(dominance = TRUE)): the share of the sample's total of <var> held by its dominance_n largest firms."
    )
  ),
  top_scalers = list(
    file = "sa_top_scalers_<CT>.csv", part = "Scaler analysis", fun = "compute_top_scalers()",
    cols = c("year", "sample", "joint_growth", "category", "group", "firm_count", "n_ranked", "rank_cutoff",
             paste0("median_", c("L3age", "L3employment", "L3turnover", "L3labour_prod", "L3findep_rat1",
                                 "L3findep_rat2", "L3findep_rat3", "L3findep_rat4", "L3MFP", "employment", "turnover",
                                 "labour_prod", "employment_growth3y", "turnover_growth3y", "employment_futgrowth",
                                 "turnover_futgrowth")),
             paste0("mean_", c("employment_growth3y", "turnover_growth3y", "employment_futgrowth", "turnover_futgrowth")),
             paste0("share_L3", c("independent", "foreign_owned", "multiplant", "young")),
             "S3pos_employment", "S3pos_turnover", "share_creation_employment", "share_creation_turnover", "dom_<var>"),
    specific = list(
      sample = "The top scalers of the row: <scaler>_<index>_<cutoff>, e.g. HGE20_rel_p10, or <scaler>_ranked for all ranked scalers (see 'Samples').",
      joint_growth = "FALSE: all scalers are ranked; TRUE: only scalers whose other variable also grew over t-3 to t (turnover for employment scalers, employment for turnover scalers).",
      n_ranked = "Number of scalers ranked in year t.",
      rank_cutoff = "The last rank in the sample: 50 for top50, else the share times n_ranked, rounded up. Firms tied at the cut-off are all included.",
      share_L3young = "Share of young firms (0 to 5 years old) at t-3 among the firms of the row (0 to 1).",
      S3pos_employment = "Gross employment creation of the row's firms over t-3 to t: the sum of their positive changes.",
      S3pos_turnover = "Gross turnover creation of the row's firms over t-3 to t, EUR thousand.",
      share_creation_employment = "S3pos_employment over the gross employment creation of all firms in the same year and group (entrants count with their whole size).",
      share_creation_turnover = "S3pos_turnover over the gross turnover creation of all firms in the same year and group."
    )
  ),
  midcap_incidence = list(
    file = "sa_midcap_incidence_<CT>.csv", part = "Scaler analysis", fun = "compute_midcap_crossings()",
    cols = c("definition", "sample", "category", "group", "step", "at_risk", "cross_mid", "cross_large", "exits",
             "censored", "cif_mid", "cif_large", "cif_exit"),
    specific = list(
      definition = "The mid-cap definition (see 'Mid-cap definitions').",
      sample = "The firms followed (see 'Samples'): scalers, their pool of non-scalers, or top scalers.",
      group = "The group within the breakdown, taken at t-3, when the firm enters the risk set.",
      step = "Years since entry into the risk set at t-3: step 1 is t-2, step 3 is t, step 4 is t+1.",
      at_risk = "Firms still followed at the start of the step (not yet crossed, exited or censored).",
      cross_mid = "Firms crossing into mid-cap status at this step (confirmed in the next year).",
      cross_large = "Firms crossing straight past the mid-cap band into large-firm status at this step.",
      exits = "Firms leaving the data at this step before crossing (a competing event).",
      censored = "Firms whose follow-up ends at this step without an event (the end of the data).",
      cif_mid = "Cumulative share of the entering firms that have crossed into mid-cap status by this step (Aalen-Johansen, exits as a competing event).",
      cif_large = "The same for crossings into large-firm status.",
      cif_exit = "Cumulative share that have exited first by this step."
    )
  ),
  midcap_entry = list(
    file = "sa_midcap_entry_<CT>.csv", part = "Scaler analysis", fun = "compute_midcap_crossings()",
    cols = c("definition", "sample", "category", "group", "n_entering", "n_followed", "n_above_at_entry",
             "n_status_missing_at_entry", "n_no_followup"),
    specific = list(
      definition = "The mid-cap definition (see 'Mid-cap definitions').",
      sample = "The firms (see 'Samples').",
      group = "The group within the breakdown, taken at t-3.",
      n_entering = "Firms of the sample with 10 to fewer than 250 employees at t-3 (one entry per firm, at its first year in the sample).",
      n_followed = "Of these, the firms followed: SME status at t-3 and at least one year to follow.",
      n_above_at_entry = "Firms not followed because they were already above SME status at t-3 (e.g. turnover and balance sheet above the SME ceilings).",
      n_status_missing_at_entry = "Firms not followed because their status at t-3 cannot be decided from the data.",
      n_no_followup = "Firms not followed because the data end before a crossing could be confirmed."
    )
  ),
  midcap_by_year = list(
    file = "sa_midcap_by_year_<CT>.csv", part = "Scaler analysis", fun = "compute_midcap_crossings()",
    cols = c("definition", "sample", "category", "group", "year", "at_risk", "cross_mid", "cross_large", "exits",
             "status_missing"),
    specific = list(
      definition = "The mid-cap definition (see 'Mid-cap definitions').",
      sample = "The firms followed (see 'Samples').",
      group = "The group within the breakdown, taken at t-3.",
      year = "The calendar year.",
      at_risk = "Firms followed in this year.",
      cross_mid = "Crossings into mid-cap status in this year.",
      cross_large = "Crossings straight into large-firm status in this year.",
      exits = "Firms leaving the data in this year before crossing.",
      status_missing = "Followed firms without a status this year (no row, or values that cannot decide it): a crossing can neither start nor be confirmed in such a year."
    )
  ),
  midcap_coverage = list(
    file = "sa_midcap_coverage_<CT>.csv", part = "Scaler analysis", fun = "compute_midcap_crossings()",
    cols = c("year", "firm_years_100plus", "with_turnover_and_assets", "share_with_both"),
    specific = list(
      year = "The calendar year.",
      firm_years_100plus = "Firms with 100 or more employees in the year.",
      with_turnover_and_assets = "Of these, the firms with both turnover and total assets known: the data the definitions small_midcap and sme_exit need near the thresholds.",
      share_with_both = "with_turnover_and_assets / firm_years_100plus."
    )
  ),
  midcap_hazard = list(
    file = "sa_midcap_hazard_<CT>.csv", part = "Scaler analysis", fun = "compute_midcap_crossings()",
    cols = c("definition", "sample", "window", "term", "b", "se", "z", "pval", "lb95", "ub95", "odds_ratio", "obs",
             "firms", "events", "mean_depvar", "ame_scaler", "converged"),
    specific = list(
      definition = "The mid-cap definition (see 'Mid-cap definitions').",
      sample = "The firms of the model: scalers and their pool of non-scalers together, e.g. 'HGE20 vs HGE20_nonscaler_pool'.",
      window = "from_t-3: every year from entry at t-3; after_window: only the years after the growth window (from t+1) of firms that had not crossed by t, so the scaler effect is net of the growth that makes a scaler.",
      term = "The term of the row (see 'Regression terms').",
      b = "Coefficient of the logit model of crossing into mid-cap or large status in a year (log odds).",
      se = "Standard error, clustered by firm.",
      z = "z statistic, b / se.",
      pval = "p-value of b = 0 (two-sided).",
      lb95 = "Lower bound of the 95 % confidence interval of b.",
      ub95 = "Upper bound of the 95 % confidence interval of b.",
      odds_ratio = "exp(b): the factor by which the odds of crossing change with the term.",
      obs = "Number of firm-years in the model.",
      firms = "Number of firms in the model.",
      events = "Number of crossings in the model.",
      mean_depvar = "Share of firm-years with a crossing.",
      ame_scaler = "Average change in the yearly probability of crossing when 'scaler' goes from 0 to 1 (the same in every row of the model).",
      converged = "TRUE if the estimation converged."
    )
  ),
  trade_characteristics_p1 = list(
    file = "n16_trade_characteristics_p1_<CT>.csv", part = "Trade (optional)", fun = "compute_trade_characteristics()",
    needs = "trade_transactions",
    cols = c("year", "sample", "category", "group", "firm_count",
             paste0("median_", c("L3age", "L3employment", "L3turnover", "L3labour_share", "L3avg_wage", "L3labour_prod",
                                 "L3findep_rat1", "L3findep_rat2", "L3findep_rat3", "L3findep_rat4", "L3phys_assets",
                                 "L3MFP", "employment", "turnover", "labour_share", "avg_wage", "labour_prod",
                                 "findep_rat1", "findep_rat2", "findep_rat3", "findep_rat4", "phys_assets", "MFP",
                                 "employment_growth3y", "turnover_growth3y", "employment_futgrowth",
                                 "turnover_futgrowth", "MFP_gr", "L3exp_value", "exp_value", "L3exp_products",
                                 "exp_products", "L3exp_all_partners", "exp_all_partners", "L3exp_eu_partners",
                                 "exp_eu_partners")),
             paste0("mean_", c("employment_growth3y", "turnover_growth3y", "employment_futgrowth", "turnover_futgrowth")),
             "share_acquisition", "mean_L3exp_core_prod", "mean_exp_core_prod",
             paste0("L3share_", c("multiplant", "independent", "foreign_owned", "young")),
             paste0("share_", c("multiplant", "independent", "foreign_owned")),
             "share_y4_exporter", "share_L3importer", "share_importer", "dom_<var>"),
    specific = list(
      L3share_young = "Share of young firms (0 to 5 years old) at t-3 among the firms of the row (0 to 1).",
      share_L3importer = c("Share of importers at t-3 among the firms of the row (0 to 1).", "trade_transactions")
    )
  ),
  trade_characteristics_p2 = list(
    file = "n16_trade_characteristics_p2_<CT>.csv", part = "Trade (optional)", fun = "compute_trade_characteristics()",
    needs = "trade_transactions",
    cols = c("year", "sample", "category", "group", "firm_count",
             paste0("median_", c("L3exp_value", "exp_value", "L3exp_products", "exp_products", "L3exp_all_partners",
                                 "exp_all_partners", "L3exp_eu_partners", "exp_eu_partners")),
             "mean_L3exp_core_prod", "mean_exp_core_prod", "share_y4_exporter", "share_L3importer", "share_importer",
             "share_HGX", "dom_<var>"),
    specific = list(
      sample = "The scalers the row describes, among the firms exporting at t (see 'Samples').",
      share_L3importer = c("Share of importers at t-3 among the firms of the row (0 to 1).", "trade_transactions")
    )
  )
)

rows <- list()
for (tb in names(TABLES)) {
  T <- TABLES[[tb]]
  for (col in T$cols) {
    d <- col_def(col, T$specific)
    if (tb == "characteristics" && grepl("^(L3)?share_(multiplant|independent|foreign_owned)$", col)) {
      d$definition <- paste0(d$definition, SHARE_SAME)
    }
    needs <- d$needs
    if (!is.null(T$needs) && !nzchar(needs)) needs <- T$needs
    rows[[length(rows) + 1]] <- data.frame(table = tb, file = T$file, part = T$part, `function` = T$fun,
                                           column = col, definition = d$definition, needs = needs,
                                           stringsAsFactors = FALSE, check.names = FALSE)
  }
}
output_dictionary <- tibble::as_tibble(do.call(rbind, rows))
stopifnot(!anyDuplicated(output_dictionary[c("table", "column")]))

# ---- codes -----------------------------------------------------------------------------------------
code <- function(field, code, meaning, tables) {
  data.frame(field = field, code = code, meaning = meaning, tables = tables, stringsAsFactors = FALSE)
}
SCALER_TABLES <- "characteristics, transitions, evolutions, desc_predictors, regs_predictors, contribution, top_scalers, midcap, trade_characteristics"
scaler_defs <- rbind(
  code("scaler definition", "HGE20", "Employment scaler: average annual employment growth above 20 % over t-3 to t, with 10 or more employees at t-3.", SCALER_TABLES),
  code("scaler definition", "HGE10", "As HGE20 with growth above 10 % a year.", SCALER_TABLES),
  code("scaler definition", "HGT20", "Turnover scaler: average annual turnover growth (national currency) above 20 % over t-3 to t, with 10 or more employees at t-3.", SCALER_TABLES),
  code("scaler definition", "HGT10", "As HGT20 with growth above 10 % a year.", SCALER_TABLES),
  code("scaler definition", "HGET20", "Employment or turnover scaler (HGE20 or HGT20).", SCALER_TABLES),
  code("scaler definition", "HGET10", "Employment or turnover scaler (HGE10 or HGT10).", SCALER_TABLES),
  code("scaler definition", "HGB20", "Employment and turnover scaler (HGE20 and HGT20).", "characteristics"),
  code("scaler definition", "HGB10", "Employment and turnover scaler (HGE10 and HGT10).", "characteristics"),
  code("scaler definition", "MHGE20", "Micro employment scaler: as HGE20 for firms with fewer than 10 employees at t-3.", "characteristics, transitions, evolutions"),
  code("scaler definition", "MHGT20", "Micro turnover scaler: as HGT20 for firms with fewer than 10 employees at t-3.", "characteristics, transitions, evolutions"),
  code("scaler definition", "f_<scaler>", "The firm's first year as a scaler of this definition, e.g. f_HGET20.", "characteristics, desc_predictors"),
  code("scaler definition", "HGX20", "Heavy exporting turnover scaler: an HGT20 scaler whose exports grew over t-3 to t by at least half the turnover growth that makes an HGT20 scaler.", "trade_characteristics"),
  code("scaler definition", "HGX10", "The same for HGT10.", "trade_characteristics"),
  code("scaler definition", "HGNX20", "Light exporting turnover scaler: an HGT20 scaler whose exports grew less than that.", "trade_characteristics"),
  code("scaler definition", "HGNX10", "The same for HGT10.", "trade_characteristics")
)
samples <- rbind(
  code("sample", "<scaler>", "The scalers of a definition (see 'Scaler definitions'), with 10 to fewer than 250 employees at t-3 (fewer than 10 for MHGE20 / MHGT20).", "characteristics, contribution, midcap, trade_characteristics"),
  code("sample", "<scaler>_nonscaler_pool", "The comparison group of a definition: firms that could have been scalers (10 to fewer than 250 employees at t-3, growth known) but are not. For MHGE20 / MHGT20: firms with fewer than 10 employees at t-3 that are not micro scalers. For HGB: firms that are neither HGE nor HGT scalers.", "characteristics, midcap, trade_characteristics"),
  code("sample", "micro", "Firms with fewer than 10 employees at t-3.", "characteristics, contribution"),
  code("sample", "non_micro_sme", "Firms with 10 to fewer than 250 employees at t-3.", "characteristics"),
  code("sample", "non_micro_SMEs", "Firms with 10 to fewer than 250 employees at t-3.", "contribution"),
  code("sample", "ALL", "All firms (in regs_predictors: all firms that could be scalers).", "contribution, regs_predictors"),
  code("sample", "non<scaler>", "Firms that could have been scalers of the definition but are not (as <scaler>_nonscaler_pool), e.g. nonHGE20.", "contribution"),
  code("sample", "entrants", "Firms that entered the market in t, t-1 or t-2.", "contribution"),
  code("sample", "exiting", "Firms that left the data in t-2, t-1 or t (their last year in the data was t-3, t-2 or t-1).", "contribution"),
  code("sample", "Young firms", "Firms 0 to 5 years old at t-3.", "regs_predictors"),
  code("sample", "Small firms (< 50 employees)", "Firms with fewer than 50 employees at t-3.", "regs_predictors"),
  code("sample", "<sector group>", "The firms of one sector group at t-3 (see the groups of L3tech_grad).", "regs_predictors"),
  code("sample", "<scaler>_<index>_<cutoff>", "Top scalers: HGE20 or HGT20 scalers ranked by growth index <index> (rel: relative growth x(t) / x(t-3) - 1; abs: absolute growth x(t) - x(t-3); bs: Birch-Schreyer, the absolute growth times x(t) / x(t-3)), keeping the ranks up to <cutoff> (top50: the 50 fastest; p1, p5, p10, p25: the fastest 1, 5, 10, 25 % of the ranked scalers). Ranked within the year, nationally; growth by acquisition is not ranked.", "top_scalers, midcap"),
  code("sample", "<scaler>_ranked", "All ranked scalers of the year (the base of the cut-offs).", "top_scalers"),
  code("sample", "<scaler> vs <scaler>_nonscaler_pool", "Scalers and their comparison group in one model.", "midcap_hazard")
)
categories <- rbind(
  code("category", "ALL", "No breakdown: all firms of the sample (group 'full sample'; 'Total' in desc_predictors).", "all"),
  code("category", "L3size_cat", "Size class by employment at t-3: size 0-9, size 10-19, size 20-49, size 50-99, size 100-249, size 250+.", "all"),
  code("category", "L3age_cat", "Age class at t-3: Young (0-5), Medium-age (6-10), Mature (11+) years.", "all"),
  code("category", "L3tech_grad", "Sector group at t-3, from the NACE division: Medium-high tech mfg, Medium-low tech mfg & extractive, Advanced services, Other services tradable, Education, social, health, Construction, Other services non-tradable.", "all"),
  code("category", "L3region_2d", "TL2 region at t-3 (the NUTS 2 code in EU countries).", "characteristics, persistence, contribution, predictors, trade_characteristics"),
  code("category", "L3typology_UR", "Urban/rural type of the TL3 region at t-3 (OECD access-to-cities typology): Large metropolitan region, Metropolitan region, Region near a metropolitan area, Region with/near a small-medium city, Remote region.", "characteristics, persistence, contribution, predictors, top_scalers, trade_characteristics"),
  code("category", "L3independent", paste0("Independence at t-3: Independent, Affiliate (part of a business group).", OWN_NOTE), "characteristics, persistence, predictors, top_scalers, midcap, trade_characteristics"),
  code("category", "L3foreign_owned", paste0("Foreign ownership at t-3: Yes, No.", OWN_NOTE), "characteristics, persistence, top_scalers, trade_characteristics"),
  code("category", "L3multiplant", "More than one plant at t-3: Yes, No.", "characteristics, persistence, top_scalers, trade_characteristics"),
  code("category", "L3reg_techgrad", "Region x sector group at t-3: '<region>_<sector group>' (TL2 regions with few firms are merged into their TL1 region).", "characteristics, contribution"),
  code("category", "L3ind_a38", "Industry at t-3, OECD STAN A38 groups of NACE divisions (e.g. D26, D45T47).", "characteristics, contribution"),
  code("category", "L3size_age", "Small firms (10 to 49 employees) at t-3 by age: small_young (0 to 10 years), small_old (11 years and more).", "characteristics, contribution, predictors, trade_characteristics"),
  code("category", "L3exporter", "Exporter at t-3: Exporter, Non-exporter.", "trade_characteristics, top_scalers, midcap (with a trade panel)"),
  code("category", "L3sector_exporter", "Sector x exporter at t-3: manufact_export, manufact_not_export, tradable_serv_export, tradable_serv_not_export (manufacturing = the two tech mfg groups; tradable services = Advanced services and Other services tradable).", "trade_characteristics"),
  code("category", "L3digit_sect", "Digital intensity of the A38 industry at t-3: Low, Medium-low, Medium-high, High digital intensity.", "trade_characteristics")
)
classes <- rbind(
  code("persistence class", "HG again", "High growth again in the three years after t: a scaler of the same definition at t+3 (FOLLOW); for FOLLOW_othvar, of the other variable's definition.", "transitions, evolutions"),
  code("persistence class", "HG", "Before: already high growth over t-6 to t-3 (LEAD).", "evolutions"),
  code("persistence class", "Growing", "Grew by more than 10 % over the three years, without high growth.", "transitions, evolutions"),
  code("persistence class", "Stable", "Changed by between -10 % and +10 % over the three years.", "transitions, evolutions"),
  code("persistence class", "Partial reversal", "Fell by more than 10 % over t to t+3, but stayed above its level at t-3.", "transitions, evolutions"),
  code("persistence class", "Full reversal", "Fell back to or below its level at t-3, the start of the growth window.", "transitions, evolutions"),
  code("persistence class", "Shrinking", "Fell by more than 10 % over the three years (the other variable, and LEAD).", "transitions, evolutions"),
  code("persistence class", "Entry", "Before: the firm was born after t-6, so it has no growth over t-6 to t-3 (LEAD).", "evolutions"),
  code("persistence class", "Missing info", "Growth over the three years unknown, e.g. the firm left the data or a value is missing.", "transitions, evolutions"),
  code("persistence class", "Acquisition", "The firm exited by acquisition in t to t+2 (needs exit_acq).", "transitions, evolutions"),
  code("persistence class", "Aggregated", "Rows of evolutions_p1 with 5 scalers or fewer are merged into one row per group, with every class 'Aggregated'.", "evolutions")
)
types <- rbind(
  code("scaler type", "Strategic (productivity)", "At t-3 in the top quartile of its NACE division and year for MFP only.", "desc_predictors"),
  code("scaler type", "Strategic (capital)", "At t-3 in the top quartile for capital intensity (tangible fixed assets over turnover) only.", "desc_predictors"),
  code("scaler type", "Strategic (labour)", "At t-3 in the top quartile for the average wage only.", "desc_predictors"),
  code("scaler type", "Strategic (mixed)", "At t-3 in the top quartile for more than one of the three.", "desc_predictors"),
  code("scaler type", "Transformational", "In none of the top quartiles, but MFP or gross profit (value added minus labour costs) grew over t-3 to t.", "desc_predictors"),
  code("scaler type", "Expansionist", "In none of the top quartiles, and neither MFP nor gross profit grew.", "desc_predictors"),
  code("scaler type", "Missing info", "A quartile or MFP growth is unknown, and none of the known quartiles is the top one.", "desc_predictors"),
  code("scaler type", "<50 year-sector N", "Missing info because the division and year have fewer than 50 firms with the value, too few for quartiles.", "desc_predictors"),
  code("scaler type", "Unclassified", "None of the rules apply.", "desc_predictors"),
  code("contribution type", "creation", "Firms whose variable grew over t-3 to t.", "contribution_p1"),
  code("contribution type", "destruction", "Firms whose variable fell or did not change over t-3 to t.", "contribution_p1")
)
terms <- rbind(
  code("regression term", "L3q4_MFP_d", "1 if MFP at t-3 is in the top quartile of the firm's NACE division and year (model 1).", "regs_predictors"),
  code("regression term", "q4_MFP_gr_d", "1 if MFP growth over t-3 to t is in the top quartile of the division and year (model 2).", "regs_predictors"),
  code("regression term", "L3q4_avg_wage_d", "1 if the average wage at t-3 is in the top quartile (model 3).", "regs_predictors"),
  code("regression term", "L3q4_phys_assets_d", "1 if capital intensity at t-3 is in the top quartile (model 3).", "regs_predictors"),
  code("regression term", "_cons", "The constant.", "regs_predictors"),
  code("regression term", "<level>.<control>", "A control (controls = yes) for one level of L3age_cat (0, 6, 11), L3size_cat (10, 20, 50, 100) or L3region_2d (the regions numbered in the sort order of their codes). A 'b' after the level, e.g. 0b.L3age_cat, marks the base level, left out of the estimation (b = 0); an 'o', e.g. 20o.L3size_cat, a level omitted because no firm of the estimation has it or it duplicates other terms (b = 0).", "regs_predictors"),
  code("regression term", "o.<term>", "A predictor omitted from the estimation because it does not vary or duplicates other terms (b = 0), e.g. o.L3q4_avg_wage_d.", "regs_predictors"),
  code("regression term", "(Intercept)", "The constant.", "midcap_hazard"),
  code("regression term", "scaler", "1 for the scalers, 0 for their comparison group: the scaler effect.", "midcap_hazard"),
  code("regression term", "log_employment", "Logarithm of employment in the year before.", "midcap_hazard"),
  code("regression term", "employment_growth1y", "Employment growth over the year before.", "midcap_hazard"),
  code("regression term", "log_turnover_per_employee", "Logarithm of turnover per employee in the year before.", "midcap_hazard"),
  code("regression term", "independent", "1 if independent in the year before (needs independent).", "midcap_hazard"),
  code("regression term", "exporter", "1 if exporting in the year before (with a trade panel).", "midcap_hazard"),
  code("regression term", "young", "1 if 0 to 5 years old in the year before.", "midcap_hazard"),
  code("regression term", "step", "Years since entry into the risk set.", "midcap_hazard"),
  code("regression term", "step_sq", "step squared.", "midcap_hazard"),
  code("regression term", "trend", "A linear calendar-year trend.", "midcap_hazard")
)
midcap <- rbind(
  code("mid-cap definition", "employment_250", "Mid-cap from 250 employees, large from 3,000 employees.", "midcap"),
  code("mid-cap definition", "sme_exit", "Leaving the SME category (Recommendation 2003/361/EC): 250 or more employees, or turnover above EUR 50 m and balance sheet (total assets) above EUR 43 m; large from 3,000 employees.", "midcap"),
  code("mid-cap definition", "small_midcap", "EU small mid-cap (Recommendation (EU) 2025/1099): above the SME ceilings, with fewer than 750 employees and turnover of at most EUR 150 m or a balance sheet of at most EUR 129 m; above that, large.", "midcap"),
  code("hazard window", "from_t-3", "Every year from entry into the risk set at t-3.", "midcap_hazard"),
  code("hazard window", "after_window", "Only the years after the growth window (t+1 on) of firms that had not crossed by t.", "midcap_hazard")
)
output_codes <- tibble::as_tibble(rbind(scaler_defs, samples, categories, classes, types, terms, midcap))
stopifnot(!anyDuplicated(output_codes[c("field", "code")]))

save(output_dictionary, file = "data/output_dictionary.rda", compress = "bzip2", version = 2)
save(output_codes, file = "data/output_codes.rda", compress = "bzip2", version = 2)
