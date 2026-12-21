# Changelog

## cataScience 3.1.0

CRAN release: 2026-12-20

- Follow seven guided café steps, switch to teaching mode or work with
  your own data. Try five interactive AI cases with feedback and
  discussion prompts.

- Preview worksheets and CSV files, retain the last table on parsing
  errors, undo one edit and review joins after key changes. Blank keys
  are treated as missing.

- Fix report metadata and chart ordering in copied code. Keep simulated
  variation fixed until resampling. Provide Simplified Chinese fonts for
  WebR graphics.

- Start with the cat café example in one click. The classroom fills
  empty dataset slots and preserves tables you already loaded.

- Inspect column profiles, IQR screening flags and join audits. Copy R
  code from the cleaning and merge pages, and use chart code examples to
  practise in R.

- Open the AI lessons from the home page and switch between lesson
  material and practice inside the cleaning pages.

## cataScience 3.0.0

CRAN release: 2026-11-23

- Verify individual cells against source records in Missing data or
  Outliers. Original values and the source correction history are
  available throughout the session. Applied joins and charts follow the
  analysis values.
- Compare counts with group percentages and mean weights with individual
  cats. Sort bar categories, export a chart with a finding and
  limitation to HTML, and try four practical AI tasks.
- Use
  [`run_cata()`](https://shanlong-who.github.io/cataScience/reference/run_cata.md)
  for the English and Chinese cat classroom. Scripts using `run_catas()`
  should switch to
  [`run_cata()`](https://shanlong-who.github.io/cataScience/reference/run_cata.md).
- Retired `cata_lao_analysis()`, the Lao HIV example datasets and the
  trainer manual. The two original cat workbooks are unchanged.
- Compare the four joins with two independent two-row tables in Cleaning
  \> Merge \> Methodology.

## cataScience 2.2.0

CRAN release: 2026-11-05

- Added a shared two-cat navbar icon and favicon based on the
  maintainer’s cats, with a larger circular mark for both app launchers.
  The website uses the same cat favicon and retains its original hex
  logo.
- Added `run_catas()` for an extended workshop;
  [`run_cata()`](https://shanlong-who.github.io/cataScience/reference/run_cata.md)
  remains the original entry point. The workflow connects review,
  audited joins, explicit denominators, charts and communication, with
  input snapshots and undo.
- Added reusable import, profile, missingness, key-check, outlier-flag,
  join, proportion and status-summary functions, plus documented
  examples.
- Added
  [`cata_plot()`](https://shanlong-who.github.io/cataScience/reference/cata_plot.md)
  with 11 chart types and
  [`theme_cata()`](https://shanlong-who.github.io/cataScience/reference/theme_cata.md),
  and offline HTML report/dashboard exports. Project exports include
  reproducible R, Quarto and Shiny sources, input snapshots and
  preparation records.
- Added Why data matters, John Snow’s map, a care-cascade lesson and the
  synthetic Lao workshop B/C analysis. Kept AI chart comparison as an
  external classroom exercise.
- Kept the mice cat Easter egg and added multiple imputation, diagnostic
  chains and pooled model estimates using synthetic cats.
- Removed rio. Made VIM optional for kNN; replaced its missingness chart
  with mice. Kept naniar/skimr and the optional DSIR theme.
- Fixed classic outlier removal so source columns beginning with
  `shadow_` are preserved. Added explicit UTF-8 loading for nested app
  scripts.
- Revised quiz explanations to distinguish review flags from errors and
  missingness assumptions from conclusions established by observed data.

## cataScience 2.1.4

CRAN release: 2026-10-06

- Added three vignettes covering installation and launch, a reproducible
  data-quality workflow, and guidance for running a training session.
- Added a pkgdown documentation website, linked from the package
  metadata and README, with a function reference and searchable
  articles.
- Added a package hex logo based on the maintainer’s two cats, displayed
  in the README, website and vignettes.

## cataScience 2.1.3

CRAN release: 2026-08-28

- The markdown lesson pages are now rendered from text instead of from
  the file path.
  [`markdown::mark()`](https://rdrr.io/pkg/markdown/man/mark.html) (\>=
  2.0) rewrites an input *file* in place when it runs under
  `R CMD check`, which made the test suite fail on CRAN’s Debian
  machines where the installed package library is mounted read-only (and
  violated the CRAN policy against writing outside the session temp
  directory). Rendering from text writes nothing; the generated HTML is
  unchanged.

## cataScience 2.1.2

CRAN release: 2026-07-30

- Added a `testthat` test suite covering the app code that `R CMD check`
  cannot reach through the examples: the data-cleaning helpers (outlier
  detection, winsorizing, imputation, file import), the quiz and
  cleaning module servers via
  [`shiny::testServer()`](https://rdrr.io/pkg/shiny/man/testServer.html),
  the question bank, and a smoke test that builds the whole app UI.
- The example of
  [`run_cata()`](https://shanlong-who.github.io/cataScience/reference/run_cata.md)
  now also runs outside an interactive session.
- The outlier boxplot no longer warns about missing values while a
  dataset still has them.

## cataScience 2.1.1

- Images inside the markdown lesson pages now scale to the card width
  instead of being clipped (affected the Background tabs of the
  Visualize, Cleaning, and Import pages).
- The app stylesheet link carries a cache-busting version query so
  browsers pick up styling changes after an update.
- Resized one oversized bundled figure (9000 px wide) to 1800 px.

## cataScience 2.1.0

- First release:
  [`run_cata()`](https://shanlong-who.github.io/cataScience/reference/run_cata.md)
  launches the bundled “A Journey of Data Science” training app.
