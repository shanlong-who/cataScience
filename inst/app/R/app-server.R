server <- function(input, output, session) {
  # In the packaged desktop build the launcher sets CATA_DESKTOP=1: closing
  # the browser window then also stops the R process. On a Shiny server this
  # must not happen, so it is opt-in.
  if (Sys.getenv("CATA_DESKTOP") == "1") {
    session$onSessionEnded(function() {
      stopApp()
    })
  }

  # Datasets -----------------------------------------------------------------

  df1 <- reactiveVal()
  df2 <- reactiveVal()
  trigger_demo1 <- reactiveVal(0L)
  trigger_demo2 <- reactiveVal(0L)

  import1 <- cleaningServer("ds1", df1, demo_file = "data/cat-dirty-data.xlsx", trigger_demo = trigger_demo1)
  import2 <- cleaningServer("ds2", df2, demo_file = "data/cat-dirty-data2.xlsx", trigger_demo = trigger_demo2)

  load_empty_demos <- function() {
    if (is.null(df1())) trigger_demo1(trigger_demo1() + 1L)
    if (is.null(df2())) trigger_demo2(trigger_demo2() + 1L)
  }

  observeEvent(input$hero_quickstart, {
    load_empty_demos()
    bslib::nav_select("main-nav", "Import", session = session)
  })

  observeEvent(input$status_load_demo, {
    load_empty_demos()
  })

  observeEvent(input$home_jump, {
    req(nzchar(input$home_jump))
    bslib::nav_select("main-nav", input$home_jump, session = session)
  })

  # Merging ------------------------------------------------------------------

  source("R/server-merging.R", local = TRUE, encoding = "UTF-8")

  observe({
    df <- df1()
    req(df)
    current_selected <- isolate(input$key1)
    keep_selected <- intersect(current_selected, names(df))
    if (!length(keep_selected) && !is.null(df2())) {
      keep_selected <- head(intersect(c("id", "ID"), intersect(names(df), names(df2()))), 1)
    }
    updateSelectizeInput(session, "key1", choices = names(df), selected = keep_selected)
  })
  observe({
    df <- df2()
    req(df)
    current_selected <- isolate(input$key2)
    keep_selected <- intersect(current_selected, names(df))
    if (!length(keep_selected) && !is.null(df1())) {
      keep_selected <- head(intersect(c("id", "ID"), intersect(names(df1()), names(df))), 1)
    }
    updateSelectizeInput(session, "key2", choices = names(df), selected = keep_selected)
  })

  applied.join <- reactiveVal(NULL)
  observeEvent(input$apply_merge, {
    spec <- join.preview()
    if (is.null(spec) || !identical(spec, build_join_spec())) {
      showNotification(
        cata_label("Preview the join with the current tables and keys before applying it."),
        type = "warning"
      )
      return()
    }
    req(df_merged())
    applied.join(spec)
    updateRadioButtons(session, "vis_dataset", selected = "merged")
    showNotification(
      sprintf(cata_label("Merged dataset (%d rows) applied! Ready in Visualize."), nrow(df_merged())),
      type = "message"
    )
  })

  # Global dataset status bar shown across Import / Cleaning / Visualize
  output$dataset_status_bar <- renderUI({
    d1 <- df1()
    d2 <- df2()
    aj <- applied.join()
    fmt_ds <- function(label_en, d) {
      if (is.null(d)) {
        return(tags$span(
          class = "status-pill status-pill-empty",
          icon("circle-minus"), " ",
          strong(cata_label(label_en)), ": ", cata_label("Not loaded")
        ))
      }
      miss <- n_miss(d)
      tags$span(
        class = if (miss > 0) "status-pill status-pill-warn" else "status-pill status-pill-ok",
        icon(if (miss > 0) "circle-exclamation" else "circle-check"), " ",
        strong(cata_label(label_en)), ": ",
        if (miss > 0) {
          sprintf(cata_label("%d rows · %d missing"), nrow(d), miss)
        } else {
          sprintf(cata_label("%d rows · No missing values"), nrow(d))
        }
      )
    }
    merged_pill <- if (is.null(aj)) {
      tags$span(
        class = "status-pill status-pill-empty",
        icon("object-group"), " ",
        strong(cata_label("Merged")), ": ", cata_label("Not applied")
      )
    } else {
      merged_ok <- identical(aj$imports, c(import1(), import2()))
      tags$span(
        class = if (merged_ok) "status-pill status-pill-ok" else "status-pill status-pill-warn",
        icon(if (merged_ok) "link" else "triangle-exclamation"), " ",
        strong(cata_label("Merged")), ": ",
        cata_label(if (merged_ok) "Applied" else "Reloaded — re-apply join")
      )
    }
    div(
      class = "dataset-status-strip",
      div(
        class = "d-flex flex-wrap align-items-center gap-2",
        fmt_ds("Dataset 1", d1),
        fmt_ds("Dataset 2", d2),
        merged_pill
      ),
      if (is.null(d1) || is.null(d2)) {
        actionButton(
          "status_load_demo",
          "Fill empty slots with example data",
          icon = icon("cat"),
          class = "btn btn-sm btn-outline-primary status-demo-btn"
        )
      }
    )
  })

  # The working dataset for visualization, chosen in the Visualize sidebar.
  df0 <- reactive({
    req(input$vis_dataset)
    switch(
      input$vis_dataset,
      ds1 = df1(),
      ds2 = df2(),
      merged = joined_data(req(applied.join()))
    )
  })

  output$df1_pre_merge <- renderDT(
    {
      req(df1())
      catatable(df1())
    },
    server = FALSE
  )
  output$df2_pre_merge <- renderDT(
    {
      req(df2())
      catatable(df2())
    },
    server = FALSE
  )
  output$df_merged <- renderDT(
    {
      req(join.preview())
      req(df_merged())
      catatable(df_merged())
    },
    server = FALSE
  )

  # Visualization --------------------------------------------------------------

  # Variable-selector updates live in server-visualization.R (vis_var_specs).
  source("R/server-visualization.R", local = TRUE, encoding = "UTF-8")

  ## Chart outputs -------------------------------------------------------------

  output$df_vis <- renderDT(
    {
      validate_vis_data()
      catatable(df0())
    },
    server = FALSE
  )

  output$p_bar_col <- renderPlotly({
    validate_vis_data()
    req(input$bar_x)
    cata_plotly(p_bar_col())
  })

  output$p_hist <- renderPlotly({
    validate_vis_data()
    req(input$hist_x)
    cata_plotly(p_hist())
  })

  output$p_den <- renderPlotly({
    validate_vis_data()
    req(input$den_x)
    cata_plotly(p_den())
  })

  output$p_pie <- renderPlotly({
    validate_vis_data()
    req(input$pie_x)
    plotly_tidy_toolbar(p_pie())
  })

  output$p_line <- renderPlotly({
    validate_vis_data()
    req(input$line_x)
    req(input$line_y)
    cata_plotly(p_line())
  })

  output$p_point <- renderPlotly({
    validate_vis_data()
    req(input$point_x)
    req(input$point_y)
    cata_plotly(p_point())
  })

  output$p_box <- renderPlotly({
    validate_vis_data()
    req(input$box_x)
    req(input$box_y)
    cata_plotly(p_box())
  })

  # Statistics pages ------------------------------------------------------------

  source("R/server-stats.R", local = TRUE, encoding = "UTF-8")

  # Quiz -------------------------------------------------------------------------

  quizServer("quiz", quiz_questions)

  miServer("mi")
}
