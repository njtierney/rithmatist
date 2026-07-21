local_book <- function(env = parent.frame()) {
  dir <- withr::local_tempdir(.local_envir = env)
  schedule <- system.file("extdata", "schedule.md", package = "rithmatist")
  suppressMessages(draft_book(schedule, dir = dir))
  dir
}

test_that("draft_slides writes a revealjs deck", {
  book <- local_book()
  slides <- withr::local_tempdir()

  suppressMessages(draft_slides(
    file.path(book, "project-organisation.qmd"),
    dir = slides
  ))
  lines <- readLines(file.path(slides, "project-organisation.qmd"))

  expect_true("format: revealjs" %in% lines)
  expect_true(any(grepl('^title: "Project Organisation"', lines)))
})

test_that("draft_slides records source and structure hash", {
  book <- local_book()
  slides <- withr::local_tempdir()
  chapter <- file.path(book, "project-organisation.qmd")

  suppressMessages(draft_slides(chapter, dir = slides))
  lines <- readLines(file.path(slides, "project-organisation.qmd"))

  expect_true(any(grepl(
    "source: project-organisation.qmd",
    lines,
    fixed = TRUE
  )))
  expect_true(any(grepl(structure_hash(chapter), lines, fixed = TRUE)))
})

test_that("draft_slides makes one slide per section and drops the chapter H1", {
  book <- local_book()
  slides <- withr::local_tempdir()

  suppressMessages(draft_slides(
    file.path(book, "project-organisation.qmd"),
    dir = slides
  ))
  lines <- readLines(file.path(slides, "project-organisation.qmd"))

  expect_true("## Common project structures" %in% lines)
  expect_true("## Always have a README" %in% lines)
  # The H1 is the deck title, so it should not also appear as a slide.
  expect_false("# Project Organisation" %in% lines)
})

test_that("draft_slides does not carry prose across", {
  chapter <- withr::local_tempfile(fileext = ".qmd")
  writeLines(
    c("# Chapter", "", "This paragraph must not appear.", "", "## Section"),
    chapter
  )
  slides <- withr::local_tempdir()

  suppressMessages(draft_slides(chapter, dir = slides))
  lines <- readLines(file.path(slides, basename(chapter)))

  expect_false(any(grepl("must not appear", lines)))
})

test_that("draft_slides carries code chunks across verbatim", {
  chapter <- withr::local_tempfile(fileext = ".qmd")
  writeLines(
    c("# Chapter", "", "## Section", "", "```{r}", "mean(1:10)", "```"),
    chapter
  )
  slides <- withr::local_tempdir()

  suppressMessages(draft_slides(chapter, dir = slides))
  lines <- readLines(file.path(slides, basename(chapter)))

  expect_true("mean(1:10)" %in% lines)
  expect_true("```{r}" %in% lines)
})

test_that("draft_slides skips existing decks unless overwriting", {
  book <- local_book()
  slides <- withr::local_tempdir()
  chapter <- file.path(book, "project-organisation.qmd")

  suppressMessages(draft_slides(chapter, dir = slides))
  deck <- file.path(slides, "project-organisation.qmd")
  writeLines("# Hand-written deck", deck)

  suppressMessages(draft_slides(chapter, dir = slides))
  expect_equal(readLines(deck), "# Hand-written deck")

  suppressMessages(draft_slides(chapter, dir = slides, overwrite = TRUE))
  expect_gt(length(readLines(deck)), 1)
})

test_that("check_slides_sync reports ok for a fresh deck", {
  book <- local_book()
  slides <- withr::local_tempdir()
  suppressMessages(draft_slides(
    file.path(book, "project-organisation.qmd"),
    dir = slides
  ))

  result <- suppressMessages(check_slides_sync(book, slides))

  expect_equal(nrow(result), 1)
  expect_equal(result$status, "ok")
})

test_that("check_slides_sync ignores prose edits to the chapter", {
  book <- local_book()
  slides <- withr::local_tempdir()
  chapter <- file.path(book, "project-organisation.qmd")
  suppressMessages(draft_slides(chapter, dir = slides))

  writeLines(c(readLines(chapter), "", "A new paragraph of prose."), chapter)

  result <- suppressMessages(check_slides_sync(book, slides))
  expect_equal(result$status, "ok")
})

test_that("check_slides_sync flags a structural change", {
  book <- local_book()
  slides <- withr::local_tempdir()
  chapter <- file.path(book, "project-organisation.qmd")
  suppressMessages(draft_slides(chapter, dir = slides))

  writeLines(c(readLines(chapter), "", "## A brand new section"), chapter)

  result <- suppressMessages(check_slides_sync(book, slides))
  expect_equal(result$status, "stale")
})

test_that("check_slides_sync flags a deleted chapter", {
  book <- local_book()
  slides <- withr::local_tempdir()
  chapter <- file.path(book, "project-organisation.qmd")
  suppressMessages(draft_slides(chapter, dir = slides))

  file.remove(chapter)

  result <- suppressMessages(check_slides_sync(book, slides))
  expect_equal(result$status, "missing chapter")
})

test_that("check_slides_sync ignores decks it did not generate", {
  book <- local_book()
  slides <- withr::local_tempdir()
  writeLines(
    c("---", "title: Hand rolled", "---", "", "## A slide"),
    file.path(slides, "manual.qmd")
  )

  result <- suppressMessages(check_slides_sync(book, slides))

  expect_equal(result$status, "not generated")
})

test_that("check_slides_sync copes with an empty slides directory", {
  book <- local_book()
  slides <- withr::local_tempdir()

  result <- suppressMessages(check_slides_sync(book, slides))

  expect_equal(nrow(result), 0)
})
