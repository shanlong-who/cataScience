# Keep the standalone report inside the current browser. The download attribute
# supplies the filename even when the browser cannot handle Shiny session URLs.
browser_report_link <- function(chart, finding, limitation, dataset) {
  path <- tempfile(fileext = ".html")
  on.exit(unlink(path), add = TRUE)
  label <- switch(dataset, ds1 = "Dataset 1", ds2 = "Dataset 2", merged = "Merged")
  write_classroom_report(path, chart, finding, limitation, label, cata_session_language())
  uri <- base64enc::dataURI(file = path, mime = "text/html")
  title <- cata_label("My data science report")
  tagList(
    tags$a(class = "btn btn-default", download = "cataScience-report.html",
      href = uri, icon("download"), cata_label("Download one-page HTML report")),
    tags$details(class = "mt-3",
      tags$summary(icon("eye"), " ", title),
      tags$iframe(title = title, src = uri, sandbox = "", loading = "lazy",
        style = "width:100%;height:70vh;border:1px solid #ccdce5;background:white;"))
  )
}
