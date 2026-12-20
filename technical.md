# cataScience

Learn data science in a cat café. Check measurements, join two tables
and explain what a chart can and cannot tell you.

**[Open in English](https://shanlong-who.github.io/cata/?lang=en)** ·
**[简体中文](https://shanlong-who.github.io/cata/?lang=zh)** · [Getting
started](https://shanlong-who.github.io/cataScience/articles/cataScience.html)
· [Data quality
guide](https://shanlong-who.github.io/cataScience/articles/data-quality-workflow.html)

The online classroom runs R in your browser. Allow time for Shinylive to
download R and the packages on your first visit.

![The classroom home page introduces two cat workbooks and offers a
guided lesson, personal data and teaching
mode.](reference/figures/readme-cafe-start.png)

The classroom home page introduces two cat workbooks and offers a guided
lesson, personal data and teaching mode.

## Can two groups have the same count and different percentages?

Choose **Start the guided café lesson** in the browser or the GitHub
build. One workbook records measurements and the other describes each
cat’s personality.

1.  **Check the records.** Inspect missing values and outliers. Compare
    Stanley’s weight and Trevor’s length with the café register before
    deciding what to correct. Flagging a value leaves it unchanged.
2.  **Match the cats.** In **Cleaning → Merge**, choose `id` for both
    keys and preview the left join. Expect 31 rows on each side, 31
    matched left rows and zero unmatched rows on either side. Check the
    key counts before applying the merge.
3.  **Compare the charts.** In **Visualize**, choose **Merged → Compare
    charts** and look at counts alongside within-group percentages. Use
    cats with known neuter status as the denominator in each group.
4.  **Write a report.** Add one finding and one limitation, then export
    the one-page HTML report.

![The merged table has 31 matches. The Playful and Aggressive groups
have equal blue counts but unequal within-group
percentages.](reference/figures/readme-cafe-cmp.png)

The merged table has 31 matches. The Playful and Aggressive groups have
equal blue counts but unequal within-group percentages.

**One finding** — Four of the 11 Playful cats were neutered (36%). Four
of the seven Aggressive cats were neutered (57%). Both groups have four
neutered cats.

**One limitation** — These cats come from one classroom dataset. The
chart cannot establish whether personality affects neutering.

See the join audit and an exported report

![The join preview shows 31 matched left rows, 31 output rows and no
unmatched IDs on either side.](reference/figures/readme-cafe-audit.png)

The join preview shows 31 matched left rows, 31 output rows and no
unmatched IDs on either side.

![One-page HTML report with the count and percentage charts, a finding
and a limitation.](reference/figures/readme-cafe-report.png)

One-page HTML report with the count and percentage charts, a finding and
a limitation.

## Choose a classroom

| Route | What to try |
|----|----|
| [CRAN (recommended)](https://cran.r-project.org/package=cataScience) | Use the stable release to load examples through **Import**, check individual cells, compare charts and export a report. |
| Browser or GitHub main | Follow seven guided steps, select **Use my data**, or choose **Teach a class**. In five interactive AI cases, vote before revealing fixed feedback. No model account is required. |
| Teaching a join | **Cleaning → Merge → Methodology** uses two separate two-row tables to explain four joins. Return to **Practise** for the 31 cats. |

The classroom was developed for WHO data trainings and can also be used
for self-study. Live demonstrations with an external AI assistant
require internet access. See the [version
history](https://github.com/shanlong-who/cataScience/blob/main/NEWS.md).

## Run locally

Choose one option. For most users, we recommend the stable release from
**CRAN**.

``` r

install.packages("cataScience")
```

For the latest development version, including the guided lesson shown
above, install from **GitHub** instead.

``` r

if (!requireNamespace("remotes", quietly = TRUE)) install.packages("remotes")
remotes::install_github("shanlong-who/cataScience@main", upgrade = "never")
```

After either installation, start a fresh R session.

``` r

library(cataScience)
run_cata()
```

Use `run_cata(language = "zh")` to start in Simplified Chinese or switch
in the navigation bar. Stop the local app with RStudio’s Stop button.
For kNN imputation, install the optional `VIM` package and use local R.
The `mice` lesson covers predictive mean matching, diagnostics and
pooling.

## Reusable functions

Check the same join in R without starting Shiny.

``` r

library(cataScience)

measurements <- cata_example("cats")
personalities <- cata_example("cats2")
cata_missing(measurements)
cata_check_keys(measurements, "id")
joined <- cata_join(measurements, personalities, by = "id")
joined$audit
```

Other helpers include
[`cata_read()`](https://shanlong-who.github.io/cataScience/reference/cata_read.md),
[`cata_flag_outliers()`](https://shanlong-who.github.io/cataScience/reference/cata_flag_outliers.md),
[`cata_proportion()`](https://shanlong-who.github.io/cataScience/reference/cata_proportion.md),
[`cata_count_status()`](https://shanlong-who.github.io/cataScience/reference/cata_count_status.md),
[`cata_mice_demo()`](https://shanlong-who.github.io/cataScience/reference/cata_mice_demo.md),
[`theme_cata()`](https://shanlong-who.github.io/cataScience/reference/theme_cata.md)
and
[`cata_export()`](https://shanlong-who.github.io/cataScience/reference/cata_export.md).
Use `?function_name` for arguments and worked examples. Flagging a value
does not delete or replace it.

## What is inside

| Module | Content |
|----|----|
| Import | Upload Excel/CSV files, or use the bundled example data |
| Cleaning | Missing data (MCAR/MAR/MNAR, imputation), outliers, text, merging |
| Visualize | Seven chart types, category sorting, two cat-chart comparisons and a one-page HTML report |
| Statistics | Describing data, normal distribution, t-test, regression |
| AI | Prompting levels, four practical AI tasks, AI-assisted analysis, a methods case study and AI safety |
| Quiz | 27 questions with per-session topic filters |

## Development and support

Reusable functions live in `R/`. The app and lessons live in
`inst/app/`. From a source checkout, use
[`pkgload::load_all()`](https://pkgload.r-lib.org/reference/load_all.html)
and
[`run_cata()`](https://shanlong-who.github.io/cataScience/reference/run_cata.md).
Run `devtools::test()` and `devtools::check()` before a release.

Use `citation("cataScience")` to cite the package. [Report an
issue](https://github.com/shanlong-who/cataScience/issues) or contact
Shanlong Ding at <dings@who.int>.
