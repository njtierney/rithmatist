#' Draft a single chapter
#'
#' Builds the markdown for one chapter: the title as a level-one heading, an
#' overview block, a questions block, then one heading per bullet.
#'
#' Exercises are attached to top-level (`##`) sections only. Sub-points sit
#' beneath their parent section and share its exercise.
#'
#' @param title Chapter title.
#' @param bullets Character vector of bullet lines, indentation intact, as
#'   returned by [parse_schedule()].
#' @param duration Minutes allotted to the chapter, shown in the overview.
#' @param exercise A function returning the markdown lines for a section's
#'   exercise, or `NULL` to omit exercises entirely. Defaults to [your_turn()].
#'
#' @return A character vector of markdown lines.
#' @export
#'
#' @examples
#' draft_chapter("Writing Functions", c("- Anatomy of a function", "- Good design"))
#'
#' # a chapter with no exercises
#' draft_chapter("Wrap Up", "- Q & A", exercise = NULL)
draft_chapter <- function(title,
                          bullets,
                          duration = 15,
                          exercise = your_turn) {
  # A bullet indented by two or more spaces is a sub-point of the one above it,
  # so it drops a heading level.
  depth <- nchar(sub("- .*$", "", bullets)) %/% 2
  headings <- paste0(strrep("#", depth + 2), " ", sub("^\\s*- ", "", bullets))

  sections <- Map(
    function(heading, is_top_level) {
      if (is_top_level && !is.null(exercise)) {
        c(heading, "", exercise(), "")
      } else {
        c(heading, "")
      }
    },
    headings,
    depth == 0
  )

  c(
    paste("#", title),
    "",
    "## Overview",
    "",
    paste0("* **Duration** ", duration, " minutes"),
    "",
    "## Questions",
    "",
    unlist(sections, use.names = FALSE)
  )
}

#' Draft a course book from a schedule
#'
#' Writes one `.qmd` per `##` heading in a markdown outline, scaffolding each
#' chapter with headings and placeholder exercises so you can sketch a course
#' before writing any prose.
#'
#' Existing files are skipped unless `overwrite = TRUE`. Regenerating with
#' `overwrite = TRUE` discards anything written into those chapters by hand, so
#' reach for it while the structure is still settling, not after.
#'
#' @inheritParams parse_schedule
#' @inheritParams draft_chapter
#' @param dir Directory to write chapters into. Created if it doesn't exist.
#' @param overwrite Overwrite chapters that already exist? Defaults to `FALSE`,
#'   which skips them and leaves their contents untouched.
#'
#' @return Invisibly, the paths written or skipped.
#' @export
#'
#' @examples
#' schedule <- system.file("extdata", "schedule.md", package = "coursebookr")
#' book <- withr::local_tempdir()
#' draft_book(schedule, dir = book)
#' list.files(book)
draft_book <- function(path = "schedule.md",
                       dir = ".",
                       duration = 15,
                       exercise = your_turn,
                       overwrite = FALSE) {
  sections <- parse_schedule(path)

  if (!dir.exists(dir)) {
    dir.create(dir, recursive = TRUE)
    cli::cli_alert_success("Created {.path {dir}}.")
  }

  files <- file.path(dir, paste0(chapter_slugs(path), ".qmd"))

  for (i in seq_along(sections)) {
    if (file.exists(files[i]) && !overwrite) {
      cli::cli_alert_info("Skipping {.path {files[i]}}, which already exists.")
      next
    }

    writeLines(
      draft_chapter(
        title = sections[[i]]$title,
        bullets = sections[[i]]$bullets,
        duration = duration,
        exercise = exercise
      ),
      files[i]
    )
    cli::cli_alert_success("Wrote {.path {files[i]}}.")
  }

  invisible(files)
}

#' Build the chapter list for `_quarto.yml`
#'
#' Emits the `chapters:` entries for a Quarto book, in schedule order, so the
#' book config can be kept in step with the outline rather than by hand.
#'
#' @inheritParams parse_schedule
#' @param index Include `index.qmd` as the first chapter? Quarto books expect
#'   one, and it won't come from the schedule.
#'
#' @return Invisibly, a character vector of YAML lines. Printed to the console
#'   for copying into `_quarto.yml`.
#' @export
#'
#' @examples
#' schedule <- system.file("extdata", "schedule.md", package = "coursebookr")
#' chapters_yaml(schedule)
chapters_yaml <- function(path = "schedule.md", index = TRUE) {
  slugs <- chapter_slugs(path)
  files <- paste0(slugs, ".qmd")

  if (index) {
    files <- c("index.qmd", files)
  }

  yaml <- c("  chapters:", paste0('    - "', files, '"'))
  cat(yaml, sep = "\n")
  cat("\n")
  invisible(yaml)
}
