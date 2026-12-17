# Baseline input data: baseline_financials and baseline_plants

This article describes the input data of the baseline
([`run_baseline()`](https://amannj.github.io/OECDscaleup/reference/run_baseline.md)):
what each variable should contain, how high a priority it has, and what
the package does with it. The extra input of the trade extension is
described in [Trade input
data](https://amannj.github.io/OECDscaleup/articles/input-trade-data.md).
The same information is in the package dataset `variable_dictionary`
([`?variable_dictionary`](https://amannj.github.io/OECDscaleup/reference/variable_dictionary.md)),
for use in code.

Before a run, `check_inputs(cfg)` checks the files in `input_dir`
against this dictionary: what would stop the build, what looks wrong or
will be lost, and what the build will do to the data. Its report holds
counts, shares and years only, never firm records, so it can be shared
with the OECD team.

## Files

The baseline reads its input files from `config$input_dir`. Each file
may be a `.dta` file or a CSV file with a schema (see [CSV
files](#csv-files) below): the package reads what it gets. `<CTY>` is
the ISO3 country code (ISO 3166-1 alpha-3, for example `FRA` for France
or `DEU` for Germany) given to `config_scaleup(country = )`; the package
accepts no other form of country code.

| File | Content | Needed |
|----|----|----|
| `baseline_financials_<CTY>.dta` or `.csv` | Firm-level panel: one row per firm and year, basic variables with a standard naming structure and no derived indices (growth rates and the like) | always |
| `baseline_plants_<CTY>.dta` or `.csv` | Establishment-level data: one row per plant and year | optional (gives `multiplant`) |

The baseline writes the indicator panel `baseline_indicator_panel_<CTY>`
back to the input folder, in the format of `baseline_financials`.

### Reference tables

Two reference tables are optional: by default the package uses its own
(see [Reference data](#reference-data) below).

| Table | Content | Default |
|----|----|----|
| `tl3_typology` | OECD regional typology of TL3 regions, for the urban/rural breakdown | the package’s: the OECD territorial correspondence table TL2024 (TL2024 and TL2021 regions) |
| `exchange_rates` | Annual average euro exchange rates of the non-euro countries | the package’s, 2008-2025 |

A different table can be used instead, but it must be given explicitly
in the configuration, `config_scaleup(tl3_typology = )` or
`config_scaleup(exchange_rates = )`, as a data frame or as the path of a
`.dta` or `.csv` file; a file in the input folder is not picked up. See
[Get started:
configuration](https://amannj.github.io/OECDscaleup/articles/OECDscaleup.html#configuration)
for an example.

### CSV files

A file in both formats stops the run: keep one. A CSV file comes with a
**schema**, a small CSV file next to it named `<file>_schema.csv` (for
example `baseline_financials_FRA_schema.csv`), with one row per column
of the data file and two columns:

| variable    | type      |
|-------------|-----------|
| `idf`       | `numeric` |
| `turnover`  | `numeric` |
| `region_2d` | `string`  |
| …           | …         |

The type is one of three:

| Type | What it holds | Example |
|----|----|----|
| `numeric` | Any number, with or without decimals | `turnover` = `1234.5` (EUR thousand) |
| `integer` | Whole numbers only; `numeric` works for them too | `year` = `2019` |
| `string` | Text, including codes made of digits whose leading zeros count | `region_2d` = `"FR10"`, `prod_code` = `"01012100"` |

The package reads each column with its type, so codes keep their letters
and leading zeros (as `string`) and numbers are numbers. A number stored
as `string` cannot be used in a computation; a code stored as `numeric`
loses its leading zeros. `write_input_schema(cfg)` writes a schema for
each file, as a template: with the columns of the CSV file if it is
already there (types from this dictionary, and `string` for columns the
dictionary does not have, with a message to check them), otherwise with
the variables of this dictionary.

The CSV files themselves are **comma-separated**, use a **decimal
point** and no thousands separator, are encoded in **UTF-8**, and write
missing values as an empty field, `.` or `NA`.
[`check_inputs()`](https://amannj.github.io/OECDscaleup/reference/check_inputs.md)
reports a file in both formats, a missing schema, columns not in the
schema (and schema rows without a column), and numeric columns with
values that are not numbers (for example a decimal comma), with the
number of rows only. Numbers are read exactly, so a CSV file gives the
same results as a `.dta` file with the same values stored in double
precision.

## General rules

1.  **Missing values** are coded `.` in numeric variables and `"."` in
    string variables. The package also reads an empty string as missing.
2.  **Money variables are in EUR thousand**, at current (nominal)
    prices. Values in national currency are converted to euros with the
    Eurostat annual average exchange rates ([Eurostat
    2026](#ref-eurostat_exr)). A panel delivered in euros is declared
    with `config_scaleup(monetary_unit = "EUR")`, and the build divides
    the money variables (column “Cleaning” below) by 1000. The build
    stops if the median turnover per employee of firms with 10 to 49
    employees does not fit EUR thousand (above 5,000 or below 1).
3.  **Sector codes** follow NACE Rev. 2 or NACE Rev. 2.1 ([Eurostat
    2008](#ref-nace_rev2); [European Commission 2023](#ref-nace_rev21))
    (or ISIC Rev. 4), not ISIC Rev. 3 or NACE Rev. 1.1. The NACE
    revision is declared with `config_scaleup(nace_revision = "2")` or
    `"2.1"`. A panel that switches from NACE Rev. 2 to NACE Rev. 2.1
    gives the first NACE Rev. 2.1 year as `nace_rev21_from`. The build
    checks the section letters against the divisions for the declared
    NACE revision, stops on a mismatch, and converts NACE Rev. 2.1 codes
    to NACE Rev. 2, for which the sector rules are written. The analysis
    covers the business economy excluding agriculture, finance and
    insurance, public administration and households.
4.  **Regions** are codes of the OECD territorial (TL) classification:
    TL2 and TL3 regions, which are the NUTS 2 and NUTS 3 regions in EU
    countries. The TL classification is declared with
    `config_scaleup(tl_classification = )`: `"TL2024"` (the default;
    NUTS
    2024. or `"TL2021"` (NUTS 2021). It selects the regional typology
          used for the urban/rural breakdown;
          [`check_inputs()`](https://amannj.github.io/OECDscaleup/reference/check_inputs.md)
          reports how many of the region codes are found in each.
5.  **Country codes** are ISO3 codes, like `<CTY>`: `uco` (the ultimate
    country of ownership) is `"DEU"`, not `"DE"`.
6.  **`year`** is the calendar year the data refer to, not the year the
    accounts were filed. A firm appears at most once per year.
7.  **Ownership is recorded for each year.** `independent` and `uco`
    hold the owner of the firm in that year. Several tables break the
    results down by ownership three years earlier, at the start of the
    growth window (for example, the share of scalers that were
    foreign-owned at *t*-3). Some data sources only hold the current
    owner and copy it to every year. Then a firm bought by a foreign
    group after it grew shows as foreign-owned before it grew, and the
    breakdown mixes up cause and effect: fast-growing firms are bought,
    rather than owned firms growing fast.
    [`check_inputs()`](https://amannj.github.io/OECDscaleup/reference/check_inputs.md)
    reports whether these values ever change within a firm (a warning if
    they never do) and whether the changes bunch up in one year (a
    warning: probably a change of coding or source, so the years before
    and after are not comparable).

## Variables

Each variable has a priority, the OECD’s request to the data providers:

- **Must-have**: the baseline does not run without it, or its core
  indicators depend on it.
- **Nice-to-have, first order**: used for important breakdowns and
  indicators; please supply it if it is available.
- **Nice-to-have, second order**: supply it if it is easy to.

What the package itself needs is in the right-hand part of each table:
some variables are derived when absent (`age`, `exit`), and some are
collected for future work and not used yet.

The column “Source” names the statistics a variable usually comes from:
BR = business register; BD = business demography; SBS = structural
business statistics, with the SBS variable code ([Eurostat
2021](#ref-eurostat2021sbs)); ITGS = international trade in goods
statistics ([Eurostat 2022](#ref-eurostat2022itgs)); ITSS =
international trade in services statistics; IFATS = inward foreign
affiliates statistics; BACH and ERICA = the harmonised company accounts
of the central balance-sheet data offices ([BACH Working Group
2015](#ref-bach2015); [ERICA Working Group 2018](#ref-erica2018)). The
full references are listed under [References](#references).

### baseline_financials

Full-width view

[TABLE]

#### Other columns the package reads

These are not part of the dictionary, but `baseline_financials` may
carry them:

- `age_cat`: the age class instead of `birth_year`, coded 0 (0-5 years),
  6 (6-10 years) and 11 (11 years or more). With both supplied,
  `birth_year` is used for age and entry and the supplied `age_cat` is
  kept as the age class.
- `number_plants`, `multiplant`: if already present in
  `baseline_financials` (from an earlier run), they are kept for the
  firm-years without records in `baseline_plants`.
- `consolidation_code`: the type of accounts (codes as in Orbis). Where
  present, the high-growth scalers
  ([`run_high_growth_scalers()`](https://amannj.github.io/OECDscaleup/reference/run_high_growth_scalers.md))
  give a mid-cap status only to unconsolidated accounts (`U1`, `U2`).
- `country`: dropped.

### baseline_plants

The plant file is optional. Without it there is no `multiplant`
indicator and the tables have no breakdown by single- and multi-plant
firms.

Full-width view

[TABLE]

## Reference data

The two reference tables that ship with the package are updated with it:

- `tl3_typology`: the OECD regional typology of small (TL3) regions,
  from the OECD territorial correspondence table ([OECD
  2026](#ref-oecd_tl2024)). The package uses its access-to-cities
  typology ([Fadic et al. 2019](#ref-fadic2019)) (large metropolitan,
  metropolitan, near a metropolitan area, near a small or medium city,
  remote) for the urban/rural breakdown, in the TL classification
  declared with `tl_classification`.
- `exchange_rates`: annual average euro exchange rates for the non-euro
  countries (Canada, Denmark, Croatia, Hungary, Romania) ([Eurostat
  2026](#ref-eurostat_exr); [European Central Bank 2023](#ref-ecb_exr)).
  Turnover is converted to national currency before growth is computed,
  so that growth rates do not move with the exchange rate.

| Package version | Regional typology (tl3_typology) | Exchange rates (exchange_rates) |
|----|----|----|
| **0.2.0** (current) | OECD territorial correspondence table TL2024, **version of 20 November 2026**: TL2024 (default) and TL2021 | **2008-2025**: Eurostat `ert_bil_eur_a` (update of 8 July 2026); Croatia: ECB annual averages to 2022, the fixed conversion rate 7.53450 from 2023 (euro adoption) |
| 0.1.0 | OECD TL2021 typology | 2008-2022 |

The OECD revises the typology within a version of the TL classification:
in the version of 20 November 2026, the access-to-cities typology of
non-metropolitan regions in EU countries and of non-EU countries was
still being updated, and Türkiye has no access-to-cities typology.
Between TL2021 and TL2024 the TL3 codes changed in Germany, Finland, the
United Kingdom, Latvia, the Netherlands, Norway and Portugal, and the
typology changed for about 200 regions, so the urban/rural breakdown can
differ from version 0.1.0. Details:
[`?tl3_typology`](https://amannj.github.io/OECDscaleup/reference/tl3_typology.md),
[`?exchange_rates`](https://amannj.github.io/OECDscaleup/reference/exchange_rates.md).

## References

BACH Working Group. 2015. *The Bank for the Accounts of Companies
Harmonized (BACH) Database*. ECB Statistics Paper No. 11. European
Central Bank. <https://www.ecb.europa.eu/pub/pdf/scpsps/ecbsp11.en.pdf>.

ERICA Working Group. 2018. *ERICA Methodological Note*. European
Committee of Central Balance-Sheet Data Offices.
<https://www.eccbso.org/system/files/inline-files/Doc3.4_ERICAWG_ERICA%20methodological%20note_2018_F.pdf>.

European Central Bank. 2023. *Exchange Rates, Croatian Kuna Per Euro,
Annual Averages (EXR.a.HRK.EUR.SP00.a)*. ECB Data Portal.
<https://data.ecb.europa.eu/data/datasets/EXR>.

European Commission. 2023. *Commission Delegated Regulation (EU)
2023/137 of 10 October 2022 Amending Regulation (EC) No 1893/2006 of the
European Parliament and of the Council Establishing the Statistical
Classification of Economic Activities NACE Revision 2*. Official Journal
of the European Union, L 19, 20 January 2023.
<https://eur-lex.europa.eu/eli/reg_del/2023/137/oj>.

Eurostat. 2008. *NACE Rev. 2: Statistical Classification of Economic
Activities in the European Community*. Office for Official Publications
of the European Communities.
<https://ec.europa.eu/eurostat/web/products-manuals-and-guidelines/-/ks-ra-07-015>.

Eurostat. 2021. *Methodological Manual on European Structural Business
Statistics, 2021 Edition*. Publications Office of the European Union.
<https://ec.europa.eu/eurostat/documents/3859598/13985433/KS-GQ-21-016-EN-N.pdf>.

Eurostat. 2022. *European Business Statistics Compilers’ Manual for
International Trade in Goods Statistics, Detailed Data*. Publications
Office of the European Union.
<https://ec.europa.eu/eurostat/web/products-manuals-and-guidelines/-/ks-gq-22-008>.

Eurostat. 2026. *Euro/ECU Exchange Rates, Annual Data (Ert_bil_eur_a),
Update of 8 July 2026*. Eurostat database.
<https://ec.europa.eu/eurostat/databrowser/view/ERT_BIL_EUR_A/default/table?lang=en>.

Fadic, Milenko, José Enrique Garcilazo, Ana Isabel Moreno-Monroy, and
Paolo Veneri. 2019. *Classifying Small (TL3) Regions Based on
Metropolitan Population, Low Density and Remoteness*. OECD Regional
Development Working Papers 2019/06. OECD Publishing.
<https://doi.org/10.1787/b902cc00-en>.

OECD. 2026. *OECD Territorial Correspondence Table TL2024, Version of 20
November 2026*. OECD geographical definitions.
<https://www.oecd.org/en/data/datasets/oecd-geographical-definitions.html>.
