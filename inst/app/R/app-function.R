# Print a short missing-data summary.
has_missing <- function(df) {
  if (is.null(df) || !is.data.frame(df)) {
    cat(cata_label("No dataset is available."))
    return(invisible(NULL))
  }
  if (any_miss(df)) {
    if (identical(cata_session_language(), "zh")) {
      cat(sprintf(cata_label("Missing values: %d cells, %d variables, %d incomplete rows."),
        n_miss(df), n_var_miss(df), n_case_miss(df)))
      return(invisible(NULL))
    }
    cat(
      "There is still missing data...\n",
      n_miss(df), " values with missing,\n",
      n_var_miss(df), " variables with missing,\n",
      n_case_miss(df), " row incomplete."
    )
  } else if (ncol(df) == 1L) {
    cat(cata_label("No missing values"))
  } else {
    # Keep mice's complete-data cat as part of the original app's character.
    # head() avoids printing artificial NA lines if the message changes.
    cat(utils::head(capture.output(mice::md.pattern(df, plot = FALSE)), 6), sep = "\n")
  }
}

# Identify non-outlier values in a numeric vector using the IQR rule.
recognize_outlier <- function(vec, k = 1.5) {
  if (!is.numeric(vec)) {
    return(rep(TRUE, length(vec)))
  }
  if (all(is.na(vec))) {
    return(rep(TRUE, length(vec)))
  }
  q1 <- quantile(vec, .25, na.rm = TRUE)
  q3 <- quantile(vec, .75, na.rm = TRUE)
  iqr <- q3 - q1
  lower <- q1 - k * iqr
  upper <- q3 + k * iqr
  replace_na(between(vec, lower, upper), TRUE)
}

# Winsorize a numeric vector using the IQR rule. NA values are left as NA.
winsorize <- function(vec, k = 1.5) {
  if (!is.numeric(vec)) {
    return(vec)
  }
  if (all(is.na(vec))) {
    return(vec)
  }
  q1 <- quantile(vec, .25, na.rm = TRUE)
  q3 <- quantile(vec, .75, na.rm = TRUE)
  iqr <- q3 - q1
  lower <- q1 - k * iqr
  upper <- q3 + k * iqr
  vec[!is.na(vec) & vec > upper] <- upper
  vec[!is.na(vec) & vec < lower] <- lower
  return(vec)
}

# Return numeric variables with at least one IQR outlier.
recognize_outlier_variable <- function(df, k = 1.5) {
  if (is.null(df) || !is.data.frame(df) || ncol(df) == 0) {
    return(character(0))
  }
  df_num <- df %>%
    select(where(is.numeric))
  if (ncol(df_num) == 0) {
    return(character(0))
  }
  df_num %>%
    mutate(across(everything(), ~ recognize_outlier(.x, k))) %>%
    select(where(~ any(!.x, na.rm = TRUE))) %>%
    names()
}

impute_mean_vars <- function(df, vars) {
  vars <- intersect(vars, names(df))
  if (length(vars) == 0) {
    return(df)
  }
  df %>%
    mutate(across(
      all_of(vars),
      ~ if (is.numeric(.x) && any(!is.na(.x))) {
        replace_na(as.double(.x), mean(.x, na.rm = TRUE))
      } else {
        .x
      }
    ))
}

impute_median_vars <- function(df, vars) {
  vars <- intersect(vars, names(df))
  if (length(vars) == 0) {
    return(df)
  }
  df %>%
    mutate(across(
      all_of(vars),
      ~ if (is.numeric(.x) && any(!is.na(.x))) {
        replace_na(as.double(.x), median(.x, na.rm = TRUE))
      } else {
        .x
      }
    ))
}

# Test whether a data frame has any IQR outliers.
any_outlier <- function(df, k = 1.5) {
  if (is.null(df) || !is.data.frame(df) || ncol(df) == 0) {
    return(FALSE)
  }
  length(recognize_outlier_variable(df, k)) != 0
}

# Shared datatable settings. Must be rendered with renderDT(server = FALSE):
# with server-side processing the export buttons only receive the visible page,
# not the full dataset.
catatable <- function(df) {
  req(!is.null(df))
  datatable(
    df,
    rownames = FALSE,
    extensions = "Buttons",
    options = list(
      dom = "Bfrtip",
      pageLength = 10,
      scrollX = TRUE,
      language = if (identical(cata_session_language(), "zh")) list(
        search = "搜索：", info = "显示第 _START_ 至 _END_ 条，共 _TOTAL_ 条", infoEmpty = "没有记录",
        infoFiltered = "（从 _MAX_ 条记录中筛选）", emptyTable = "表中没有数据", zeroRecords = "没有匹配记录",
        lengthMenu = "每页显示 _MENU_ 条", paginate = list(previous = "上一页", `next` = "下一页"),
        buttons = list(copy = "复制", print = "打印")) else list(),
      buttons = c("copy", "csv", "excel", "print")
    )
  )
}

# Import an uploaded or bundled file, stopping with a readable message when
# the file cannot be used. Callers wrap this in tryCatch + showNotification.
safe_import_data <- function(path, original_name = path, sheet = 1, na = c("", "NA")) {
  if (is.null(path) || !file.exists(path)) {
    stop("Please upload a valid file.", call. = FALSE)
  }
  format <- tolower(tools::file_ext(original_name))
  if (requireNamespace("cataScience", quietly = TRUE) &&
      "cata_read" %in% getNamespaceExports("cataScience")) {
    return(cataScience::cata_read(path, format = format, sheet = sheet, na = na))
  }
  # A small reader fallback keeps the classic app usable as a standalone
  # directory, including existing shinylive deployments without this package.
  df <- switch(format,
    csv = readr::read_csv(path, na = na, show_col_types = FALSE, progress = FALSE,
                          name_repair = "check_unique"),
    xls = readxl::read_xls(path, sheet = sheet, na = na, .name_repair = "check_unique"),
    xlsx = readxl::read_xlsx(path, sheet = sheet, na = na, .name_repair = "check_unique"),
    stop("Please choose a CSV, XLS, or XLSX file.", call. = FALSE)
  )
  if (!is.data.frame(df)) {
    stop("The uploaded file could not be read as a table.", call. = FALSE)
  }
  if (ncol(df) == 0) {
    stop("The uploaded file has no columns.", call. = FALSE)
  }
  if (format == "csv") df else as_tibble(df)
}

# Plot theme used in the training app.
theme_cat <- function() {
  theme(
    panel.border = element_rect(color = "grey30"),
    strip.background = element_rect(color = "grey30", fill = "#E6F2F8")
  )
}

# Discrete fill/colour scales matching the app theme (Okabe-Ito, black
# dropped). The palette recycles beyond 8 levels so trainee-uploaded data with
# many categories never crashes a plot.
okabe_ito <- unname(palette.colors(9, palette = "Okabe-Ito"))[-1]

palette_cat <- function() {
  pal <- function(n) rep_len(okabe_ito, n)
  list(
    discrete_scale("fill", palette = pal, na.value = "grey70"),
    discrete_scale("colour", palette = pal, na.value = "grey70")
  )
}

# Trim the plotly toolbar: keep zoom/pan/reset/download, drop the logo and the
# selection tools trainees do not need.
plotly_tidy_toolbar <- function(w) {
  config(
    w,
    displaylogo = FALSE,
    modeBarButtonsToRemove = c(
      "lasso2d", "select2d", "zoomIn2d", "zoomOut2d", "autoScale2d",
      "hoverClosestCartesian", "hoverCompareCartesian", "toggleSpikelines"
    )
  )
}

# ggplotly with the shared toolbar settings.
cata_plotly <- function(p, ...) {
  plotly_tidy_toolbar(ggplotly(p, ...))
}

# Constrain page content on wide screens (see .page-wrap in custom.css).
page_wrap <- function(...) {
  div(class = "page-wrap", ...)
}

# Static image helper: serves files placed under www/picture.
app_img <- function(file, alt = "", class = "img-content", style = NULL) {
  tags$img(src = file.path("picture", file), alt = alt, class = class, style = style)
}

# Markdown include shortcut for content pages. The md-page class constrains
# images to the card width (see custom.css) — markdown-rendered <img> tags
# carry no CSS class, and cards clip overflow.
# Render from text, not from the file path: given a path, markdown::mark()
# (>= 2.0) rewrites the source file in place when it runs under R CMD check,
# and the installed package library may be read-only (CRAN mounts it so).
# Given text it renders the same HTML without writing anything; mark() is
# run from markdown/ so relative image references still resolve (and embed)
# exactly as they do for file input.
md_page <- function(file) {
  path <- file.path("markdown", file)
  lines <- readLines(path, encoding = "UTF-8", warn = FALSE)
  owd <- setwd(dirname(path))
  html <- tryCatch(markdown::mark(text = lines, output = NULL), finally = setwd(owd))
  Encoding(html) <- "UTF-8"
  # Wrap opening "Training lab guide" section (up to the first <hr>) in a styled callout box.
  if (grepl("^\\s*<h2[^>]*>\\s*Training lab guide\\s*</h2>", html) && grepl("<hr\\s*/?>", html)) {
    html <- sub("^\\s*(<h2[^>]*>\\s*Training lab guide\\s*</h2>.*?)(<hr\\s*/?>)",
                '<div class="lab-guide-callout">\\1</div>', html)
  }
  div(class = "p-2 md-page", HTML(html))
}

# Compact HTML table for small teaching examples (statistics pages).
teach_table <- function(df) {
  tags$table(
    class = "table table-striped table-sm-tight w-auto",
    tags$thead(tags$tr(lapply(names(df), tags$th))),
    tags$tbody(
      lapply(seq_len(nrow(df)), function(i) {
        tags$tr(lapply(df[i, ], function(x) tags$td(format(x))))
      })
    )
  )
}

# Copy-to-clipboard button for a <pre>/<div> element holding text content.
copy_button <- function(target_id, label = "Copy") {
  tags$button(
    type = "button",
    class = "btn btn-sm btn-outline-primary mb-2",
    onclick = sprintf(
      paste0(
        "const btn = this; const prev = btn.dataset.origLabel || btn.textContent; btn.dataset.origLabel = prev; ",
        "const copied = document.documentElement.lang === 'zh-CN' ? '已复制！' : 'Copied!'; ",
        "const el = document.getElementById('%s'); if (!el || !navigator.clipboard) return; ",
        "navigator.clipboard.writeText(el.innerText).then(() => { btn.textContent = copied; setTimeout(() => { btn.textContent = btn.dataset.origLabel || prev; }, 1500); }).catch(() => {});"
      ),
      target_id
    ),
    label
  )
}

# Collapsible R code preview drawer so trainees can connect UI actions to R code.
code_preview_drawer <- function(output_id, copy_id = paste0(output_id, "_copy"),
                                label = "Show R code for this step") {
  tags$details(
    class = "code-drawer mt-3",
    tags$summary(
      icon("code"),
      tags$span(label)
    ),
    div(
      class = "pt-2",
      copy_button(copy_id),
      div(id = copy_id, class = "prompt-block", verbatimTextOutput(output_id, placeholder = FALSE))
    )
  )
}

# Package-backed data profile with standalone fallback.
app_data_profile <- function(df) {
  if (exists("cata_profile", mode = "function")) {
    return(cata_profile(df))
  }
  if (requireNamespace("cataScience", quietly = TRUE) &&
      "cata_profile" %in% getNamespaceExports("cataScience")) {
    return(cataScience::cata_profile(df))
  }
  tibble::tibble(
    variable = names(df),
    type = vapply(df, function(x) paste(class(x), collapse = "/"), character(1)),
    records = nrow(df),
    observed = vapply(df, function(x) sum(!is.na(x)), integer(1)),
    missing = vapply(df, function(x) sum(is.na(x)), integer(1)),
    missing_pct = if (nrow(df)) vapply(df, function(x) 100 * mean(is.na(x)), numeric(1)) else NA_real_,
    distinct = vapply(df, function(x) length(unique(x[!is.na(x)])), integer(1)),
    minimum = vapply(df, function(x) if (is.numeric(x) && any(is.finite(x))) min(x, na.rm = TRUE) else NA_real_, numeric(1)),
    median = vapply(df, function(x) if (is.numeric(x) && any(is.finite(x))) stats::median(x, na.rm = TRUE) else NA_real_, numeric(1)),
    maximum = vapply(df, function(x) if (is.numeric(x) && any(is.finite(x))) max(x, na.rm = TRUE) else NA_real_, numeric(1))
  )
}

# Package-backed outlier flag summary across numeric columns.
app_outlier_flags <- function(df, k = 1.5) {
  if (is.null(df) || !is.data.frame(df) || nrow(df) == 0) return(tibble::tibble())
  num_cols <- names(dplyr::select(df, where(is.numeric)))
  if (!length(num_cols)) return(tibble::tibble())
  flag_fn <- if (exists("cata_flag_outliers", mode = "function")) {
    cata_flag_outliers
  } else if (requireNamespace("cataScience", quietly = TRUE) &&
             "cata_flag_outliers" %in% getNamespaceExports("cataScience")) {
    cataScience::cata_flag_outliers
  } else {
    NULL
  }
  id_cols <- intersect(c("id", "ID", "name"), names(df))
  rows <- lapply(num_cols, function(col) {
    res <- if (!is.null(flag_fn)) {
      flag_fn(df[[col]], k = k)
    } else {
      keep <- recognize_outlier(df[[col]], k = k)
      q <- stats::quantile(df[[col]], c(.25, .75), na.rm = TRUE, names = FALSE)
      b <- q + c(-1, 1) * k * diff(q)
      tibble::tibble(row = seq_len(nrow(df)), value = df[[col]], lower = b[1], upper = b[2], flag = !keep)
    }
    flagged <- res[which(res$flag), , drop = FALSE]
    if (!nrow(flagged)) return(NULL)
    rec_label <- paste0("#", flagged$row)
    for (ic in id_cols) {
      rec_label <- paste(rec_label, df[[ic]][flagged$row], sep = " · ")
    }
    tibble::tibble(
      Record = rec_label,
      Variable = col,
      Value = round(flagged$value, 3),
      `IQR bounds` = sprintf("[%.2f, %.2f]", flagged$lower, flagged$upper)
    )
  })
  dplyr::bind_rows(rows)
}

# Package-backed audited join with standalone fallback.
app_audited_join <- function(x, y, by, method = "left_join") {
  type <- sub("_join$", "", method)
  if (exists("cata_join", mode = "function")) {
    return(cata_join(x, y, by = by, type = type, relationship = "many-to-many", na_matches = "never"))
  }
  if (requireNamespace("cataScience", quietly = TRUE) &&
      "cata_join" %in% getNamespaceExports("cataScience")) {
    return(cataScience::cata_join(x, y, by = by, type = type, relationship = "many-to-many", na_matches = "never"))
  }
  for (key in names(by)) if (is.character(x[[key]])) x[[key]][trimws(x[[key]]) %in% ""] <- NA
  for (key in by) if (is.character(y[[key]])) y[[key]][trimws(y[[key]]) %in% ""] <- NA
  fn <- switch(type, left = dplyr::left_join, right = dplyr::right_join,
               inner = dplyr::inner_join, full = dplyr::full_join)
  joined <- fn(x, y, by = by, relationship = "many-to-many", na_matches = "never")
  unmatched_x <- dplyr::anti_join(x, y, by = by, na_matches = "never")
  unmatched_y <- dplyr::anti_join(y, x, by = stats::setNames(names(by), unname(by)), na_matches = "never")
  list(
    data = joined,
    audit = tibble::tibble(
      left_rows = nrow(x), right_rows = nrow(y), result_rows = nrow(joined),
      matched_left_rows = nrow(x) - nrow(unmatched_x),
      unmatched_left_rows = nrow(unmatched_x), unmatched_right_rows = nrow(unmatched_y),
      row_change = nrow(joined) - nrow(x)
    ),
    left_keys = list(summary = tibble::tibble(missing_key_rows = 0L, repeated_key_rows = 0L)),
    right_keys = list(summary = tibble::tibble(missing_key_rows = 0L, repeated_key_rows = 0L))
  )
}
