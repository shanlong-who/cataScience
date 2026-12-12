allowed_join_fns <- list(
  left_join = dplyr::left_join,
  right_join = dplyr::right_join,
  inner_join = dplyr::inner_join,
  full_join = dplyr::full_join
)

current_import_versions <- function() {
  if (exists("import1", mode = "function") && exists("import2", mode = "function")) {
    c(import1(), import2())
  } else {
    c(0L, 0L)
  }
}

by_vec <- reactive({
  req(df1(), df2())
  req(input$key1, input$key2)
  validate(
    need(length(input$key1) == length(input$key2), cata_label("Please select matching join keys.")),
    need(all(input$key1 %in% names(df1())), cata_label("Dataset 1 join keys are not valid.")),
    need(all(input$key2 %in% names(df2())), cata_label("Dataset 2 join keys are not valid."))
  )
  setNames(input$key2, input$key1)
})

build_join_spec <- function() {
  req(input$join)
  validate(need(input$join %in% names(allowed_join_fns), cata_label("Please select a valid join method.")))
  keys <- by_vec()
  list(method = input$join, keys = keys, imports = current_import_versions(),
       left = as.list(df1()[names(keys)]), right = as.list(df2()[unname(keys)]))
}

keys_current <- function(spec) {
  identical(spec$imports, current_import_versions()) &&
    identical(spec$left, as.list(df1()[names(spec$keys)])) &&
    identical(spec$right, as.list(df2()[unname(spec$keys)]))
}

join.preview <- reactiveVal(NULL)
observeEvent(input$action_merge, {
  if (is.null(df1()) || is.null(df2())) {
    showNotification(cata_label("Please load both Dataset 1 and Dataset 2 before merging."), type = "warning")
    return()
  }
  if (length(input$key1) == 0 || length(input$key2) == 0 || length(input$key1) != length(input$key2)) {
    showNotification(cata_label("Please select matching join keys for both datasets."), type = "warning")
    return()
  }
  join.preview(build_join_spec())
})

# Freeze the chosen keys and method, while following edits to either table.
audited_join <- function(spec) {
  validate(need(identical(spec$imports, current_import_versions()),
    cata_label("A table was reloaded. Preview and apply the join again.")))
  tryCatch(
    {
      app_audited_join(df1(), df2(), by = spec$keys, method = spec$method)
    },
    error = function(e) {
      validate(need(FALSE, paste("Error during join:", conditionMessage(e))))
    }
  )
}

joined_data <- function(spec) {
  result <- audited_join(spec)
  validate(need(keys_current(spec), cata_label("Keys changed. Preview and apply the join again.")))
  result$data
}

preview_result <- reactive({
  req(join.preview())
  audited_join(join.preview())
})

df_merged <- reactive(preview_result()$data)

output$merge_audit_ui <- renderUI({
  res <- preview_result()
  a <- res$audit
  lk <- res$left_keys$summary
  rk <- res$right_keys$summary
  dup_warn <- (lk$repeated_key_rows > 0) || (rk$repeated_key_rows > 0)
  miss_warn <- (lk$missing_key_rows > 0) || (rk$missing_key_rows > 0)
  tagList(
    div(
      class = "merge-audit-bar mb-3",
      span(class = "audit-pill", strong(a$left_rows), " ", cata_label("Left rows")),
      span(class = "audit-pill", strong(a$right_rows), " ", cata_label("Right rows")),
      span(class = "audit-pill audit-pill-primary", strong(a$result_rows), " ", cata_label("Merged rows")),
      span(class = "audit-pill", strong(a$matched_left_rows), " ", cata_label("Matched left rows")),
      span(class = "audit-pill", strong(a$unmatched_left_rows), " ", cata_label("Unmatched left")),
      span(class = "audit-pill", strong(a$unmatched_right_rows), " ", cata_label("Unmatched right"))
    ),
    if (!keys_current(join.preview()) || !a$matched_left_rows)
      div(class = "alert alert-warning", cata_label("Review the keys and match count before applying.")),
    if (dup_warn || miss_warn) {
      div(
        class = "alert alert-warning py-2 small mb-3",
        icon("triangle-exclamation"), " ",
        if (dup_warn) sprintf(cata_label("Duplicate key rows detected (Dataset 1: %d, Dataset 2: %d). Check whether row counts increased."), lk$repeated_key_rows, rk$repeated_key_rows),
        if (dup_warn && miss_warn) " ",
        if (miss_warn) sprintf(cata_label("Missing key rows detected (Dataset 1: %d, Dataset 2: %d). Missing keys are never matched to each other."), lk$missing_key_rows, rk$missing_key_rows)
      )
    }
  )
})

output$merge_code <- renderText({
  spec <- join.preview()
  if (is.null(spec) || !identical(spec$imports, current_import_versions())) {
    return("library(cataScience)\nlibrary(dplyr)\n\n# Preview the join to see the R code.")
  }
  left <- names(spec$keys)
  right <- unname(spec$keys)
  left_arg <- encodeString(left, quote = '"')
  right_arg <- encodeString(right, quote = '"')
  pairs <- ifelse(
    left == right,
    right_arg,
    paste(left_arg, right_arg, sep = " = ")
  )
  by_expr <- sprintf("c(%s)", paste(pairs, collapse = ", "))
  method <- spec$method
  type_short <- sub("_join$", "", method)
  sprintf(
    paste(
      "library(cataScience)",
      "library(dplyr)",
      "",
      "# Audited join (checks duplicate/missing keys and never matches NA to NA):",
      'joined <- cata_join(df1, df2, by = %s, type = "%s",',
      '  relationship = "many-to-many", na_matches = "never")',
      "joined$audit",
      "df.merged <- joined$data",
      sep = "\n"
    ),
    by_expr, type_short
  )
})

# The example works independently of the uploaded tables.
output$example_join_result <- renderUI({
  req(input$example_join %in% names(allowed_join_fns))
  join <- allowed_join_fns[[input$example_join]]
  teach_table(join(join.names, join.weights, by = "ID"))
})
