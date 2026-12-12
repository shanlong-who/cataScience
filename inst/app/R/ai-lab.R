# The cases use fixed teaching examples. No external model or account is needed.
lesson_jump <- function(target, label, class = "btn btn-primary") {
  tags$button(type = "button", class = class, value = target,
    onclick = "Shiny.setInputValue('home_jump', this.value, {priority:'event'})", label)
}

ai_case <- function(number, question, evidence, prompt, choices, feedback, correct,
                    discussion, target, reading) {
  key <- paste0("lab", number)
  div(class = "ai-lab",
    div(class = "lab-kicker", sprintf("%02d / 05", number),
      span("AI lab · Practice responses · No account needed")),
    h2(question),
    div(class = "lab-columns",
      div(class = "lab-evidence", evidence),
      tags$form(onsubmit = "return false",
        tags$fieldset(tags$legend(prompt),
          lapply(seq_along(choices), function(i) {
            id <- paste0(key, "-", i)
            tagList(tags$input(type = "radio", name = key, id = id, value = i),
              tags$label(`for` = id, tags$b(LETTERS[i]), span(choices[i])),
              div(class = if (i == correct) "lab-answer right" else "lab-answer",
                role = "status", strong(if (i == correct) "Good call." else "Look again."),
                " ", span(feedback[i])))
          })),
        tags$button(type = "reset", class = "btn btn-link", "Clear choice"))),
    div(class = "lab-footer",
      tags$details(tags$summary("Discussion prompt"), p(discussion)),
      lesson_jump(target, if (number == 5) "Go to quiz" else "Next case")),
    tags$details(class = "lab-notes", tags$summary("Explore the full lesson"), reading))
}

lab_safety <- ai_case(1,
  "What can you share with an AI assistant?",
  tagList(app_img("0-maomi.jpg", alt = "Two café cats"),
    p("You need R code to join two cat tables. What does the assistant need to know?")),
  "Choose the smallest useful input.",
  c("The full workbook and staff notes",
    "Column names and two invented rows",
    "A screenshot of the original records"),
  c("Leave unrelated notes out of the request.",
    "Check tool permissions and use invented examples to demonstrate the key.",
    "Screenshots can reveal unrelated details."), 2,
  "Would removing names always be enough? Give an example.",
  "Prompting levels", md_page("ai-safety.md"))

lab_prompt <- ai_case(2,
  "Which prompt makes the result easier to check?",
  tagList(h4("Measurements"), tags$code("id · weight_kg · neutered"),
    h4("Personality"), tags$code("id · personality"),
    p("Three cats have missing weights. All 31 have a known neuter status.")),
  "Find the group with the highest neutering rate.",
  c("Find the group with the most cats.",
    "Drop all incomplete rows before calculating rates.",
    "Join by ID. Show neutered and known status counts in each group."),
  c("Group size alone cannot give a rate.",
    "Dropping cats with missing weight changes an unrelated denominator.",
    "Check repeated keys and unmatched rows before ranking the groups."), 3,
  "How would you improve the prompt if some cats had unknown status?",
  "AI-assisted analysis", ui_ai_prompting)

lab_weights <- ai_case(3,
  "Would you publish this average?",
  tagList(h4("AI draft · Playful cats"),
    h3("Mean weight is 10.54 kg."),
    div(class = "lab-numbers", lapply(c(1.8, 4.1, 4.5, 4.7, 4.8, 5.2, 5.9, 7.9, 56),
      function(x) span(class = if (x == 56) "suspect", sprintf("%.1f", x)))),
    p("Nine weights in kg. Two cats have missing weights.")),
  "What would you do first?",
  c("Check Stanley’s record in the café register.",
    "Move the decimal point because 56 looks wrong.",
    "Delete all unusually large values."),
  c("The register confirms 5.6 kg. The mean for the same nine cats falls to 4.94 kg. Document the correction.",
    "A decimal error is a hypothesis. Verify the source first.",
    "Investigate the flag before changing the sample."), 1,
  "For all 28 recorded weights, filling before verification uses 6.55 kg. After verification it uses 4.75 kg. What happens to the three filled cells?",
  "Four AI tasks", ui_ai_training)

cat_dots <- function(label, n) {
  div(class = "lab-group", strong(label),
      div(class = "lab-dots", role = "img", `aria-label` = sprintf("4 / %d", n),
        lapply(seq_len(n), function(i) span(class = if (i <= 4) "filled"))))
}
lab_claim <- ai_case(4,
  "Does the same count mean the same rate?",
  tagList(h4("AI draft"), h3("Both groups have the same neutering rate."),
    cat_dots("Aggressive", 7), cat_dots("Playful", 11),
    p("Each dot is one cat. Filled dots show neutered cats.")),
  "How would you edit this claim?",
  c("Keep it. Both groups have four neutered cats.",
    "Revise it. Compare 4/7 with 4/11.",
    "Conclude that neutering changes personality."),
  c("Four is the numerator. Count all dots in each row.",
    "Aggressive 57.1% and Playful 36.4%. These are small groups from one café.",
    "This observation cannot establish cause and effect."), 2,
  "Write one sentence with both fractions. Which other groups should you check?",
  "When AI gets it wrong", ui_ai_tasks)

lab_method <- ai_case(5,
  "Did service coverage improve by 44.8 points?",
  tagList(h4("UHC service coverage index · Teaching ID 17"),
    lapply(c(48, 92.8), function(x) div(class = "lab-measure",
      span(if (x == 48) "Estimate A" else "Estimate B"),
      strong(sprintf("%.1f", x)), div(tags$i(style = sprintf("width:%.1f%%", x))))),
    p("One record, two estimates. What would you verify before briefing a manager?")),
  "Choose the defensible statement.",
  c("Check the methods and years before describing a trend.",
    "Coverage improved by 44.8 percentage points.",
    "The methods agree because the paired test has p > 0.05."),
  c("A uses the old method and B the revised method. These are index points. The workbook contains no time column.",
    "The columns represent different methods. There is no time comparison.",
    "A test of the mean difference cannot establish individual agreement."), 1,
  "Across 28 pairs, differences range from −28.0 to +44.8. Why does that matter even with p = 0.069?",
  "Quiz", ui_ai_case)
