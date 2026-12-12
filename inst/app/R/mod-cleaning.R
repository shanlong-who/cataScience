# Per-dataset module: import, missing data, outliers, and text cleaning.
# One cleaningServer() instance per dataset replaces the duplicated df1/df2
# reactive pairs of the old server-missing.R / server-outlier.R / server-text.R.

# ---- UI fragments -----------------------------------------------------------

source("R/source-correction.R", local = TRUE, encoding = "UTF-8")

cleaningImportUI <- function(id, label) {
  ns <- NS(id)
  card(
    card_header(label),
    checkboxInput(ns("literal_na"), "Keep the text NA as a value on import", FALSE),
    fileInput(
      ns("file"),
      "Choose a CSV or Excel file",
      multiple = FALSE,
      accept = c(".csv", ".xlsx", ".xls")
    ),
    uiOutput(ns("import_review")),
    uiOutput(ns("import_source")),
    div(
      class = "d-flex flex-wrap gap-2",
      actionButton(
        ns("demo"),
        "Or use the example data",
        icon = icon("cat"),
        class = "btn-outline-primary"
      ),
      cleaningResetButton(ns("reset_import"))
    )
  )
}

# "Undo everything": restore the dataset as it was imported. Offered on the
# import card and next to every "Apply cleaning" button.
cleaningResetButton <- function(id) {
  tagList(actionButton(paste0(id, "_undo"), "Undo last edit", icon = icon("rotate-left"),
    class = "btn-outline-primary"),
    actionButton(
    id,
    "Restore original and clear all edits",
    icon = icon("rotate-left"),
    class = "btn-outline-secondary"
  ))
}

cleaningPreviewUI <- function(id) {
  ns <- NS(id)
  tagList(
    div(DTOutput(ns("datatable")), style = "clear: both; margin-bottom: 15px;"),
    accordion(open = FALSE,
      accordion_panel("Data structure & quality profile", uiOutput(ns("profile_ui"))),
      accordion_panel("Original import", DTOutput(ns("original_table"))))
  )
}

cleaningMissingUI <- function(id) {
  ns <- NS(id)
  navset_underline(
    nav_panel(
      "Recognize",
      div(class = "my-2", verbatimTextOutput(ns("has_missing"))),
      layout_columns(
        col_widths = c(6, 6, 6, 6),
        card(
          card_header("Where are the missing values?"),
          plotlyOutput(ns("p_vis_miss"))
        ),
        card(
          card_header("Missing values per variable"),
          plotlyOutput(ns("p_gg_miss_var"))
        ),
        card(
          card_header("Missing-data patterns"),
          plotOutput(ns("p_aggr"))
        ),
        card(
          card_header("Missing values per case"),
          plotlyOutput(ns("p_gg_miss_case"))
        )
      )
    ),
    nav_panel("Verify a source record", sourceCorrectionUI(ns("missing_edit"))),
    nav_panel(
      "Deal",
      layout_sidebar(
        sidebar = sidebar(
          width = 320,
          radioButtons(
            ns("deal_missing_method"),
            "Please select a method:",
            choices = c(
              "Drop rows with missing values" = "drop_na",
              "Fill missing values down or up" = "fill",
              "Replace missing with mean" = "mean",
              "Replace missing with median" = "median",
              if (requireNamespace("VIM", quietly = TRUE)) {
                c("K-Nearest Neighbors imputation (optional VIM)" = "knn")
              }
            ),
            selected = "drop_na"
          ),
          conditionalPanel("input.deal_missing_method == 'mean' || input.deal_missing_method == 'median'",
            ns = ns, p("Verify extreme values before filling. Check whether fractional values make sense.")),
          checkboxGroupInput(
            ns("missing_variable"),
            "Please select variables to deal with:",
            choices = "All",
            selected = NULL
          ),
          conditionalPanel(
            condition = "input.deal_missing_method == 'fill'",
            p("Fill only when adjacent rows refer to the same unit. Never carry a weight between cats."),
            ns = ns,
            selectInput(
              ns("missing_params"),
              "Fill direction:",
              choices = c("down", "up"),
              selected = "down"
            )
          ),
          actionButton(
            ns("apply_missing"),
            "Apply cleaning to dataset",
            class = "btn-primary"
          ),
          cleaningResetButton(ns("reset_missing"))
        ),
        card(
          card_header("Preview of the cleaned dataset"),
          DTOutput(ns("df_no_missing")),
          code_preview_drawer(ns("missing_code"))
        )
      )
    )
  )
}

cleaningOutlierUI <- function(id) {
  ns <- NS(id)
  navset_underline(
    nav_panel(
      "Recognize",
      card(
        card_header(
          div(
            class = "d-flex justify-content-between align-items-center flex-wrap gap-2 w-100",
            span("Boxplots of all numeric variables"),
            div(
              class = "mb-0 small fw-normal",
              checkboxInput(
                ns("outlier_free_scale"),
                "Independent y-axis per variable",
                value = TRUE,
                width = "auto"
              )
            )
          )
        ),
        plotlyOutput(ns("p_outlier"), height = "480px")
      ),
      card(
        card_header("IQR screening flags (review before changing)"),
        uiOutput(ns("outlier_flags_ui"))
      )
    ),
    nav_panel("Verify a source record", sourceCorrectionUI(ns("outlier_edit"))),
    nav_panel(
      "Deal",
      layout_sidebar(
        sidebar = sidebar(
          width = 320,
          radioButtons(
            ns("deal_outlier_method"),
            "Please select a method:",
            choices = c(
              "Remove extreme values" = "remove",
              "Winsorize extreme values" = "winsorize"
            ),
            selected = "remove"
          ),
          checkboxGroupInput(
            ns("outlier_variable"),
            "Select variables to treat:",
            choices = "All",
            selected = NULL
          ),
          actionButton(
            ns("apply_outlier"),
            "Apply cleaning to dataset",
            class = "btn-primary"
          ),
          cleaningResetButton(ns("reset_outlier"))
        ),
        card(
          card_header("Preview of the cleaned dataset"),
          DTOutput(ns("df_no_outlier")),
          code_preview_drawer(ns("outlier_code"))
        )
      )
    )
  )
}

cleaningTextUI <- function(id) {
  ns <- NS(id)
  layout_sidebar(
    sidebar = sidebar(
      width = 340,
      selectizeInput(
        ns("text_variable"),
        "Please select the variables you want to edit:",
        choices = NULL,
        selected = NULL,
        multiple = TRUE
      ),
      selectInput(
        ns("text_uppercase"),
        "Please select a method for upper case:",
        choices = c("Keep case", "ALL UPPER", "all lower", "Like Title", "Like sentence"),
        selected = "Keep case"
      ),
      textInput(
        ns("text_replace_from"),
        "Please input the text you want to replace from:"
      ),
      textInput(
        ns("text_replace_to"),
        "Please input the text you want to replace to:"
      ),
      actionButton(ns("apply_text"), "Apply cleaning to dataset", class = "btn-primary"),
      cleaningResetButton(ns("reset_text"))
    ),
    card(
      card_header("Preview of the cleaned dataset"),
      DTOutput(ns("df_clean_text")),
      code_preview_drawer(ns("text_code"))
    )
  )
}

# ---- Server -----------------------------------------------------------------

# data_rv: a reactiveVal holding the dataset; the module reads it and writes
# cleaned versions back, so merging/visualization at the top level see updates.
cleaningServer <- function(id, data_rv, demo_file = NULL, trigger_demo = NULL, is_demo = reactiveVal(FALSE)) {
  moduleServer(id, function(input, output, session) {
    # Untouched copy of the last import, for the reset buttons.
    initial <- isolate(data_rv())
    raw_rv <- reactiveVal(initial)
    rows <- reactiveVal(seq_len(NROW(initial)))
    history <- reactiveVal(tibble())
    generation <- reactiveVal(0L)
    import.version <- reactiveVal(0L)
    example <- reactiveVal(FALSE)
    undo <- reactiveVal(NULL)
    checkpoint <- function() {
      undo(list(data = data_rv(), rows = rows(), log = history()))
    }
    restore <- function(df) {
      undo(NULL)
      generation(generation() + 1L)
      rows(seq_len(nrow(df)))
      history(tibble())
      data_rv(df)
    }
    load_data <- function(df, case.one = FALSE) {
      raw_rv(df)
      example(case.one)
      import.version(import.version() + 1L)
      restore(df)
    }
    sourceCorrectionServer("missing_edit", TRUE, data_rv, raw_rv, rows, history, generation, example, checkpoint)
    sourceCorrectionServer("outlier_edit", FALSE, data_rv, raw_rv, rows, history, generation, example, checkpoint)

    # Friendly empty state shown in place of tables and plots before import.
    need_data <- function() {
      validate(need(
        data_rv(),
        cata_label("No data yet — upload a file or load the example data on the Import page.")
      ))
    }

    # Import -------------------------------------------------------------
    pending <- reactiveVal(NULL)
    label <- reactiveVal(NULL)
    output$import_source <- renderUI({
      req(label())
      p(class = "small", cata_label("Loaded from"), " ", tags$code(label()))
    })
    output$import_review <- renderUI({
      item <- req(pending())
      tagList(
        if (length(item$sheets)) selectInput(session$ns("sheet"), "Worksheet", item$sheets),
        p("Blank cells are missing. Check the preview before replacing the table."),
        uiOutput(session$ns("sample")),
        actionButton(session$ns("accept_import"), "Use this table", class = "btn-primary"))
    })
    observeEvent(input$file, {
      pending(NULL)
      tryCatch({
        f <- input$file
        ext <- tolower(tools::file_ext(f$name))
        sheets <- if (ext %in% c("xls", "xlsx")) readxl::excel_sheets(f$datapath)
        pending(list(path = f$datapath, name = f$name, sheets = sheets, ext = ext))
      }, error = function(e) showNotification(conditionMessage(e), type = "error"))
    })
    candidate <- reactive({
      item <- req(pending())
      sheet <- if (length(item$sheets)) {
        req(input$sheet %in% item$sheets)
        input$sheet
      } else 1
      na <- if (isTRUE(input$literal_na)) "" else c("", "NA")
      tryCatch({
        issues <- character()
        df <- withCallingHandlers(safe_import_data(item$path, item$name, sheet, na),
          warning = function(w) {
            issues <<- c(issues, conditionMessage(w))
            invokeRestart("muffleWarning")
          })
        if (item$ext == "csv") {
          errors <- readr::problems(df)
          if (nrow(errors)) stop(sprintf(cata_label("CSV row %d expects %s but has %s."),
            errors$row[1], errors$expected[1], errors$actual[1]))
          if (ncol(df) == 1L && grepl("[;\\t]", names(df)[1]))
            stop(cata_label("Check the delimiter. Save as comma-separated CSV."))
        }
        if (length(issues)) stop(issues[1])
        if (!nrow(df)) stop(cata_label("The table has no records."))
        list(data = df, name = if (length(item$sheets)) paste(item$name, sheet, sep = " / ") else item$name)
      }, error = function(e) list(error = conditionMessage(e)))
    })
    output$sample <- renderUI({
      result <- candidate()
      if (!is.null(result$error)) return(div(class = "alert alert-danger", result$error))
      div(class = "table-responsive", sprintf("%d × %d", nrow(result$data), ncol(result$data)),
        tags$table(class = "table table-sm", tags$thead(tags$tr(lapply(names(result$data), tags$th))),
          tags$tbody(lapply(seq_len(min(4, nrow(result$data))), function(i)
            tags$tr(lapply(result$data, function(x) tags$td(as.character(x[i]))))))))
    })
    observeEvent(input$accept_import, {
      result <- candidate()
      if (!is.null(result$error)) return(showNotification(result$error, type = "error"))
      is_demo(FALSE)
      load_data(result$data)
      label(result$name)
      pending(NULL)
    })
    load_demo_file <- function(notify = TRUE) {
      req(demo_file)
      tryCatch(
        {
          df <- safe_import_data(demo_file)
          pending(NULL)
          is_demo(TRUE)
          label(basename(demo_file))
          load_data(df, basename(demo_file) == "cat-dirty-data.xlsx")
          if (notify) {
            showNotification(
              paste("Example data loaded:", basename(demo_file)),
              type = "message"
            )
          }
        },
        error = function(e) {
          showNotification(conditionMessage(e), type = "error")
        }
      )
    }

    observeEvent(input$demo, {
      load_demo_file(notify = TRUE)
    })

    if (!is.null(trigger_demo)) {
      observeEvent(trigger_demo(), {
        req(trigger_demo() > 0)
        if (is.null(data_rv()) || is_demo()) load_demo_file(notify = FALSE)
      }, ignoreInit = TRUE)
    }

    # One reset button per cleaning page, all with the same behaviour.
    walk(
      c("reset_import", "reset_missing", "reset_outlier", "reset_text"),
      function(.id) {
        observeEvent(input[[paste0(.id, "_undo")]], {
          prev <- undo()
          if (is.null(prev)) return(showNotification(cata_label("No edit to undo.")))
          generation(generation() + 1L)
          rows(prev$rows)
          history(prev$log)
          data_rv(prev$data)
          undo(NULL)
        })
        observeEvent(input[[.id]], {
          req(raw_rv())
          restore(raw_rv())
          showNotification(
            "Dataset restored to the original import.",
            type = "message"
          )
        })
      }
    )

    output$datatable <- renderDT(
      {
        need_data()
        catatable(data_rv())
      },
      server = FALSE
    )
    output$original_table <- renderDT({
      need_data()
      catatable(raw_rv())
    }, server = FALSE)
    output$profile_ui <- renderUI({
      need_data()
      prof <- app_data_profile(data_rv())
      display <- tibble::tibble(
        Variable = prof$variable,
        Type = prof$type,
        Observed = prof$observed,
        `Missing (%)` = sprintf("%d (%.1f%%)", prof$missing, ifelse(is.na(prof$missing_pct), 0, prof$missing_pct)),
        Distinct = prof$distinct,
        Min = ifelse(is.na(prof$minimum), "—", format(round(prof$minimum, 2), trim = TRUE)),
        Median = ifelse(is.na(prof$median), "—", format(round(prof$median, 2), trim = TRUE)),
        Max = ifelse(is.na(prof$maximum), "—", format(round(prof$maximum, 2), trim = TRUE))
      )
      names(display) <- cata_label(names(display))
      div(class = "table-responsive", teach_table(display))
    })

    # Missing data ---------------------------------------------------------
    observe({
      df <- data_rv()
      req(df, any_miss(df))
      updateCheckboxGroupInput(
        session,
        "missing_variable",
        choices = c("All", miss_var_which(df)),
        selected = NULL
      )
    })

    missing_variable <- reactive({
      req(data_rv())
      if (is.null(input$missing_variable)) {
        character(0)
      } else if (any(input$missing_variable == "All")) {
        miss_var_which(data_rv())
      } else {
        intersect(input$missing_variable, names(data_rv()))
      }
    })

    complete_rows <- reactive({
      vars <- missing_variable()
      if (length(vars)) stats::complete.cases(data_rv()[vars]) else rep(TRUE, nrow(data_rv()))
    })

    df_fill <- reactive({
      req(input$deal_missing_method == "fill")
      req(input$missing_params)
      if (length(missing_variable()) == 0) {
        data_rv()
      } else {
        fill(data_rv(), missing_variable(), .direction = input$missing_params)
      }
    })

    df_mean <- reactive({
      req(input$deal_missing_method == "mean")
      impute_mean_vars(data_rv(), missing_variable())
    })

    df_median <- reactive({
      req(input$deal_missing_method == "median")
      impute_median_vars(data_rv(), missing_variable())
    })

    df_knn <- reactive({
      req(input$deal_missing_method == "knn")
      if (length(missing_variable()) == 0 || all_complete(data_rv())) {
        data_rv()
      } else {
        validate(need(requireNamespace("VIM", quietly = TRUE),
                      "The optional VIM package is needed for kNN imputation."))
        VIM::kNN(data_rv(), missing_variable(), imp_var = FALSE)
      }
    })

    df_no_missing <- reactive({
      req(data_rv())
      req(input$deal_missing_method)
      switch(
        input$deal_missing_method,
        "drop_na" = data_rv()[complete_rows(), , drop = FALSE],
        "fill" = df_fill(),
        "mean" = df_mean(),
        "median" = df_median(),
        "knn" = df_knn()
      )
    })

    observeEvent(input$apply_missing, {
      req(data_rv())
      if (length(missing_variable()) == 0) {
        showNotification(
          cata_label("Please select at least one variable (or 'All') first."),
          type = "warning"
        )
        return()
      }
      if (!is.null(input$deal_missing_method)) {
        n_before <- nrow(data_rv())
        miss_before <- n_miss(data_rv())
        cleaned <- df_no_missing()
        checkpoint()
        if (input$deal_missing_method == "drop_na") rows(rows()[complete_rows()])
        data_rv(cleaned)
        showNotification(
          sprintf(
            cata_label("Missing-data step applied: %d -> %d rows (%d -> %d missing cells)."),
            n_before, nrow(cleaned), miss_before, n_miss(cleaned)
          ),
          type = "message"
        )
      }
    })

    output$missing_code <- renderText({
      req(data_rv())
      vars <- missing_variable()
      method <- input$deal_missing_method %||% "drop_na"
      if (!length(vars)) {
        return("library(dplyr)\nlibrary(tidyr)\n\n# Select one or more variables in the sidebar to see the R code.")
      }
      var_expr <- paste(encodeString(vars, quote = '"'), collapse = ", ")
      switch(
        method,
        "drop_na" = sprintf("library(dplyr)\nlibrary(tidyr)\n\ndf.clean <- df %%>%%\n  drop_na(all_of(c(%s)))", var_expr),
        "fill" = sprintf('library(dplyr)\nlibrary(tidyr)\n\ndf.clean <- df %%>%%\n  fill(all_of(c(%s)), .direction = "%s")', var_expr, input$missing_params %||% "down"),
        "mean" = sprintf("library(dplyr)\nlibrary(tidyr)\n\ndf.clean <- df %%>%%\n  mutate(across(all_of(c(%s)), ~ {\n    if (is.numeric(.x) && any(!is.na(.x))) replace_na(as.double(.x), mean(.x, na.rm = TRUE)) else .x\n  }))", var_expr),
        "median" = sprintf("library(dplyr)\nlibrary(tidyr)\n\ndf.clean <- df %%>%%\n  mutate(across(all_of(c(%s)), ~ {\n    if (is.numeric(.x) && any(!is.na(.x))) replace_na(as.double(.x), median(.x, na.rm = TRUE)) else .x\n  }))", var_expr),
        "knn" = sprintf("library(VIM)\n\ndf_clean <- VIM::kNN(df, variable = c(%s), imp_var = FALSE)", var_expr)
      )
    })

    # has_missing() prints its own "No dataset is available." message, so no
    # req() here.
    output$has_missing <- renderPrint({
      has_missing(data_rv())
    })

    need_missing <- function() {
      need_data()
      validate(need(
        any_miss(data_rv()),
        cata_label("No missing values in this dataset. 🎉")
      ))
    }

    output$p_vis_miss <- renderPlotly({
      need_missing()
      cata_plotly(vis_miss(data_rv()))
    })
    output$p_aggr <- renderPlot({
      need_missing()
      validate(need(ncol(data_rv()) > 1, cata_label("A pattern compares at least two columns. See the count above.")))
      mice::md.pattern(as.data.frame(data_rv()), rotate.names = TRUE)
    })
    output$p_gg_miss_var <- renderPlotly({
      need_missing()
      cata_plotly(gg_miss_var(data_rv()))
    })
    output$p_gg_miss_case <- renderPlotly({
      need_missing()
      cata_plotly(gg_miss_case(data_rv()))
    })
    output$df_no_missing <- renderDT(
      {
        need_data()
        catatable(df_no_missing())
      },
      server = FALSE
    )

    # Outliers -------------------------------------------------------------
    observe({
      df <- data_rv()
      req(df)
      req(any_outlier(df))
      updateCheckboxGroupInput(
        session,
        "outlier_variable",
        choices = c("All", recognize_outlier_variable(df)),
        selected = NULL
      )
    })

    outlier_variable <- reactive({
      req(data_rv())
      if (is.null(input$outlier_variable)) {
        character(0)
      } else if (any(input$outlier_variable == "All")) {
        recognize_outlier_variable(data_rv())
      } else {
        intersect(input$outlier_variable, recognize_outlier_variable(data_rv()))
      }
    })

    non_extreme_rows <- reactive({
      vars <- outlier_variable()
      if (length(vars)) Reduce(`&`, lapply(data_rv()[vars], recognize_outlier)) else rep(TRUE, nrow(data_rv()))
    })

    df_winsorize <- reactive({
      if (length(outlier_variable()) == 0) {
        data_rv()
      } else {
        data_rv() %>%
          mutate(across(outlier_variable(), winsorize))
      }
    })

    df_no_outlier <- reactive({
      req(data_rv())
      req(input$deal_outlier_method)
      switch(
        input$deal_outlier_method,
        "remove" = data_rv()[non_extreme_rows(), , drop = FALSE],
        "winsorize" = df_winsorize()
      )
    })

    observeEvent(input$apply_outlier, {
      req(data_rv())
      if (length(outlier_variable()) == 0) {
        showNotification(
          cata_label("Please select at least one variable (or 'All') first."),
          type = "warning"
        )
        return()
      }
      if (!is.null(input$deal_outlier_method)) {
        n_before <- nrow(data_rv())
        cleaned <- df_no_outlier()
        checkpoint()
        if (input$deal_outlier_method == "remove") rows(rows()[non_extreme_rows()])
        data_rv(cleaned)
        showNotification(
          sprintf(
            cata_label("Outlier step applied: %d -> %d rows."),
            n_before, nrow(cleaned)
          ),
          type = "message"
        )
      }
    })

    output$outlier_code <- renderText({
      req(data_rv())
      vars <- outlier_variable()
      if (!length(vars)) {
        return("library(cataScience)\nlibrary(dplyr)\n\n# Select one or more variables in the sidebar to see the R code.")
      }
      var_expr <- paste(encodeString(vars, quote = '"'), collapse = ", ")
      if (identical(input$deal_outlier_method, "winsorize")) {
        sprintf(
          paste(
            "library(dplyr)",
            "",
            "winsorize_iqr <- function(x, k = 1.5) {",
            "  q <- quantile(x, c(0.25, 0.75), na.rm = TRUE)",
            "  bounds <- q + c(-1, 1) * k * diff(q)",
            "  pmin(pmax(x, bounds[1]), bounds[2])",
            "}",
            "df.clean <- df %%>%%",
            "  mutate(across(all_of(c(%s)), winsorize_iqr))",
            sep = "\n"
          ),
          var_expr
        )
      } else {
        sprintf(
          paste(
            "library(cataScience)",
            "library(dplyr)",
            "",
            "df.clean <- df %%>%%",
            "  filter(if_all(all_of(c(%s)), ~ !coalesce(cata_flag_outliers(.x)$flag, FALSE)))",
            sep = "\n"
          ),
          var_expr
        )
      }
    })

    df_long <- reactive({
      df_num <- data_rv() %>%
        select(where(is.numeric))
      validate(need(ncol(df_num) > 0, cata_label("No numeric variables are available.")))
      df_num %>%
        mutate(.id = seq_len(nrow(.))) %>%
        pivot_longer(-.id, names_to = "name", values_to = "value", names_transform = fct) %>%
        # Boxplots ignore missing values anyway; dropping them here keeps the
        # console free of "removed n rows" warnings while data is being cleaned.
        filter(!is.na(value))
    })

    output$p_outlier <- renderPlotly({
      need_data()
      d <- df_long()
      free_scale <- isTRUE(input$outlier_free_scale)
      n_vars <- length(unique(d$name))
      if (free_scale && n_vars > 1) {
        p <- ggplot(d, aes(x = "", y = value)) +
          geom_boxplot(fill = "#E6F2F8", color = "#0072B2") +
          facet_wrap(~name, scales = "free_y", ncol = min(3L, n_vars)) +
          labs(x = NULL, y = NULL) +
          theme_cat()
      } else {
        p <- ggplot(d, aes(name, value)) +
          geom_boxplot(fill = "#E6F2F8", color = "#0072B2") +
          labs(x = "", y = "") +
          theme_cat()
      }
      cata_plotly(p)
    })

    output$outlier_flags_ui <- renderUI({
      need_data()
      flagged <- app_outlier_flags(data_rv())
      if (!nrow(flagged)) {
        return(p(class = "text-muted mb-0", cata_label("No extreme values outside 1.5 x IQR bounds.")))
      }
      names(flagged) <- cata_label(names(flagged))
      tagList(
        p(class = "text-muted small mb-2",
          cata_label("An IQR flag is a screening prompt, not proof of an error. Verify the source record first.")),
        div(class = "table-responsive", teach_table(flagged))
      )
    })
    output$df_no_outlier <- renderDT(
      {
        need_data()
        catatable(df_no_outlier())
      },
      server = FALSE
    )

    # Text cleaning ----------------------------------------------------------
    # Only character columns are offered: applying str_to_upper() etc. to a
    # numeric column would silently convert it to text.
    observe({
      df <- data_rv()
      req(df)
      updateSelectizeInput(
        session,
        "text_variable",
        choices = names(select(df, where(is.character))),
        selected = NULL
      )
    })

    # Live reactive preview for text cleaning (consistent with Missing and Outliers).
    df_cleaned_text <- reactive({
      req(data_rv())
      df_tmp <- data_rv()
      vars <- intersect(
        input$text_variable,
        names(select(df_tmp, where(is.character)))
      )
      if (length(vars) > 0) {
        case_mode <- input$text_uppercase %||% "Like Title"
        fn <- switch(
          case_mode,
          "Keep case" = identity,
          "ALL UPPER" = str_to_upper,
          "all lower" = str_to_lower,
          "Like Title" = str_to_title,
          "Like sentence" = str_to_sentence,
          str_to_title
        )
        df_tmp <- df_tmp %>%
          mutate(across(all_of(vars), fn))
        # Whole-cell replacement by exact match, not regex: trainee input like
        # "N/A (unknown)" must never be interpreted as a pattern.
        from_val <- input$text_replace_from %||% ""
        to_val <- input$text_replace_to %||% ""
        if (nzchar(from_val)) {
          df_tmp <- df_tmp %>%
            mutate(
              across(
                all_of(vars),
                ~ if_else(
                  .x == from_val,
                  to_val,
                  .x,
                  missing = .x
                )
              )
            )
        }
      }
      df_tmp
    })

    observeEvent(input$apply_text, {
      req(data_rv())
      vars <- intersect(
        input$text_variable,
        names(select(data_rv(), where(is.character)))
      )
      if (length(vars) == 0) {
        showNotification(
          cata_label("Please select at least one text variable to clean."),
          type = "warning"
        )
        return()
      }
      checkpoint()
      data_rv(df_cleaned_text())
      showNotification(
        cata_label("Text cleaning applied to dataset."),
        type = "message"
      )
    })

    output$text_code <- renderText({
      req(data_rv())
      vars <- intersect(input$text_variable, names(select(data_rv(), where(is.character))))
      if (!length(vars)) {
        return("library(dplyr)\nlibrary(stringr)\n\n# Select one or more character variables in the sidebar to see the R code.")
      }
      var_expr <- paste(encodeString(vars, quote = '"'), collapse = ", ")
      fn_name <- switch(
        input$text_uppercase %||% "Like Title",
        "Keep case" = "identity",
        "ALL UPPER" = "str_to_upper",
        "all lower" = "str_to_lower",
        "Like Title" = "str_to_title",
        "Like sentence" = "str_to_sentence",
        "str_to_title"
      )
      from_val <- input$text_replace_from %||% ""
      to_val <- input$text_replace_to %||% ""
      base_code <- sprintf("library(dplyr)\nlibrary(stringr)\n\ndf.clean <- df %%>%%\n  mutate(across(all_of(c(%s)), %s))", var_expr, fn_name)
      if (nzchar(from_val)) {
        paste0(
          base_code,
          sprintf(' %%>%%\n  mutate(across(all_of(c(%s)), ~ if_else(.x == %s, %s, .x, missing = .x)))',
                  var_expr, encodeString(from_val, quote = '"'), encodeString(to_val, quote = '"'))
        )
      } else {
        base_code
      }
    })

    output$df_clean_text <- renderDT(
      {
        need_data()
        catatable(df_cleaned_text())
      },
      server = FALSE
    )
    import.version
  })
}
