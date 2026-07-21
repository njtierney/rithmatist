#' Create a course book project
#'
#' Scaffolds a Quarto book set up to publish to GitHub Pages: project files, a
#' `DESCRIPTION`, a CC BY-NC-SA 4.0 licence, the publish workflow, and a starter
#' `schedule.md` for [draft_book()] to read.
#'
#' This automates the sequence described in
#' <https://www.njtierney.com/posts/2026-07-09-put-course-online/>. Two steps
#' remain manual and are reported at the end: pushing to GitHub, and ticking
#' "Use your GitHub Pages website" in the repository's About section.
#'
#' @param path Directory to create. Its basename becomes the project name.
#' @param title Course title, used in `_quarto.yml` and `DESCRIPTION`.
#' @param author Author name.
#' @param open Open the new project in RStudio or Positron?
#'
#' @return Invisibly, the path to the project.
#' @export
#'
#' @examples
#' path <- file.path(withr::local_tempdir(), "my-course")
#' create_course_book(path, title = "My Course", open = FALSE)
#' list.files(path, all.files = TRUE, no.. = TRUE)
create_course_book <- function(path,
                               title = NULL,
                               author = NULL,
                               open = rlang::is_interactive()) {
  name <- basename(path)
  title <- title %||% name
  author <- author %||% "Your Name"

  create_course_project(path, open = FALSE)

  write_template(path, "_quarto.yml", book_quarto_yml(title, author))
  write_template(path, "index.qmd", book_index())
  write_template(path, "schedule.md", starter_schedule())
  write_template(path, "README.md", book_readme(title))
  write_template(path, "DESCRIPTION", course_description(name, title, author))
  write_template(path, "LICENSE", ccbyncsa_licence(author))
  write_workflow(path, "quarto-publish-book.yml")

  cli::cli_alert_success("Created course book at {.path {path}}.")
  cli::cli_bullets(c(
    "*" = "Edit {.file schedule.md}, then run {.run rithmatist::draft_book()}.",
    "*" = "Push to GitHub, then tick {.emph Use your GitHub Pages website} in the About section."
  ))

  maybe_open(path, open)
  invisible(path)
}

#' Create a course slides project
#'
#' Scaffolds a sibling repository for revealjs decks, one per book chapter.
#'
#' Slides live in their own repository rather than beside the book, because
#' Quarto book projects cannot render revealjs at all — the format is silently
#' dropped. Keeping them separate also lets the book stay a book project with
#' full PDF output. See `design/book-slides-research.md`.
#'
#' @inheritParams create_course_book
#' @param path Directory to create.
#'
#' @return Invisibly, the path to the project.
#' @export
#'
#' @examples
#' path <- file.path(withr::local_tempdir(), "my-course-slides")
#' create_course_slides(path, title = "My Course", open = FALSE)
#' list.files(path)
create_course_slides <- function(path,
                                 title = NULL,
                                 author = NULL,
                                 open = rlang::is_interactive()) {
  name <- basename(path)
  title <- title %||% name
  author <- author %||% "Your Name"

  create_course_project(path, open = FALSE)

  write_template(path, "_quarto.yml", slides_quarto_yml(title, author))
  write_template(path, "README.md", slides_readme(title))
  write_template(path, "DESCRIPTION", course_description(name, title, author))
  write_template(path, "LICENSE", ccbyncsa_licence(author))
  write_workflow(path, "quarto-publish-slides.yml")

  cli::cli_alert_success("Created course slides at {.path {path}}.")
  cli::cli_bullets(c(
    "*" = "Draft decks from your chapters with {.run rithmatist::draft_slides()}.",
    "*" = "Check they're still in step with {.run rithmatist::check_slides_sync()}."
  ))

  maybe_open(path, open)
  invisible(path)
}

#' Create a course exercises project
#'
#' Scaffolds the repository students download with [usethis::use_course()]: a
#' working project with one numbered directory per chapter, plus a place for
#' data.
#'
#' Exercises stay in their own repository rather than being folded into the
#' book. They are a working environment — a local project with data and files
#' students edit — which a rendered book chapter cannot be.
#'
#' @inheritParams create_course_book
#' @param path Directory to create.
#' @param schedule Optional path to a `schedule.md`. When given, one numbered
#'   exercise directory is created per chapter, matching the book's spine.
#'
#' @return Invisibly, the path to the project.
#' @export
#'
#' @examples
#' path <- file.path(withr::local_tempdir(), "my-course-exercises")
#' schedule <- system.file("extdata", "schedule.md", package = "rithmatist")
#' create_course_exercises(path, schedule = schedule, open = FALSE)
#' list.files(file.path(path, "exercises"))
create_course_exercises <- function(path,
                                    title = NULL,
                                    author = NULL,
                                    schedule = NULL,
                                    open = rlang::is_interactive()) {
  name <- basename(path)
  title <- title %||% name
  author <- author %||% "Your Name"

  create_course_project(path, open = FALSE)

  dir.create(file.path(path, "exercises"), showWarnings = FALSE)
  dir.create(file.path(path, "data"), showWarnings = FALSE)

  slugs <- character()
  if (!is.null(schedule)) {
    slugs <- chapter_slugs(schedule)
    for (i in seq_along(slugs)) {
      exercise <- sprintf("%02d-%s", i, slugs[i])
      dir.create(file.path(path, "exercises", exercise), showWarnings = FALSE)
      write_template(
        path,
        file.path("exercises", exercise, paste0(exercise, ".qmd")),
        c(paste("#", slugs[i]), "", "TODO: exercise.")
      )
    }
    cli::cli_alert_success("Created {length(slugs)} exercise director{?y/ies}.")
  }

  write_template(path, "README.md", exercises_readme(title, name, author))
  write_template(path, "LICENSE", ccbyncsa_licence(author))

  cli::cli_alert_success("Created course exercises at {.path {path}}.")
  cli::cli_bullets(c(
    "*" = "Students download this with {.code usethis::use_course()} once it's on GitHub."
  ))

  maybe_open(path, open)
  invisible(path)
}

# Shared scaffolding ----------------------------------------------------------

create_course_project <- function(path, open = FALSE) {
  usethis::create_project(path, open = open, rstudio = TRUE)

  # create_project() scaffolds R/ for code. A course project holds documents,
  # so an empty R/ is just noise.
  unlink(file.path(path, "R"), recursive = TRUE)

  write_template(
    path,
    ".gitignore",
    readLines(rithmatist_template("gitignore-course"), warn = FALSE)
  )
  invisible(path)
}

write_template <- function(path, file, lines) {
  target <- file.path(path, file)
  dir.create(dirname(target), recursive = TRUE, showWarnings = FALSE)
  writeLines(lines, target)
  invisible(target)
}

write_workflow <- function(path, template) {
  write_template(
    path,
    file.path(".github", "workflows", "quarto-publish.yml"),
    readLines(rithmatist_template(template), warn = FALSE)
  )
}

rithmatist_template <- function(name) {
  system.file("templates", name, package = "rithmatist", mustWork = TRUE)
}

maybe_open <- function(path, open) {
  if (isTRUE(open)) {
    usethis::proj_activate(path)
  }
  invisible(path)
}

`%||%` <- function(x, y) if (is.null(x)) y else x

# File contents ---------------------------------------------------------------

book_quarto_yml <- function(title, author) {
  c(
    "project:",
    "  type: book",
    "  output-dir: docs",
    "",
    "book:",
    paste0('  title: "', title, '"'),
    paste0('  author: "', author, '"'),
    paste0('  date: "', format(Sys.Date(), "%d/%m/%Y"), '"'),
    "  page-navigation: true",
    "  search: true",
    "  chapters:",
    '    - "index.qmd"',
    "",
    "format:",
    "  html:",
    "    theme:",
    "      - cosmo",
    "    code-copy: true",
    "    code-overflow: wrap",
    "    toc: true",
    "  pdf:",
    "    documentclass: scrreprt"
  )
}

slides_quarto_yml <- function(title, author) {
  c(
    "project:",
    "  type: default",
    "  output-dir: docs",
    "",
    "format:",
    "  revealjs:",
    "    theme: default",
    "    slide-number: true",
    "    chalkboard: true",
    "    code-copy: true",
    "    code-overflow: wrap",
    "",
    paste0('author: "', author, '"'),
    "",
    paste0("# Slides for: ", title)
  )
}

book_index <- function() {
  c(
    "# Welcome {.unnumbered}",
    "",
    "TODO: what this course is, and who it is for.",
    "",
    "{{< include schedule.md >}}"
  )
}

starter_schedule <- function() {
  c(
    "# Schedule",
    "",
    "## First Chapter",
    "",
    "- A section",
    "- Another section",
    "",
    "## Second Chapter",
    "",
    "- A section",
    "- Another section"
  )
}

book_readme <- function(title) {
  c(
    paste("#", title),
    "",
    "## Details",
    "",
    "TODO: the hook. What is this course, in a couple of sentences?",
    "",
    "## Prerequisites",
    "",
    "TODO: what participants need installed and what they should already know.",
    "",
    "## Learning outcomes",
    "",
    "TODO: what participants will be able to do afterwards.",
    "",
    "## Schedule",
    "",
    "TODO: hourly breakdown."
  )
}

slides_readme <- function(title) {
  c(
    paste("#", title, "- slides"),
    "",
    "Slide decks for the course, one per chapter.",
    "",
    "These are drafted from the book's chapters with",
    "`rithmatist::draft_slides()`, which carries across headings and code but",
    "not prose - slide text is written by hand.",
    "",
    "To check the decks are still in step with the book:",
    "",
    "``` r",
    'rithmatist::check_slides_sync(book = "../course-book", slides = ".")',
    "```"
  )
}

exercises_readme <- function(title, name, author) {
  c(
    paste("#", title, "- exercises"),
    "",
    "Exercises for the course. Download them into your own machine with:",
    "",
    "``` r",
    paste0('usethis::use_course("', tolower(gsub("[^A-Za-z]", "", author)), "/", name, '")'),
    "```",
    "",
    "This gives you a project with one directory per chapter, which you work",
    "in locally as we go.",
    "",
    "## Structure",
    "",
    "- `exercises/` - one numbered directory per chapter",
    "- `data/` - datasets used across the exercises"
  )
}

ccbyncsa_licence <- function(author) {
  c(
    "Attribution-NonCommercial-ShareAlike 4.0 International (CC BY-NC-SA 4.0)",
    "",
    paste0("Copyright (c) ", format(Sys.Date(), "%Y"), " ", author),
    "",
    "You are free to share and adapt this material, provided you give",
    "appropriate credit, do not use it commercially, and distribute any",
    "derivative works under the same licence.",
    "",
    "Full licence text:",
    "https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode"
  )
}

course_description <- function(name, title, author) {
  parts <- strsplit(trimws(author), "\\s+")[[1]]
  given <- parts[1]
  family <- if (length(parts) > 1) paste(parts[-1], collapse = " ") else ""

  c(
    paste0("Package: ", gsub("[^A-Za-z0-9.]", "", name)),
    paste0("Title: ", title),
    "Version: 0.0.0.9000",
    "Authors@R: ",
    paste0(
      '    person("', given, '", "', family, '", role = c("aut", "cre"))'
    ),
    paste0("Description: Course materials for ", title, "."),
    "License: CC BY-NC-SA 4.0 + file LICENSE",
    "Encoding: UTF-8",
    "Language: en-GB"
  )
}
