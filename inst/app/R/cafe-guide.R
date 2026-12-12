# Track evidence in the active café tables without enforcing one cleaning choice.
output$cafe_guide <- renderUI({
  req(guided(), demo1(), demo2(), !isTRUE(input$teach))
  page <- req(input[["main-nav"]])
  stages <- c("Import", "Missing data", "Outliers", "Text", "Merge", "Visualize")
  step <- match(page, stages)
  req(!is.na(step))
  d <- df1()
  aj <- applied.join()
  joined <- !is.null(aj) && keys_current(aj) &&
    audited_join(aj)$audit$matched_left_rows == 31 && nrow(joined_data(aj)) == 31
  comparing <- identical(input$chart_tab, "compare") && identical(input$vis_dataset, "merged")
  if (step == 6 && comparing && "finding" %in% input$report_panel) step <- 7
  question <- c("How many cats are in each table?",
    "Do missing weights matter for a neutering rate?",
    "Can Stanley weigh 56 kg?",
    "Do F and Female mean the same thing?",
    "Can you match every cat exactly once?",
    "Which group has the highest neutering rate?",
    "Explain one finding and one limitation.")
  hints <- c("Check both previews. The original tables each have 31 rows.",
    "All three missing cells are weights. Keep all cats for the rate. Check unusual weights before trying any imputation.",
    "Open Verify a source record. Check a08, weight_kg against the register. Also check a30, length_cm.",
    "Choose gender. Keep case and replace F with Female, then M with Male. Leave id unchanged.",
    "Preview a left join on id. Expect 31 matches, no extra rows and no unmatched IDs. If rows were removed, undo or restore the examples. Apply the join to continue.",
    "Use Compare charts with the merged table. Compare the two groups with four neutered cats.",
    "Calm has 6/8. Check 4/7 against 4/11. Open Communicate your finding below the chart and download your report.")
  checked <- c(nrow(d) == 31 && nrow(df2()) == 31,
    sum(is.na(d$weight_kg)) == 3 && !anyNA(d$neutered),
    any(d$id == "a08" & d$weight_kg == 5.6, na.rm = TRUE) &&
      any(d$id == "a30" & d$length_cm == 50, na.rm = TRUE),
    all(d$gender %in% c("Female", "Male")), joined, joined && comparing,
    joined && isTruthy(trimws(input$chart_finding %||% "")) &&
      isTruthy(trimws(input$chart_limitation %||% "")))
  target <- c("Missing data", "Outliers", "Text", "Merge", "Compare", "Compare", "AI safety")[step]
  if (step == 6 && comparing) target <- "Report"
  if (step >= 5 && !joined) target <- "Merge"
  div(class = "cafe-guide",
    div(strong(sprintf("%d / 7", step)), "  ", strong(question[step]),
      tags$details(tags$summary(if (checked[step]) "Check your reasoning" else "Show a hint"),
        p(hints[step]))),
    if (checked[step]) span(class = "check-ok", icon("check"), "Data check passed"),
    if (step != 5 || joined) lesson_jump(target, if (target == "Merge") "Go to merge" else
      if (target == "Compare") "Open comparison" else if (target == "Report") "Write a report" else if (step == 7) "AI lab" else "Next step"),
    actionButton("hide_guide", "Hide guide", class = "btn-sm btn-link"))
})
observeEvent(input$hide_guide, guided(FALSE), ignoreInit = TRUE)
