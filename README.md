# OECDscaleup <img src="man/figures/logo.svg" align="right" height="139" alt="OECDscaleup logo" />

<!-- badges: start -->
<!-- badges: end -->

<div class="callout-note">

OECDscaleup is under active development, so functions and outputs may still
change between versions. Please report problems and suggestions as an
[issue on GitHub](https://github.com/amannj/OECDscaleup/issues) or to
scaleup@oecd.org. Use synthetic data in a report (for example from
`example_scaleup_data()`), never confidential firm data.

</div>

OECDscaleup computes indicators on high-growth firms ("scalers")[^scalers]
from national firm-level microdata, for the OECD Scale Up project. It is
part of the OECD's work to understand SMEs and their potential to scale up:
see [Helping SMEs scale up](https://www.oecd.org/en/about/programmes/helping-smes-scale-up.html).
It builds on previous OECD routines written in Stata.

The firm-level data never leave the national statistical institute that
holds them: the package produces aggregate tables, with the statistics
needed to check them for confidentiality before they are shared. It covers:

* **the baseline**: we identify scalers from a predefined set of core
  indicators, which can be extended, and describe who the scalers are, how
  they grow before and after scaling, how much they contribute to job and
  turnover creation, and which firm characteristics predict scaling. Its
  input data are described in
  [Baseline input data](https://amannj.github.io/OECDscaleup/articles/input-data.html);
* **the high-growth scalers**: the fastest-growing scalers, and scalers
  that grow into mid-caps;
* **the trade extension** (optional): exporters, importers and exporting
  scalers, from firm-level trade in goods
  ([Trade input data](https://amannj.github.io/OECDscaleup/articles/input-trade-data.html)).

<img src="man/figures/workflow.svg" alt="The OECDscaleup workflow: input data and configuration, input checks, the indicator panel, then the baseline tables, the high-growth scalers and the optional trade extension, and finally the output tables with their confidentiality statistics." width="100%"/>

[^scalers]: A scaler is a firm with at least 10 employees whose employment
    (or turnover) grew by more than 20 % a year on average over three years,
    the OECD-Eurostat definition of a high-growth enterprise. The package
    also computes the variants with 10 % growth and for micro firms.

## Installation

The package is not on CRAN. Install it from GitHub with `devtools`:

```r
# install.packages("devtools")
devtools::install_github("amannj/OECDscaleup", build_vignettes = TRUE)
```

## Vignette overview

* [Get started](https://amannj.github.io/OECDscaleup/articles/OECDscaleup.html):
  the complete workflow, step by step, with the function of each step, run
  on simulated data.
* [Baseline input data](https://amannj.github.io/OECDscaleup/articles/input-data.html)
  and [Trade input data](https://amannj.github.io/OECDscaleup/articles/input-trade-data.html):
  every input variable, how it is defined and what the package does with it.
* [Output tables](https://amannj.github.io/OECDscaleup/articles/output-tables.html):
  every output table, its columns and the codes they use.
* [Reference](https://amannj.github.io/OECDscaleup/reference/index.html):
  the help page of every function, with all its arguments, and of the
  datasets that ship with the package.
* [News](https://amannj.github.io/OECDscaleup/news/index.html): what changed
  from one version of the package to the next.

## Versions

* The default branch `ScalerAnalysis` holds the current version, 0.2.0,
  described here.
* The branch `Stata-to-R` holds version 0.1.0, the first translation of the
  OECD routines to R.

## Acknowledgements

OECDscaleup is the result of a long-term joint effort. We thank the earlier
OECD Scale Up team around Carlo Menon, and all official bodies, including
national statistical offices, ministries and central banks, as well as all
academic partners involved in the current and all previous stages of the
project.
