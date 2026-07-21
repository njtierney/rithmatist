test_that("draft_chapter builds title, overview, and questions", {
  lines <- draft_chapter(
    "Writing Functions",
    "- Anatomy of a function",
    duration = 20
  )

  expect_equal(lines[1], "# Writing Functions")
  expect_true("## Overview" %in% lines)
  expect_true("* **Duration** 20 minutes" %in% lines)
  expect_true("## Questions" %in% lines)
})

test_that("draft_chapter promotes bullets to headings", {
  lines <- draft_chapter("Chapter", c("- First", "- Second"))

  expect_true("## First" %in% lines)
  expect_true("## Second" %in% lines)
})

test_that("draft_chapter nests indented bullets one level deeper", {
  lines <- draft_chapter(
    "Chapter",
    c("- Parent", "  - Child", "    - Grandchild")
  )

  expect_true("## Parent" %in% lines)
  expect_true("### Child" %in% lines)
  expect_true("#### Grandchild" %in% lines)
})

test_that("exercises attach to top-level sections only", {
  lines <- draft_chapter("Chapter", c("- Parent", "  - Child"))

  # One callout, and it belongs to the parent rather than the child.
  expect_equal(sum(grepl("callout-note", lines)), 1)
  expect_lt(which(grepl("callout-note", lines)), which(lines == "### Child"))
})

test_that("exercise = NULL omits callouts", {
  lines <- draft_chapter("Chapter", c("- One", "- Two"), exercise = NULL)

  expect_false(any(grepl("callout", lines)))
  expect_true("## One" %in% lines)
})

test_that("draft_chapter accepts a custom exercise", {
  lines <- draft_chapter(
    "Chapter",
    "- One",
    exercise = function() callout("Try it.", title = "Exercise", type = "tip")
  )

  expect_true(any(grepl("callout-tip", lines)))
  expect_true(any(grepl('title="Exercise"', lines)))
})

test_that("draft_book writes one file per chapter", {
  dir <- withr::local_tempdir()
  schedule <- system.file("extdata", "schedule.md", package = "coursebookr")

  draft_book(schedule, dir = dir)

  expect_setequal(
    list.files(dir),
    paste0(chapter_slugs(schedule), ".qmd")
  )
})

test_that("draft_book skips existing files by default", {
  dir <- withr::local_tempdir()
  schedule <- system.file("extdata", "schedule.md", package = "coursebookr")
  draft_book(schedule, dir = dir)

  first <- file.path(dir, paste0(chapter_slugs(schedule)[1], ".qmd"))
  writeLines("# Hand-written content", first)

  draft_book(schedule, dir = dir)

  expect_equal(readLines(first), "# Hand-written content")
})

test_that("draft_book overwrites when asked", {
  dir <- withr::local_tempdir()
  schedule <- system.file("extdata", "schedule.md", package = "coursebookr")
  draft_book(schedule, dir = dir)

  first <- file.path(dir, paste0(chapter_slugs(schedule)[1], ".qmd"))
  writeLines("# Hand-written content", first)

  draft_book(schedule, dir = dir, overwrite = TRUE)

  expect_gt(length(readLines(first)), 1)
})

test_that("draft_book creates a missing directory", {
  parent <- withr::local_tempdir()
  dir <- file.path(parent, "book")
  schedule <- system.file("extdata", "schedule.md", package = "coursebookr")

  draft_book(schedule, dir = dir)

  expect_true(dir.exists(dir))
})

test_that("callout builds a valid fenced div", {
  lines <- callout("Body text.", title = "Your Turn", type = "note")

  expect_equal(lines[1], '::: {.callout-note title="Your Turn"}')
  expect_equal(lines[length(lines)], ":::")
  # Blank lines around the body so markdown inside parses.
  expect_equal(lines[2], "")
  expect_equal(lines[length(lines) - 1], "")
})

test_that("callout rejects unknown types", {
  expect_error(callout("Body.", type = "banana"))
})

test_that("chapters_yaml lists chapters in order", {
  schedule <- system.file("extdata", "schedule.md", package = "coursebookr")

  yaml <- chapters_yaml(schedule)

  expect_equal(yaml[1], "  chapters:")
  expect_equal(yaml[2], '    - "index.qmd"')
  expect_equal(yaml[3], '    - "project-organisation.qmd"')
})

test_that("chapters_yaml can omit the index", {
  schedule <- system.file("extdata", "schedule.md", package = "coursebookr")

  yaml <- chapters_yaml(schedule, index = FALSE)

  expect_false(any(grepl("index.qmd", yaml)))
})
