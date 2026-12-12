# Main UI: bslib page_navbar. Content-heavy pages live in their own files
# (ui-stats.R, ui-ai-training.R, ui-ai-pages.R); the quiz and per-dataset
# cleaning UIs come from mod-quiz.R and mod-cleaning.R.

source("R/ai-lab.R", local = TRUE, encoding = "UTF-8")

# ---- Home ---------------------------------------------------------------------

home_nav_box <- function(target, ...) {
  js <- sprintf("Shiny.setInputValue('home_jump', '%s', {priority: 'event'})", target)
  htmltools::bindFillRole(
    div(
      class = "nav-card-clickable",
      role = "button",
      tabindex = "0",
      onclick = js,
      onkeydown = sprintf("if (event.key === 'Enter' || event.key === ' ') { event.preventDefault(); %s; }", js),
      value_box(...)
    ),
    container = TRUE,
    item = TRUE
  )
}

dataset_cleaning_tabs <- function(ui_ds1, ui_ds2) {
  div(
    class = "dataset-switcher",
    navset_pill(
      nav_panel("Dataset 1", ui_ds1),
      nav_panel("Dataset 2", ui_ds2)
    )
  )
}

ui_home <- page_wrap(
  layout_columns(
    col_widths = c(8, 4),
    card(
      class = "hero-card",
      card_body(
        h1("A Journey of Data Science"),
        p(class = "lead", "I am also a cat person."),
        p("Imagine opening a cat café. Some cats enjoy meeting guests and others prefer a quiet corner. Could age, size, weight or neuter status help us understand their personalities?"),
        p("Case 1 records the cats’ measurements. Case 2 records their personalities. Start in Import, inspect both tables, then join them by ID."),
        div(
          class = "d-flex gap-2 mt-3 flex-wrap align-items-center",
          actionButton(
            "hero_quickstart",
            "Start the guided café lesson",
            icon = icon("play"),
            class = "btn btn-light hero-cta-primary"
          ),
          actionButton("own_data", "Use my data", icon = icon("file-import"), class = "btn-outline-light"),
          actionButton("start_teaching", "Teach a class", icon = icon("chalkboard-user"), class = "btn-outline-light")
        ),
        div(class = "d-flex gap-3 mt-2",
          tags$a(
            icon("download"), "Download datasets",
            href = "datasets.zip",
            download = NA,
            class = "text-white small"
          ),
          tags$a(
            icon("envelope"), "Contact Shanlong",
            href = "mailto:dings@who.int",
            class = "text-white small"
          )
        )
      )
    ),
    card(
      app_img("0-maomi.jpg", alt = "The teacher cat"),
      card_footer("Your instructor is ready. 🐱")
    )
  ),
  card(
    card_header("The data science workflow"),
    div(class = "cafe-path", lapply(c("Import", "Missing data", "Outliers", "Text", "Merge", "Visualize", "AI safety"),
      function(page) lesson_jump(page, page, "btn btn-outline-primary"))),
    card_footer("Follow one question from the two tables to a chart, then challenge an AI claim.")
  ),
  layout_columns(
    col_widths = c(4, 4, 4),
    home_nav_box(
      "Import",
      title = "Import",
      value = "2 files",
      showcase = icon("file-import"),
      theme = "primary",
      p("Upload your own Excel/CSV files or load the example data.")
    ),
    home_nav_box(
      "Missing data",
      title = "Clean",
      value = "4 skills",
      showcase = icon("broom"),
      theme = "success",
      p("Missing data, outliers, text, and merging.")
    ),
    home_nav_box(
      "Visualize",
      title = "Visualize",
      value = "7 charts",
      showcase = icon("chart-column"),
      theme = "warning",
      p("Bar, histogram, density, line, pie, scatter, and box.")
    ),
    home_nav_box(
      "Describing data",
      title = "Statistics",
      value = "4 topics",
      showcase = icon("chart-line"),
      theme = "info",
      p("Describing data, the normal distribution, t-tests, and regression.")
    ),
    home_nav_box(
      "AI safety",
      title = "AI skills",
      value = "5 pages",
      showcase = icon("robot"),
      theme = "danger",
      p("Try four AI tasks, choose a prompting level and check the results.")
    ),
    home_nav_box(
      "Quiz",
      title = "Quiz",
      value = paste(length(quiz_questions), "questions"),
      showcase = icon("graduation-cap"),
      theme = "secondary",
      p("Pick the topics for your session and test yourself.")
    )
  )
)

# ---- Import ------------------------------------------------------------------

ui_import <- navset_card_tab(
  nav_panel(
    "Practise",
    tags$details(id = "upload-panel", open = NA, class = "lab-notes",
      tags$summary("Load or replace tables"),
    card(
      card_header("📂 Upload your data files"),
      markdown(paste(
        "- 📝 Please upload one or two Excel/CSV files.",
        "- 📄 Choose a worksheet and review the first rows before applying.",
        "- 🤝 If you don't need to merge data, uploading one file is enough.",
        "- 🐱 No file at hand? Use the **example data** buttons.",
        sep = "\n"
      ))
    ),
    layout_columns(
      col_widths = c(6, 6),
      cleaningImportUI("ds1", "Dataset 1"),
      cleaningImportUI("ds2", "Dataset 2")
    )),
    navset_card_tab(
      nav_panel("Dataset 1", cleaningPreviewUI("ds1")),
      nav_panel("Dataset 2", cleaningPreviewUI("ds2"))
    )
  ),
  nav_panel("Background", md_page("background-import.md")),
  nav_panel("Issues", md_page("background-import-issues.md"))
)

# ---- Cleaning pages -----------------------------------------------------------

ui_missing <- navset_card_tab(
  nav_panel("Practise", dataset_cleaning_tabs(cleaningMissingUI("ds1"), cleaningMissingUI("ds2"))),
  nav_panel("Background", md_page("background-missing.md")),
  nav_panel("Type", md_page("background-missing-type.md")),
  nav_panel("Methodology", md_page("background-missing-methodology.md"),
    accordion(open = FALSE, accordion_panel("Multiple imputation", miUI("mi"))))
)

ui_outliers <- navset_card_tab(
  nav_panel("Practise", dataset_cleaning_tabs(cleaningOutlierUI("ds1"), cleaningOutlierUI("ds2"))),
  nav_panel("Background", md_page("background-outlier.md")),
  nav_panel("Detect", md_page("background-outlier-detect.md")),
  nav_panel("Handle", md_page("background-outlier-handle.md"),
    accordion(open = FALSE, accordion_panel("Check the original records for Case 1",
      p("The café records give Trevor (a30) a length of 50 cm and Stanley (a08) a weight of 5.6 kg. Compare these with Case 1 before choosing a cleaning method."))))
)

ui_text <- navset_card_tab(
  nav_panel("Practise", dataset_cleaning_tabs(cleaningTextUI("ds1"), cleaningTextUI("ds2"))),
  nav_panel("Background", md_page("background-text.md"))
)

join.names <- data.frame(ID = c("A1", "A2"), name = c("Momo", "Mimi"))
join.weights <- data.frame(ID = c("A1", "A3"), weight_kg = c(4.2, 5.1))

ui_merge <- navset_card_tab(
  nav_panel(
    "Practise",
    accordion(
      open = FALSE,
      accordion_panel("Preview: dataset 1", DTOutput("df1_pre_merge")),
      accordion_panel("Preview: dataset 2", DTOutput("df2_pre_merge"))
    ),
    card(
      class = "merge-controls", fill = FALSE,
      card_body(fillable = FALSE,
        div(class = "row g-3",
          div(class = "col-sm-6",
            selectizeInput(
              "key1", "Please select the keys in order for dataset 1:",
              choices = NULL, multiple = TRUE, width = "100%"
            )
          ),
          div(class = "col-sm-6",
            selectizeInput(
              "key2", "Please select the keys in order for dataset 2:",
              choices = NULL, multiple = TRUE, width = "100%"
            )
          )
        ),
        div(class = "row g-3 align-items-end mt-1",
          div(class = "col-sm-6",
            selectInput(
              "join", "Please select a join method:",
              choices = paste0(c("left", "right", "inner", "full"), "_join"),
              selected = "left_join", width = "100%"
            )
          ),
          div(class = "col-sm-6 d-flex flex-wrap gap-2",
            actionButton("action_merge", "Preview join", class = "btn-primary"),
            actionButton("apply_merge", "Apply merging to dataset"),
            uiOutput("compare_shortcut", inline = TRUE)
          )
        )
      )
    ),
    card(
      card_header("Merged result"),
      uiOutput("merge_audit_ui"),
      DTOutput("df_merged"),
      code_preview_drawer("merge_code")
    )
  ),
  nav_panel("Background", md_page("background-merging.md")),
  nav_panel("Methodology",
    h3("Two small tables, four joins"),
    p("Only A1 appears in both tables. Predict which IDs each join keeps. These practice values are separate from the two Excel files."),
    layout_columns(col_widths = c(6, 6),
      div(h4("Left table: names"), teach_table(join.names)),
      div(h4("Right table: weights (kg)"), teach_table(join.weights))
    ),
    radioButtons("example_join", "Choose a join to see its result",
      choices = c("left_join", "right_join", "inner_join", "full_join"), inline = TRUE),
    uiOutput("example_join_result"),
    p("NA means the other table has no record for that ID."),
    md_page("background-merging-methodology.md")
  )
)

# ---- Visualization -------------------------------------------------------------

vis_select <- function(id, label) {
  selectInput(id, label, choices = NULL, selected = NULL)
}

ui_visualize <- layout_sidebar(
  sidebar = sidebar(
    id = "chart_options",
    width = 300,
    title = "Global options",
    radioButtons(
      "vis_dataset",
      "Dataset to visualize:",
      choices = c("Dataset 1" = "ds1", "Dataset 2" = "ds2", "Merged" = "merged"),
      selected = "ds1"
    ),
    p(class = "text-muted small", "Please clean your data before visualization. :-)"),
    checkboxInput("flip", "Do you want to flip the graph?", value = FALSE),
    textInput("title", "Please set a graph title:"),
    textInput("subtitle", "Please set a graph subtitle:")
  ),
  accordion(
    open = FALSE,
    accordion_panel("Current dataset used for visualization", DTOutput("df_vis"))
  ),
  navset_card_pill(
    id = "chart_tab",
    nav_panel(
      "Background",
      navset_underline(
        nav_panel("History", md_page("background-vis.md")),
        nav_panel("Type", md_page("background-vis-type.md")),
        nav_panel("Principles", md_page("background-vis-principles.md"))
      )
    ),
    nav_panel(
      "Bar chart", value = "bar",
      accordion(
        open = FALSE,
        accordion_panel("Principles of bar charts", md_page("principle-bar.md"))
      ),
      layout_columns(
        col_widths = c(4, 4, 4),
        div(
          vis_select("bar_x", "Please select x-axis:"),
          conditionalPanel(
            condition = "input.pre_count",
            vis_select("bar_y", "Please select y-axis:")
          )
        ),
        div(
          vis_select("bar_group", "Please select grouped variable:"),
          vis_select("bar_facet", "Please select faceted variable:")
        ),
        div(
          checkboxInput("pre_count", "Use pre-counted data?", value = FALSE),
          radioButtons("bar_order", "Category order",
            choices = c("Data order" = "default", "High to low" = "descending", "Low to high" = "ascending")),
          helpText("Sort categories to compare size. Keep the natural order for months or ordered grades."),
          selectInput(
            "bar_position",
            "Position of different groups:",
            choices = c("stack", "fill", "dodge"),
            selected = "stack"
          )
        )
      ),
      plotlyOutput("p_bar_col", height = "460px")
    ),
    nav_panel(
      "Histogram", value = "hist",
      layout_columns(
        col_widths = c(4, 4, 4),
        div(
          vis_select("hist_x", "Please select x-axis:"),
          sliderInput(
            "hist_bins",
            "Number of bins:",
            min = 1, max = 50, value = 10, step = 1
          )
        ),
        vis_select("hist_group", "Please select grouped variable:"),
        vis_select("hist_facet", "Please select faceted variable:")
      ),
      plotlyOutput("p_hist", height = "460px")
    ),
    nav_panel(
      "Density plot", value = "density",
      layout_columns(
        col_widths = c(4, 4, 4),
        vis_select("den_x", "Please select x-axis:"),
        vis_select("den_group", "Please select grouped variable:"),
        vis_select("den_facet", "Please select faceted variable:")
      ),
      plotlyOutput("p_den", height = "460px")
    ),
    nav_panel(
      "Line chart", value = "line",
      layout_columns(
        col_widths = c(4, 4, 4),
        div(
          vis_select("line_x", "Please select x-axis:"),
          vis_select("line_y", "Please select y-axis:")
        ),
        vis_select("line_group", "Please select grouped variable:"),
        vis_select("line_facet", "Please select faceted variable:")
      ),
      plotlyOutput("p_line", height = "460px")
    ),
    nav_panel(
      "Pie chart", value = "pie",
      layout_columns(
        col_widths = c(4),
        vis_select("pie_x", "Please select variable:")
      ),
      plotlyOutput("p_pie", height = "460px")
    ),
    nav_panel(
      "Scatterplot", value = "point",
      layout_columns(
        col_widths = c(4, 4, 4),
        div(
          vis_select("point_x", "Please select the x-axis:"),
          vis_select("point_y", "Please select the y-axis:")
        ),
        div(
          vis_select("point_group", "Please select the grouped variable:"),
          vis_select("point_facet", "Please select the faceted variable:")
        ),
        checkboxInput("point_smooth", "Do you want a regression line?", value = FALSE)
      ),
      plotlyOutput("p_point", height = "460px")
    ),
    nav_panel(
      "Box plot", value = "box",
      layout_columns(
        col_widths = c(4, 4, 4),
        div(
          vis_select("box_x", "Please select x-axis:"),
          vis_select("box_y", "Please select y-axis:")
        ),
        vis_select("box_group", "Please select the grouped variable:"),
        vis_select("box_facet", "Please select the faceted variable:")
      ),
      plotlyOutput("p_box", height = "460px")
    ),
    nav_panel("Compare charts", value = "compare",
      radioButtons("comparison", "Choose a comparison",
        choices = c("Counts and within-group percentages" = "shares",
                    "Mean weight and individual cats" = "weights"), inline = TRUE),
      conditionalPanel("input.comparison === 'shares'",
        p("Each bar represents one personality group. Its n counts cats with known neuter status. Which group has the most neutered cats? Which has the highest proportion?")),
      conditionalPanel("input.comparison === 'weights'",
        p("Each blue dot is one recorded weight. The diamond is the group mean. Compare the two panels before and after checking Stanley’s record.")),
      plotOutput("classroom_comparison", height = "470px")
    )
  ),
  conditionalPanel(
    "input.chart_tab && input.chart_tab !== 'Background'",
    code_preview_drawer("vis_code", label = "Show example R code for this chart")
  ),
  conditionalPanel("input.chart_tab && input.chart_tab !== 'Background'",
    accordion(id = "report_panel", open = FALSE, accordion_panel("Communicate your finding", value = "finding",
      p("Use the chart on this tab. Write what it shows and one limit on what you can conclude."),
      textAreaInput("chart_finding", "One finding", width = "100%"),
      textAreaInput("chart_limitation", "One limitation", width = "100%"),
      uiOutput("report_link")))
  )
)

ui <- page_navbar(
  id = "main-nav",
  title = tags$span(
    tags$img(src = "cata-cats.png", class = "navbar-logo", width = 48, height = 48,
      alt = "Two silver tabby cats, one sleepy and one alert"),
    "A Journey of Data Science"
  ),
  window_title = "A Journey of Data Science",
  theme = app_theme,
  fillable = FALSE,
  header = tagList(
    useBusyIndicators(),
    tags$head(
      tags$link(rel = "icon", type = "image/png", href = "cata-cats.png"),
      # The ?v= query busts browser caches when the stylesheet changes;
      # bump it together with meaningful CSS edits.
      tags$link(rel = "stylesheet", href = "custom.css?v=cat-classroom-4"),
      tags$script(src = "i18n/interface.js?v=cat-classroom-4", defer = NA)
    ),
    conditionalPanel("input.teach", div(class = "teaching-bar",
      lesson_jump("Import", "Import", "btn btn-sm btn-outline-primary"),
      lesson_jump("Outliers", "Outliers", "btn btn-sm btn-outline-primary"),
      lesson_jump("Merge", "Merge", "btn btn-sm btn-outline-primary"),
      lesson_jump("Visualize", "Visualize", "btn btn-sm btn-outline-primary"),
      lesson_jump("AI safety", "AI lab", "btn btn-sm btn-outline-primary"),
      lesson_jump("Quiz", "Quiz", "btn btn-sm btn-outline-primary"),
      actionButton("reset_demo", "Reset café examples", class = "btn-sm btn-outline-secondary"))),
    conditionalPanel("['Describing data','Normal distribution','t-test','Regression'].includes(input['main-nav'])",
      div(class = "fixed-data", "These demonstrations use fixed teaching data. Your uploaded tables stay unchanged.")),
    conditionalPanel(
      condition = "['Import','Missing data','Outliers','Text','Merge','Visualize'].includes(input['main-nav'])",
      div(class = "page-wrap status-strip-wrap", uiOutput("dataset_status_bar"), uiOutput("cafe_guide"))
    )
  ),
  nav_panel("Home", ui_home, icon = icon("house")),
  nav_panel("Import", page_wrap(ui_import), icon = icon("file-import")),
  nav_menu(
    "Cleaning",
    icon = icon("broom"),
    nav_panel("Missing data", page_wrap(ui_missing), icon = icon("circle-question")),
    nav_panel("Outliers", page_wrap(ui_outliers), icon = icon("bullseye")),
    nav_panel("Text", page_wrap(ui_text), icon = icon("eraser")),
    nav_panel("Merge", page_wrap(ui_merge), icon = icon("object-group"))
  ),
  nav_panel("Visualize", page_wrap(ui_visualize), icon = icon("chart-column")),
  nav_menu(
    "Statistics",
    icon = icon("chart-line"),
    nav_panel("Describing data", page_wrap(ui_stats_describe)),
    nav_panel("Normal distribution", page_wrap(ui_stats_normal)),
    nav_panel("t-test", page_wrap(ui_stats_ttest)),
    nav_panel("Regression", page_wrap(ui_stats_regression))
  ),
  nav_menu(
    "AI",
    icon = icon("robot"),
    nav_panel("AI safety", page_wrap(lab_safety), icon = icon("shield-halved")),
    nav_panel("Prompting levels", page_wrap(lab_prompt), icon = icon("layer-group")),
    nav_panel("AI-assisted analysis", page_wrap(lab_weights), icon = icon("magnifying-glass-chart")),
    nav_panel("Four AI tasks", page_wrap(lab_claim), icon = icon("list-check")),
    nav_panel("When AI gets it wrong", page_wrap(lab_method), icon = icon("triangle-exclamation"))
  ),
  nav_panel("Quiz", quizUI("quiz"), icon = icon("clipboard-check")),
  nav_spacer(),
  nav_item(div(class = "teach-toggle", checkboxInput("teach", "Teach", width = "auto"))),
  nav_panel(
    title = tagList(icon("circle-info"), tags$span(class = "cata-credits-label", "Credits")),
    value = "Credits",
    page_wrap(md_page("image-credits.md"))
  ),
  nav_item(tags$button(type = "button", id = "cata-language-switch",
    class = "nav-link cata-language-switch", `data-default` = getOption("cataScience.language", "auto"),
    `aria-label` = "Switch language / 切换语言", "中文 / English")),
  nav_item(
    tags$a(
      icon("envelope"),
      tags$span(class = "cata-contact-label", "dings@who.int"),
      href = "mailto:dings@who.int",
      `aria-label` = "dings@who.int", title = "dings@who.int",
      class = "nav-link"
    )
  )
)
