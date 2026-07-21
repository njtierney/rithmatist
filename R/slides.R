#' Draft a slide deck from a chapter
#'
#' Generates the *skeleton* of a revealjs deck from a book chapter: the
#' chapter title, one slide per level-two section, and any code chunks carried
#' across verbatim. Prose is not carried over — slide text is written by hand.
#'
#' This is deliberate rather than a limitation. Long-form prose and live
#' presentation impose different demands, and mechanically bulleting paragraphs
#' produces the worst of both. See `design/book-slides-research.md`.
#'
#' The deck records the chapter's [structure_hash()] in its front matter so
#' that [check_slides_sync()] can report when the chapter has moved on.
#'
#' @param chapter Path to a chapter `.qmd`.
#' @param dir Directory to write the deck into. Created if it doesn't exist.
#' @param skip Section headings to leave out of the deck. Defaults to the
#'   scaffolding sections [draft_book()] writes, which are there to organise
#'   the chapter rather than to be presented.
#' @param overwrite Overwrite an existing deck? Defaults to `FALSE`, which
#'   skips it and leaves hand-written slide content untouched.
#'
#' @return Invisibly, the path to the deck.
#' @export
#'
#' @examples
#' book <- withr::local_tempdir()
#' slides <- withr::local_tempdir()
#' schedule <- system.file("extdata", "schedule.md", package = "rithmatist")
#' draft_book(schedule, dir = book)
#'
#' draft_slides(file.path(book, "project-organisation.qmd"), dir = slides)
#' cat(readLines(file.path(slides, "project-organisation.qmd")), sep = "\n")
draft_slides <- function(
  chapter,
  dir = "slides",
  skip = c("Overview", "Questions"),
  overwrite = FALSE
) {
  blocks <- drop_sections(parse_qmd(chapter), skip)
  file <- file.path(dir, basename(chapter))

  if (file.exists(file) && !overwrite) {
    cli::cli_alert_info("Skipping {.path {file}}, which already exists.")
    return(invisible(file))
  }

  if (!dir.exists(dir)) {
    dir.create(dir, recursive = TRUE)
    cli::cli_alert_success("Created {.path {dir}}.")
  }

  writeLines(slide_deck(blocks, chapter), file)
  cli::cli_alert_success("Wrote {.path {file}}.")

  invisible(file)
}

# Drop skipped sections, along with any blocks belonging to them. A section
# runs until the next heading at the same level or shallower.
drop_sections <- function(blocks, skip) {
  if (length(skip) == 0) {
    return(blocks)
  }

  dropping <- FALSE
  dropped_level <- NA_integer_

  keep <- vapply(
    blocks,
    function(block) {
      if (block$type == "heading") {
        if (dropping && block$level <= dropped_level) {
          dropping <<- FALSE
        }
        if (block$text %in% skip) {
          dropping <<- TRUE
          dropped_level <<- block$level
          return(FALSE)
        }
      }
      !dropping
    },
    logical(1)
  )

  blocks[keep]
}

# Assemble deck markdown from a chapter's structural blocks.
slide_deck <- function(blocks, chapter) {
  headings <- Filter(function(block) block$type == "heading", blocks)
  title <- if (length(headings) > 0) headings[[1]]$text else basename(chapter)

  c(
    "---",
    paste0('title: "', title, '"'),
    "format: revealjs",
    "rithmatist:",
    paste0("  source: ", basename(chapter)),
    paste0("  structure: ", structure_hash(chapter)),
    "---",
    "",
    unlist(
      lapply(seq_along(blocks), function(i) {
        slide_block(
          blocks[[i]],
          is_title = identical(blocks[[i]], headings[[1]])
        )
      }),
      use.names = FALSE
    )
  )
}

# One structural block as slide markdown. The chapter's own H1 is dropped, as
# it is already the deck title.
slide_block <- function(block, is_title) {
  if (block$type == "chunk") {
    return(c(block$lines, ""))
  }

  if (is_title) {
    return(character())
  }

  c(
    paste0(strrep("#", block$level), " ", block$text),
    "",
    "TODO: slide content.",
    ""
  )
}

#' Check whether slide decks are still in step with their chapters
#'
#' Compares the structure hash recorded in each deck against its chapter's
#' current structure, and reports which decks have drifted. Because the hash
#' covers headings and code only, editing a chapter's prose does not flag its
#' deck — adding, removing, renaming or reordering a section does.
#'
#' Deliberately reports rather than regenerates: a stale deck usually needs a
#' judgement call, not an overwrite.
#'
#' @param book Directory holding the book chapters.
#' @param slides Directory holding the slide decks.
#'
#' @return Invisibly, a data frame with one row per deck: `slides`, `chapter`,
#'   and `status`, which is one of `"ok"`, `"stale"`, `"missing chapter"` or
#'   `"not generated"`.
#' @export
#'
#' @examples
#' book <- withr::local_tempdir()
#' slides <- withr::local_tempdir()
#' schedule <- system.file("extdata", "schedule.md", package = "rithmatist")
#' draft_book(schedule, dir = book)
#' draft_slides(file.path(book, "project-organisation.qmd"), dir = slides)
#'
#' check_slides_sync(book, slides)
check_slides_sync <- function(book = ".", slides = "slides") {
  decks <- list.files(slides, pattern = "\\.qmd$", full.names = TRUE)

  if (length(decks) == 0) {
    cli::cli_alert_info("No slide decks found in {.path {slides}}.")
    return(invisible(sync_frame()))
  }

  rows <- lapply(decks, function(deck) {
    recorded <- deck_metadata(deck)

    if (is.na(recorded$source)) {
      return(sync_frame(deck, NA_character_, "not generated"))
    }

    chapter <- file.path(book, recorded$source)
    if (!file.exists(chapter)) {
      return(sync_frame(deck, chapter, "missing chapter"))
    }

    status <- if (identical(recorded$structure, structure_hash(chapter))) {
      "ok"
    } else {
      "stale"
    }
    sync_frame(deck, chapter, status)
  })

  result <- do.call(rbind, rows)
  report_sync(result)

  invisible(result)
}

sync_frame <- function(
  slides = character(),
  chapter = character(),
  status = character()
) {
  data.frame(
    slides = slides,
    chapter = chapter,
    status = status,
    stringsAsFactors = FALSE
  )
}

# Pull rithmatist's recorded source and hash out of a deck's front matter,
# without a YAML dependency: the keys are ones we wrote ourselves.
deck_metadata <- function(deck) {
  lines <- readLines(deck, warn = FALSE)
  header <- lines[seq_len(min(length(lines), skip_yaml(lines)))]

  field <- function(key) {
    hit <- grep(paste0("^\\s+", key, ":\\s*"), header, value = TRUE)
    if (length(hit) == 0) {
      NA_character_
    } else {
      trimws(sub(paste0("^\\s+", key, ":"), "", hit[1]))
    }
  }

  list(source = field("source"), structure = field("structure"))
}

report_sync <- function(result) {
  for (i in seq_len(nrow(result))) {
    deck <- result$slides[i]
    switch(
      result$status[i],
      ok = cli::cli_alert_success("{.path {deck}} is in step."),
      stale = cli::cli_alert_warning(
        "{.path {deck}} is stale: its chapter's structure has changed."
      ),
      `missing chapter` = cli::cli_alert_danger(
        "{.path {deck}} points at a chapter that no longer exists."
      ),
      `not generated` = cli::cli_alert_info(
        "{.path {deck}} was not generated by rithmatist; skipping."
      )
    )
  }

  stale <- sum(result$status == "stale")
  if (stale > 0) {
    cli::cli_alert_info(
      "Regenerate with {.code draft_slides(overwrite = TRUE)}, or update by hand."
    )
  }
}
