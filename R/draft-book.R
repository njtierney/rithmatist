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
draft_chapter <- function(title, bullets, duration = 15, exercise = your_turn) {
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
#' schedule <- system.file("extdata", "schedule.md", package = "rithmatist")
#' book <- withr::local_tempdir()
#' draft_book(schedule, dir = book)
#' list.files(book)
draft_book <- function(
  path = "schedule.md",
  dir = ".",
  duration = 15,
  exercise = your_turn,
  overwrite = FALSE
) {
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
#' @param quiet Suppress printing to the console and return the lines only.
#'   Used by [use_chapters()], which writes them to a file instead.
#'
#' @return Invisibly, a character vector of YAML lines. Printed to the console
#'   for copying into `_quarto.yml`.
#' @export
#'
#' @examples
#' schedule <- system.file("extdata", "schedule.md", package = "rithmatist")
#' chapters_yaml(schedule)
chapters_yaml <- function(path = "schedule.md", index = TRUE, quiet = FALSE) {
  slugs <- chapter_slugs(path)
  files <- paste0(slugs, ".qmd")

  if (index) {
    files <- c("index.qmd", files)
  }

  yaml <- c("  chapters:", paste0('    - "', files, '"'))

  if (!quiet) {
    cat(yaml, sep = "\n")
    cat("\n")
  }

  invisible(yaml)
}

#' Update `_quarto.yml` to list the schedule's chapters
#'
#' Rewrites the `chapters:` block of a Quarto book config so it matches the
#' outline, in order. Without this, chapters drafted by [draft_book()] exist as
#' files but are not part of the book — Quarto book projects ignore any file
#' that is not listed in `chapters:`.
#'
#' Only the `chapters:` block is touched; the rest of the config is left alone.
#'
#' @inheritParams parse_schedule
#' @param config Path to the Quarto book config.
#' @param index Keep `index.qmd` as the first chapter?
#'
#' @return Invisibly, the path to the config.
#' @export
#'
#' @examples
#' book <- withr::local_tempdir()
#' schedule <- system.file("extdata", "schedule.md", package = "rithmatist")
#' create_course_book(book, open = FALSE)
#' file.copy(schedule, file.path(book, "schedule.md"), overwrite = TRUE)
#'
#' use_chapters(file.path(book, "schedule.md"), file.path(book, "_quarto.yml"))
use_chapters <- function(path = "schedule.md",
                         config = "_quarto.yml",
                         index = TRUE) {
  if (!file.exists(config)) {
    cli::cli_abort("Can't find a Quarto config at {.path {config}}.")
  }

  lines <- readLines(config, warn = FALSE)
  start <- grep("^\\s*chapters:\\s*$", lines)

  if (length(start) != 1) {
    cli::cli_abort(c(
      "Expected one {.code chapters:} block in {.path {config}}, found {length(start)}.",
      i = "Add a {.code chapters:} line under {.code book:}, or fix the duplicates."
    ))
  }

  # The block runs on while lines are list items, and ends at the first that
  # is not.
  rest <- seq(start + 1, length(lines))
  items <- rest[cumsum(!grepl("^\\s*-\\s", lines[rest])) == 0]
  end <- if (length(items) > 0) max(items) else start

  chapters <- chapters_yaml(path, index = index, quiet = TRUE)
  updated <- c(lines[seq_len(start - 1)], chapters, lines[-seq_len(end)])

  writeLines(updated, config)
  cli::cli_alert_success(
    "Listed {length(chapters) - 1} chapter{?s} in {.path {config}}."
  )

  invisible(config)
}
