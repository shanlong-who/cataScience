var_all <- reactive({
  req(df0())
  names(df0())
})

var_cat <- reactive({
  req(df0())
  df0() %>%
    select(-where(is.numeric)) %>%
    names()
})

var_num <- reactive({
  req(df0())
  df0() %>%
    select(where(is.numeric)) %>%
    names()
})

# Friendly empty state shown in place of every chart until data are available.
validate_vis_data <- function() {
  validate(need(
    df0(),
    cata_label(paste(
      "No data for this selection yet.",
      "Import data on the Import page;",
      "for the merged dataset, click 'Apply merging' on the Merge page."
    ))
  ))
}

# Variable-selector updates, one observer per selector. Each spec: the input
# id, which variable set fills the choices (all/num/cat), and whether the list
# starts with a "(none)" option. The "(none)" value must be a non-empty
# sentinel: selectize turns a value of "" into a placeholder that cannot be
# re-selected once the user picks a real variable.
vis_var_specs <- tribble(
  ~id,           ~vars, ~none,
  "bar_x",       "all", FALSE,
  "bar_y",       "num", FALSE,
  "bar_group",   "cat", TRUE,
  "bar_facet",   "cat", TRUE,
  "hist_x",      "num", FALSE,
  "hist_group",  "cat", TRUE,
  "hist_facet",  "cat", TRUE,
  "den_x",       "num", FALSE,
  "den_group",   "cat", TRUE,
  "den_facet",   "cat", TRUE,
  "pie_x",       "cat", FALSE,
  "line_x",      "all", FALSE,
  "line_y",      "num", FALSE,
  "line_group",  "cat", TRUE,
  "line_facet",  "cat", TRUE,
  "point_x",     "num", FALSE,
  "point_y",     "num", FALSE,
  "point_group", "cat", TRUE,
  "point_facet", "cat", TRUE,
  "box_x",       "all", FALSE,
  "box_y",       "num", FALSE,
  "box_group",   "cat", TRUE,
  "box_facet",   "cat", TRUE
)

pwalk(vis_var_specs, function(id, vars, none) {
  observe({
    req(df0())
    # The bar y-axis is only meaningful for pre-counted data.
    if (id == "bar_y") req(input$pre_count)
    choices <- switch(vars, all = var_all(), num = var_num(), cat = var_cat())
    current_val <- input[[id]]
    if (none) {
      choices <- c("(none)" = "__none__", choices)
      selected_val <- if (!is.null(current_val) && current_val %in% choices) current_val else "__none__"
      updateSelectInput(session, id, choices = choices, selected = selected_val)
    } else {
      selected_val <- if (!is.null(current_val) && current_val %in% choices) current_val else ""
      updateSelectInput(session, id, choices = choices, selected = selected_val)
    }
  })
})

# Typing in the title/subtitle boxes should not redraw the plot on every
# keystroke: wait until the user pauses.
title_lab <- debounce(reactive(input$title), 400)
subtitle_lab <- debounce(reactive(input$subtitle), 400)

# bar ---------------------------------------------------------------------

p_bar <- reactive({
  req(!input$pre_count)
  req(!is.null(input$bar_x))
  .x <- input$bar_x
  .group <- input$bar_group
  .facet <- input$bar_facet
  df <- classroom_bar_data(df0(), .x, NULL, input$bar_order)

  if (!is.null(.group) && .group != "__none__") {
    p <- ggplot(df, aes(.data[[.x]], fill = .data[[.group]])) +
      geom_bar(color = "black", position = input$bar_position)
  } else {
    p <- ggplot(df, aes(.data[[.x]])) +
      geom_bar(color = "black")
  }

  if (!is.null(.facet) && .facet != "__none__") {
    p <- p + facet_wrap(vars(.data[[.facet]]))
  }
  p
})

p_col <- reactive({
  req(input$pre_count)
  req(!is.null(input$bar_x))
  req(!is.null(input$bar_y))
  .x <- input$bar_x
  .y <- input$bar_y
  .group <- input$bar_group
  .facet <- input$bar_facet
  df <- classroom_bar_data(df0(), .x, .y, input$bar_order)

  if (!is.null(.group) && .group != "__none__") {
    p <- ggplot(df, aes(.data[[.x]], .data[[.y]], fill = .data[[.group]])) +
      geom_col(color = "black", position = input$bar_position)
  } else {
    p <- ggplot(df, aes(.data[[.x]], .data[[.y]])) +
      geom_col(color = "black")
  }


  if (!is.null(.facet) && .facet != "__none__") {
    p <- p + facet_wrap(vars(.data[[.facet]]))
  }
  p
})

p_bar_col <- reactive({
  p <- if (input$pre_count) p_col() else p_bar()
  p <- p + theme_cat() + palette_cat()
  if (input$flip) p <- p + coord_flip()
  p + labs(title = title_lab(), subtitle = subtitle_lab())
})

# histogram --------------------------------------------------------------------

p_hist <- reactive({
  req(input$hist_bins > 0)
  req(df0())
  req(!is.null(input$hist_x))

  .x <- input$hist_x
  .group <- input$hist_group
  .facet <- input$hist_facet
  .bins <- input$hist_bins

  if (!is.null(.group) && .group != "__none__") {
    p <- ggplot(df0(), aes(.data[[.x]], fill = .data[[.group]])) +
      geom_histogram(color = "black", bins = .bins)
  } else {
    p <- ggplot(df0(), aes(.data[[.x]])) +
      geom_histogram(color = "black", bins = .bins)
  }

  if (!is.null(.facet) && .facet != "__none__") {
    p <- p + facet_wrap(vars(.data[[.facet]]))
  }
  p <- p + theme_cat() + palette_cat()
  if (input$flip) p <- p + coord_flip()
  p + labs(title = title_lab(), subtitle = subtitle_lab())
})

# density --------------------------------------------------------------------

p_den <- reactive({
  req(df0())
  req(!is.null(input$den_x))

  .x <- input$den_x
  .group <- input$den_group
  .facet <- input$den_facet

  if (!is.null(.group) && .group != "__none__") {
    p <- ggplot(df0(), aes(.data[[.x]], color = .data[[.group]])) +
      geom_density()
  } else {
    p <- ggplot(df0(), aes(.data[[.x]])) +
      geom_density()
  }

  if (!is.null(.facet) && .facet != "__none__") {
    p <- p + facet_wrap(vars(.data[[.facet]]))
  }
  p <- p + theme_cat() + palette_cat()
  if (input$flip) p <- p + coord_flip()
  p + labs(title = title_lab(), subtitle = subtitle_lab())
})

# pie --------------------------------------------------------------------------

df0_count <- reactive({
  req(df0())
  if (is.null(input$pie_x) || input$pie_x == "") {
    return(NULL)
  }
  counts <- count(df0(), .data[[input$pie_x]], sort = TRUE) %>% set_names("label", "count")
  counts$label <- ifelse(is.na(counts$label), cata_label("Missing"), as.character(counts$label))
  counts
})

pie_title <- reactive({
  t1 <- trimws(title_lab() %||% "")
  t2 <- trimws(subtitle_lab() %||% "")
  if (nzchar(t1) && nzchar(t2)) {
    paste0(t1, "<br><sup>", t2, "</sup>")
  } else if (nzchar(t1)) {
    t1
  } else if (nzchar(t2)) {
    paste0("<sup>", t2, "</sup>")
  } else {
    NULL
  }
})

p_pie <- reactive({
  req(df0_count())
  if (is.null(df0_count())) {
    return(NULL)
  }
  plot_ly(
    df0_count(),
    labels = ~label,
    values = ~count,
    type = "pie", sort = FALSE, direction = "clockwise",
    marker = list(colors = rep_len(okabe_ito, nrow(df0_count())))
  ) %>%
    layout(title = list(text = pie_title()))
})

# point ------------------------------------------------------------------------

p_point <- reactive({
  req(df0())
  req(!is.null(input$point_x))
  req(!is.null(input$point_y))

  .x <- input$point_x
  .y <- input$point_y
  .group <- input$point_group
  .facet <- input$point_facet

  if (!is.null(.group) && .group != "__none__") {
    p <- ggplot(df0(), aes(.data[[.x]], .data[[.y]], color = .data[[.group]])) +
      geom_point()
  } else {
    p <- ggplot(df0(), aes(.data[[.x]], .data[[.y]])) +
      geom_point()
  }

  if (!is.null(.facet) && .facet != "__none__") {
    p <- p + facet_wrap(vars(.data[[.facet]]))
  }

  if (input$point_smooth) {
    p <- p + geom_smooth(method = "lm", se = FALSE)
  }
  p <- p + theme_cat() + palette_cat()
  if (input$flip) p <- p + coord_flip()
  p + labs(title = title_lab(), subtitle = subtitle_lab())
})

# box ------------------------------------------------------------------------

p_box <- reactive({
  req(df0())
  req(!is.null(input$box_x))
  req(!is.null(input$box_y))

  .x <- input$box_x
  .y <- input$box_y
  .group <- input$box_group
  .facet <- input$box_facet

  if (!is.null(.group) && .group != "__none__") {
    p <- ggplot(df0(), aes(.data[[.x]], .data[[.y]], fill = .data[[.group]])) +
      geom_boxplot()
  } else {
    p <- ggplot(df0(), aes(.data[[.x]], .data[[.y]])) +
      geom_boxplot()
  }

  if (!is.null(.facet) && .facet != "__none__") {
    p <- p + facet_wrap(vars(.data[[.facet]]))
  }

  p <- p + theme_cat() + palette_cat()
  if (input$flip) p <- p + coord_flip()
  p + labs(title = title_lab(), subtitle = subtitle_lab())
})

# line ------------------------------------------------------------------------

p_line <- reactive({
  req(df0())
  req(!is.null(input$line_x))
  req(!is.null(input$line_y))

  .x <- input$line_x
  .y <- input$line_y
  .group <- input$line_group
  .facet <- input$line_facet

  if (!is.null(.group) && .group != "__none__") {
    p <- ggplot(df0(), aes(.data[[.x]], .data[[.y]],
      color = .data[[.group]], group = .data[[.group]]
    )) +
      geom_line()
  } else {
    p <- ggplot(df0(), aes(.data[[.x]], .data[[.y]], group = 1)) +
      geom_line()
  }

  if (!is.null(.facet) && .facet != "__none__") {
    p <- p + facet_wrap(vars(.data[[.facet]]))
  }

  p <- p + theme_cat() + palette_cat()
  if (input$flip) p <- p + coord_flip()
  p + labs(title = title_lab(), subtitle = subtitle_lab())
})

comparison_plot <- reactive({
  validate_vis_data()
  classroom_comparison(df0(), req(input$comparison))
})
output$classroom_comparison <- renderPlot(comparison_plot(), res = 96)

report_plot <- reactive({
  validate_vis_data()
  switch(req(input$chart_tab),
    bar = p_bar_col(), hist = p_hist(), density = p_den(), line = p_line(),
    point = p_point(), box = p_box(), compare = comparison_plot(),
    pie = {
      counts <- req(df0_count())
      counts$label <- factor(counts$label, levels = unique(counts$label))
      ggplot(counts, aes(x = "", y = count, fill = label)) +
        geom_col(width = 1, position = position_stack(reverse = TRUE)) +
        geom_text(aes(label = scales::percent(count / sum(count), accuracy = 1)),
          position = position_stack(vjust = 0.5, reverse = TRUE)) +
        coord_polar(theta = "y") + theme_void() + palette_cat() +
        labs(title = title_lab(), subtitle = subtitle_lab(), fill = input$pie_x)
    })
})
output$report_link <- renderUI({
  req(isTruthy(trimws(input$chart_finding)), isTruthy(trimws(input$chart_limitation)), report_plot())
  downloadButton("classroom_html", cata_label("Download one-page HTML report"))
})
output$classroom_html <- downloadHandler(
  filename = function() "cataScience-report.html", contentType = "text/html",
  content = function(file) {
    req(isTruthy(trimws(input$chart_finding)), isTruthy(trimws(input$chart_limitation)))
    dataset <- switch(input$vis_dataset, ds1 = "Dataset 1", ds2 = "Dataset 2", merged = "Merged")
    write_classroom_report(file, req(report_plot()), input$chart_finding, input$chart_limitation,
      dataset, cata_session_language())
  })

output$vis_code <- renderText({
  tab <- input$chart_tab %||% "Background"
  if (is.null(df0()) || identical(tab, "Background")) {
    return("library(ggplot2)\n\n# Load a dataset and choose a chart tab to see the ggplot2 code.")
  }
  sym_col <- function(col) {
    if (identical(make.names(col), col) && !identical(col, ".data")) {
      col
    } else {
      sprintf(".data[[%s]]", encodeString(col, quote = '"'))
    }
  }
  add_extras <- function(lines, facet_val = NULL) {
    if (!is.null(facet_val) && facet_val != "__none__" && nzchar(facet_val)) {
      lines <- c(lines, sprintf("  facet_wrap(~ %s) +", sym_col(facet_val)))
    }
    if (isTRUE(input$flip) && !identical(tab, "pie")) {
      lines <- c(lines, "  coord_flip() +")
    }
    t1 <- trimws(title_lab() %||% "")
    t2 <- trimws(subtitle_lab() %||% "")
    if (nzchar(t1) || nzchar(t2)) {
      lab_parts <- c(
        if (nzchar(t1)) sprintf('title = %s', encodeString(t1, quote = '"')),
        if (nzchar(t2)) sprintf('subtitle = %s', encodeString(t2, quote = '"'))
      )
      lines <- c(lines, sprintf("  labs(%s) +", paste(lab_parts, collapse = ", ")))
    }
    lines <- c(lines, "  theme_minimal()")
    paste(c("library(ggplot2)", "", lines), collapse = "\n")
  }
  switch(
    tab,
    bar = {
      req(nzchar(input$bar_x %||% ""))
      grp <- if (!is.null(input$bar_group) && input$bar_group != "__none__") sprintf(", fill = %s", sym_col(input$bar_group)) else ""
      pos <- if (!is.null(input$bar_group) && input$bar_group != "__none__") sprintf(', position = "%s"', input$bar_position %||% "stack") else ""
      if (isTRUE(input$pre_count) && nzchar(input$bar_y %||% "")) {
        base <- c(sprintf("ggplot(df, aes(x = %s, y = %s%s)) +", sym_col(input$bar_x), sym_col(input$bar_y), grp),
                  sprintf("  geom_col(%s) +", sub("^, ", "", pos)))
      } else {
        base <- c(sprintf("ggplot(df, aes(x = %s%s)) +", sym_col(input$bar_x), grp),
                  sprintf("  geom_bar(%s) +", sub("^, ", "", pos)))
      }
      if (!is.numeric(df0()[[input$bar_x]]) && !inherits(df0()[[input$bar_x]], c("Date", "POSIXt"))) {
        ordered <- classroom_bar_data(df0(), input$bar_x,
          if (isTRUE(input$pre_count)) input$bar_y, input$bar_order)
        key <- encodeString(input$bar_x, quote = '"')
        levels.code <- paste(encodeString(levels(ordered[[input$bar_x]]), quote = '"'), collapse = ", ")
        base <- c(sprintf("df[[%s]] <- factor(df[[%s]], levels = c(%s))", key, key, levels.code), base)
      }
      add_extras(base, input$bar_facet)
    },
    hist = {
      req(nzchar(input$hist_x %||% ""))
      grp <- if (!is.null(input$hist_group) && input$hist_group != "__none__") sprintf(", fill = %s", sym_col(input$hist_group)) else ""
      base <- c(sprintf("ggplot(df, aes(x = %s%s)) +", sym_col(input$hist_x), grp),
                sprintf("  geom_histogram(bins = %d, color = \"white\") +", input$hist_bins %||% 10L))
      add_extras(base, input$hist_facet)
    },
    density = {
      req(nzchar(input$den_x %||% ""))
      grp <- if (!is.null(input$den_group) && input$den_group != "__none__") sprintf(", color = %s", sym_col(input$den_group)) else ""
      base <- c(sprintf("ggplot(df, aes(x = %s%s)) +", sym_col(input$den_x), grp),
                "  geom_density() +")
      add_extras(base, input$den_facet)
    },
    line = {
      req(nzchar(input$line_x %||% ""), nzchar(input$line_y %||% ""))
      grp <- if (!is.null(input$line_group) && input$line_group != "__none__") {
        sprintf(", color = %s, group = %s", sym_col(input$line_group), sym_col(input$line_group))
      } else ", group = 1"
      base <- c(sprintf("ggplot(df, aes(x = %s, y = %s%s)) +", sym_col(input$line_x), sym_col(input$line_y), grp),
                "  geom_line() +")
      add_extras(base, input$line_facet)
    },
    pie = {
      req(nzchar(input$pie_x %||% ""))
      sprintf(
        "library(dplyr)\nlibrary(plotly)\n\ndf %%>%%\n  count(label = %s, sort = TRUE) %%>%%\n  plot_ly(labels = ~label, values = ~n, type = \"pie\")",
        sym_col(input$pie_x)
      )
    },
    point = {
      req(nzchar(input$point_x %||% ""), nzchar(input$point_y %||% ""))
      grp <- if (!is.null(input$point_group) && input$point_group != "__none__") sprintf(", color = %s", sym_col(input$point_group)) else ""
      base <- c(sprintf("ggplot(df, aes(x = %s, y = %s%s)) +", sym_col(input$point_x), sym_col(input$point_y), grp),
                "  geom_point() +",
                if (isTRUE(input$point_smooth)) '  geom_smooth(method = "lm", se = FALSE) +')
      add_extras(base, input$point_facet)
    },
    box = {
      req(nzchar(input$box_x %||% ""), nzchar(input$box_y %||% ""))
      grp <- if (!is.null(input$box_group) && input$box_group != "__none__") sprintf(", fill = %s", sym_col(input$box_group)) else ""
      base <- c(sprintf("ggplot(df, aes(x = %s, y = %s%s)) +", sym_col(input$box_x), sym_col(input$box_y), grp),
                "  geom_boxplot() +")
      add_extras(base, input$box_facet)
    },
    compare = if (identical(input$comparison, "weights")) {
      paste("library(dplyr)", "library(ggplot2)",
        "d <- filter(df, !is.na(personality), is.finite(weight_kg))",
        "m <- summarise(d, weight_kg = mean(weight_kg), .by = personality)",
        "ggplot(d, aes(weight_kg, personality)) + geom_point() +",
        "  geom_point(data = m, shape = 18, colour = 'orange', size = 4)", sep = "\n")
    } else paste("library(dplyr)", "library(ggplot2)",
      "d <- filter(df, !is.na(personality), !is.na(neutered))",
      "p <- ggplot(d, aes(y = personality, fill = factor(neutered)))",
      "cowplot::plot_grid(p + geom_bar(), p + geom_bar(position = 'fill'))", sep = "\n")
  )
})
