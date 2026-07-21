test_that("draft_slides skips scaffolding sections by default", {
  book <- withr::local_tempdir()
  slides <- withr::local_tempdir()
  schedule <- system.file("extdata", "schedule.md", package = "rithmatist")
  suppressMessages(draft_book(schedule, dir = book))

  suppressMessages(draft_slides(
    file.path(book, "project-organisation.qmd"),
    dir = slides
  ))
  lines <- readLines(file.path(slides, "project-organisation.qmd"))

  expect_false("## Overview" %in% lines)
  expect_false("## Questions" %in% lines)
  expect_true("## Common project structures" %in% lines)
})

test_that("skipping a section also drops its content", {
  chapter <- withr::local_tempfile(fileext = ".qmd")
  writeLines(
    c(
      "# Chapter",
      "",
      "## Overview",
      "",
      "* **Duration** 15 minutes",
      "",
      "```{r}",
      "should_not_appear <- TRUE",
      "```",
      "",
      "## Real Section",
      "",
      "```{r}",
      "should_appear <- TRUE",
      "```"
    ),
    chapter
  )
  slides <- withr::local_tempdir()

  suppressMessages(draft_slides(chapter, dir = slides))
  lines <- readLines(file.path(slides, basename(chapter)))

  expect_false(any(grepl("should_not_appear", lines)))
  expect_true(any(grepl("should_appear", lines)))
})

test_that("skipping stops at the next heading of the same level", {
  chapter <- withr::local_tempfile(fileext = ".qmd")
  writeLines(
    c("# Chapter", "", "## Skipped", "", "### Also skipped", "", "## Kept"),
    chapter
  )
  slides <- withr::local_tempdir()

  suppressMessages(draft_slides(chapter, dir = slides, skip = "Skipped"))
  lines <- readLines(file.path(slides, basename(chapter)))

  expect_false("## Skipped" %in% lines)
  expect_false("### Also skipped" %in% lines)
  expect_true("## Kept" %in% lines)
})

test_that("skip = character() keeps everything", {
  book <- withr::local_tempdir()
  slides <- withr::local_tempdir()
  schedule <- system.file("extdata", "schedule.md", package = "rithmatist")
  suppressMessages(draft_book(schedule, dir = book))

  suppressMessages(draft_slides(
    file.path(book, "project-organisation.qmd"),
    dir = slides,
    skip = character()
  ))
  lines <- readLines(file.path(slides, "project-organisation.qmd"))

  expect_true("## Overview" %in% lines)
})

test_that("skipping does not change the structure hash", {
  book <- withr::local_tempdir()
  slides <- withr::local_tempdir()
  schedule <- system.file("extdata", "schedule.md", package = "rithmatist")
  suppressMessages(draft_book(schedule, dir = book))
  chapter <- file.path(book, "project-organisation.qmd")

  suppressMessages(draft_slides(chapter, dir = slides))

  # The hash describes the chapter, not the deck, so a deck built with
  # different skips is still in step with its chapter.
  expect_equal(
    suppressMessages(check_slides_sync(book, slides))$status,
    "ok"
  )
})
