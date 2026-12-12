# Run from the package root: Rscript pkgdown/build-shinylive.R [output-directory]
# The CRAN package stays unchanged. Only generated browser copies are adapted.
library(shinylive)
library(fs)
library(jsonlite)

args <- commandArgs(trailingOnly = TRUE)
version <- read.dcf("DESCRIPTION")[1, "Version"]
assets.version <- Sys.getenv("CATASCIENCE_SHINYLIVE_ASSETS", "0.10.16")
output.dir <- if (length(args)) args[1] else file.path("outputs", paste0("shinylive-", version))
stage.dir <- file.path(output.dir, "source")
site.dir <- file.path(output.dir, "site")
dir_create(stage.dir)
dir_create(site.dir)
options(timeout = max(600, getOption("timeout")))
shinylive::assets_ensure(assets.version)

replace_required <- function(text, before, after) {
  if (!grepl(before, text, fixed = TRUE)) stop("Expected source text was not found: ", before)
  gsub(before, after, text, fixed = TRUE)
}

helpers <- setdiff(dir_ls("R", glob = "*.R"),
  file.path("R", c("app-deps.R", "run_cata.R")))

app.dir <- tempfile("classroom-", tmpdir = stage.dir)
dir_create(app.dir)
dir_copy("inst/app", app.dir, overwrite = TRUE)
dir_create(file.path(app.dir, "R", "package"))

# Source the exact release helpers instead of waiting for a CRAN Wasm binary.
# Keep exported project scripts using library(cataScience) for local R users.
for (file in helpers) {
  text <- paste(readLines(file, encoding = "UTF-8", warn = FALSE), collapse = "\n")
  if (basename(file) == "examples.R") {
    text <- replace_required(text, 'system.file(item$file, package = "cataScience")',
      'sub("^app/", "", item$file)')
  }
  if (basename(file) == "communication.R") {
    text <- replace_required(text, 'utils::packageVersion("cataScience")',
      encodeString(version, quote = '"'))
  }
  if (basename(file) == "plots.R") {
    # Avoid pulling optional DSIR and its HTTP/API dependencies into WebR.
    text <- replace_required(text, 'requireNamespace("DSIR", quietly = TRUE)', 'FALSE')
    text <- replace_required(text, 'DSIR::theme_dsi(base_size = base_size)',
      'stop("Install the optional DSIR package in local R to use its theme.", call. = FALSE)')
  }
  writeLines(text, file.path(app.dir, "R", "package", basename(file)), useBytes = TRUE)
}

# Lightweight pure-ggplot2/base-R missingness helpers replace naniar in WebR,
# avoiding heavy transitive Wasm archives (VIM, UpSetR, visdat, sp, laeken).
browser.missing <- c(
  "any_miss <- function(df) anyNA(df)",
  "all_complete <- function(df) !anyNA(df)",
  "n_miss <- function(df) sum(is.na(df))",
  "n_var_miss <- function(df) sum(vapply(df, anyNA, logical(1)))",
  "n_case_miss <- function(df) if (nrow(df)) sum(!stats::complete.cases(df)) else 0L",
  "miss_var_which <- function(df) names(df)[vapply(df, anyNA, logical(1))]",
  "vis_miss <- function(df) {",
  "  mat <- is.na(df)",
  "  pct <- round(100 * colMeans(mat))",
  "  col_labs <- paste0(names(df), ' (', pct, '%)')",
  "  grid <- expand.grid(row = seq_len(nrow(df)), col_idx = seq_len(ncol(df)))",
  "  grid$variable <- factor(col_labs[grid$col_idx], levels = col_labs)",
  "  grid$status <- ifelse(as.vector(mat), cata_label('Missing'), cata_label('Present'))",
  "  vals <- stats::setNames(c('#E2E8F0', '#D55E00'), c(cata_label('Present'), cata_label('Missing')))",
  "  ggplot2::ggplot(grid, ggplot2::aes(x = variable, y = row, fill = status)) +",
  "    ggplot2::geom_tile() +",
  "    ggplot2::scale_y_reverse() +",
  "    ggplot2::scale_fill_manual(values = vals) +",
  "    ggplot2::labs(x = NULL, y = cata_label('Row'), fill = NULL) +",
  "    ggplot2::theme_minimal() +",
  "    ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 35, hjust = 1))",
  "}",
  "gg_miss_var <- function(df) {",
  "  s <- cata_missing(df, 'variable')",
  "  step <- max(1, ceiling(max(s$missing) / 5))",
  "  s$variable <- factor(s$variable, levels = s$variable[order(s$missing)])",
  "  ggplot2::ggplot(s, ggplot2::aes(x = variable, y = missing)) +",
  "    ggplot2::geom_segment(ggplot2::aes(xend = variable, y = 0, yend = missing), color = '#94A3B8', linewidth = 0.8) +",
  "    ggplot2::geom_point(color = '#0072B2', size = 2.8) +",
  "    ggplot2::scale_y_continuous(breaks = scales::breaks_width(step),",
  "      labels = scales::label_number(accuracy = 1)) +",
  "    ggplot2::coord_flip() +",
  "    ggplot2::labs(x = NULL, y = cata_label('Missing values')) +",
  "    ggplot2::theme_minimal()",
  "}",
  "gg_miss_case <- function(df) {",
  "  s <- cata_missing(df, 'record')",
  "  step <- max(1, ceiling(max(s$missing) / 5))",
  "  ggplot2::ggplot(s, ggplot2::aes(x = row, y = missing)) +",
  "    ggplot2::geom_col(fill = '#0072B2', width = 0.8) +",
  "    ggplot2::scale_y_continuous(breaks = scales::breaks_width(step),",
  "      labels = scales::label_number(accuracy = 1)) +",
  "    ggplot2::labs(x = cata_label('Row'), y = cata_label('Missing values')) +",
  "    ggplot2::theme_minimal()",
  "}"
)
writeLines(browser.missing, file.path(app.dir, "R", "package", "browser-missing.R"), useBytes = TRUE)
file_copy("pkgdown/shinylive-launcher/browser-report.R",
          file.path(app.dir, "R", "package", "browser-report.R"))

for (file in dir_ls(file.path(app.dir, "R"), glob = "*.R")) {
  text <- paste(readLines(file, encoding = "UTF-8", warn = FALSE), collapse = "\n")
  text <- gsub("cataScience::", "", text, fixed = TRUE)
  if (basename(file) == "app-load.R") {
    text <- replace_required(text, "library(naniar)\n", "")
  }
  if (basename(file) == "server-visualization.R") {
    # A static site cannot serve a session download URL in every browser.
    text <- replace_required(text,
      'downloadButton("classroom_html", cata_label("Download one-page HTML report"))',
      'browser_report_link(report_plot(), input$chart_finding, input$chart_limitation, input$vis_dataset)')
  }
  if (basename(file) == "app-function.R") {
    text <- replace_required(text,
      'requireNamespace("cataScience", quietly = TRUE) &&\n      "cata_read" %in% getNamespaceExports("cataScience")',
      'exists("cata_read", mode = "function")')
    text <- replace_required(text, 'requireNamespace("cataScience", quietly = TRUE)', 'FALSE')
  }
  if (basename(file) == "mod-cleaning.R") {
    # VIM imports xgboost, whose shared-memory Wasm binary cannot load in
    # this runtime. A failed load also corrupts subsequent DLL loading.
    text <- replace_required(text, 'requireNamespace("VIM", quietly = TRUE)', 'FALSE')
    text <- replace_required(text, 'VIM::kNN(data_rv(), missing_variable(), imp_var = FALSE)',
      'stop("kNN imputation is available in the R app.")')
    text <- replace_required(text, 'The optional VIM package is needed for kNN imputation.',
      'kNN imputation is available in the R app.')
    text <- replace_required(text, '          checkboxGroupInput(\n            ns("missing_variable"),',
      paste('          helpText("kNN imputation is available in the R app."),',
        '          checkboxGroupInput(\n            ns("missing_variable"),', sep = "\n"))
  }
  writeLines(text, file, useBytes = TRUE)
}

bootstrap <- c(
  'for (file in list.files("R/package", pattern = "[.]R$", full.names = TRUE)) {',
  '  source(file, local = TRUE, encoding = "UTF-8")',
  '}'
)
app <- readLines("inst/app/app.R", encoding = "UTF-8")
extra <- c(
  '# Load Plotly with the initial UI so simultaneous widgets can render safely.',
  'plotly.widget <- plotly::plot_ly(x = 0, y = 0, type = "scatter", mode = "markers")',
  'plotly.deps <- htmltools::findDependencies(htmltools::as.tags(plotly.widget))',
  'ui <- htmltools::attachDependencies(ui, Filter(function(dep) dep$name == "plotly-main",',
  '  plotly.deps), append = TRUE)',
  'ui <- htmltools::tagAppendChild(ui, shiny::tags$footer(class = "browser-edition",',
  sprintf('  shiny::tags$small("cataScience %s | ", shiny::tags$span("Runs in your browser"), " | "),', version),
  '  shiny::tags$a("User guide", id = "cata-browser-guide", href = "https://shanlong-who.github.io/cataScience/",',
  '    `data-en-href` = "https://shanlong-who.github.io/cataScience/",',
  '    `data-zh-href` = "https://shanlong-who.github.io/cataScience/zh/", target = "_blank")))'
)
app <- append(app, extra, after = length(app) - 1L)
writeLines(c(bootstrap, app), file.path(app.dir, "app.R"), useBytes = TRUE)
cat("\nPrepared classroom from cataScience", version, "\n")

# Reuse an existing tested WebR package set for repeat builds of this classroom.
cache <- Sys.getenv("CATASCIENCE_WASM_CACHE", "")
if (nzchar(cache)) {
  prior <- read_json(file.path(cache, "build-info.json"))
  stopifnot(identical(prior$assets, assets.version),
            identical(prior$shinylive, as.character(packageVersion("shinylive"))))
  packages <- "shinylive/webr/packages"
  checks <- read_json(file.path(cache, "launch-manifest.json"), simplifyVector = TRUE)$files
  checks <- checks[startsWith(checks$path, paste0(packages, "/")), ]
  stopifnot(nrow(checks) > 0, all(file.info(file.path(cache, checks$path))$size == checks$bytes))
  dir_create(file.path(site.dir, "shinylive/webr"))
  dir_create(unique(dirname(file.path(site.dir, checks$path))))
  file_copy(file.path(cache, checks$path), file.path(site.dir, checks$path))
}
shinylive::export(app.dir, site.dir,
  subdir = "",
  assets_version = assets.version,
  wasm_packages = !nzchar(cache), quiet = FALSE,
  template_params = list(
    title = "cataScience",
    include_in_head = '<link rel="icon" type="image/png" href="https://shanlong-who.github.io/cata/favicon-96x96.png">'
  ))

file_copy("pkgdown/favicon/favicon-96x96.png", file.path(site.dir, "favicon-96x96.png"), overwrite = TRUE)
file_copy("pkgdown/favicon/favicon.ico", file.path(site.dir, "favicon.ico"), overwrite = TRUE)
file_create(file.path(site.dir, ".nojekyll"))
# webR renders static charts and reports through fontconfig in its virtual filesystem.
# Include the upstream license alongside the unmodified Simplified Chinese font.
font.dir <- file.path(site.dir, "shinylive/webr/vfs/usr/share/fonts")
font.base <- "https://raw.githubusercontent.com/notofonts/noto-cjk/f8d157532fbfaeda587e826d4cd5b21a49186f7c/Sans/"
font.files <- c("NotoSansSC-Regular.otf" = "SubsetOTF/SC/NotoSansSC-Regular.otf",
                "NotoSansSC-LICENSE.txt" = "LICENSE")
hashes <- c("b189a3afc31942fe81931222172cf48b", "55719faa0112708e946b820b24b14097")
for (i in seq_along(font.files)) {
  target <- file.path(font.dir, names(font.files)[i])
  cached <- file.path("outputs", names(font.files)[i])
  if (file.exists(cached) && tools::md5sum(cached) == hashes[i]) {
    file_copy(cached, target, overwrite = TRUE)
  } else {
    download.file(paste0(font.base, font.files[i]), target, mode = "wb")
  }
  stopifnot(tools::md5sum(target) == hashes[i])
}
runtime <- file.path(site.dir, "shinylive/webr/R.js")
js <- readLines(runtime, warn = FALSE, encoding = "UTF-8")
regular <- grep("^loadFile.*NotoSans-Regular.ttf", js, value = TRUE)
stopifnot(length(regular) == 1L)
# The default /usr/share/fonts directory has a prebuilt cache. Use the
# separate user font directory already scanned by the WebR fontconfig.
chinese <- gsub("NotoSans-Regular.ttf", "NotoSansSC-Regular.otf", regular, fixed = TRUE)
chinese <- sub("'/usr/share/fonts'", "'/home/web_user/fonts'", chinese, fixed = TRUE)
js <- append(js, chinese, after = match(regular, js))
writeLines(js, runtime, useBytes = TRUE)
source("pkgdown/build-launcher.R", local = TRUE)
write_cata_launcher(site.dir)
write_json(list(package = "cataScience", version = version,
  source_commit = system2("git", c("rev-parse", "HEAD"), stdout = TRUE),
  shinylive = as.character(packageVersion("shinylive")),
  assets = assets.version,
  app = "./", legacy_redirect = "classic/"),
  file.path(site.dir, "build-info.json"), auto_unbox = TRUE, pretty = TRUE)
cat("\nBrowser site:", normalizePath(site.dir, winslash = "/"), "\n")
