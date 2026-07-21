local_config <- function(lines, env = parent.frame()) {
  path <- withr::local_tempfile(fileext = ".yml", .local_envir = env)
  writeLines(lines, path)
  path
}

local_schedule <- function(env = parent.frame()) {
  system.file("extdata", "schedule.md", package = "rithmatist")
}

test_that("use_chapters replaces the chapters block", {
  config <- local_config(c(
    "project:",
    "  type: book",
    "",
    "book:",
    "  title: \"Course\"",
    "  chapters:",
    "    - \"index.qmd\"",
    "",
    "format:",
    "  html:",
    "    theme: cosmo"
  ))

  suppressMessages(use_chapters(local_schedule(), config))
  lines <- readLines(config)

  expect_true('    - "project-organisation.qmd"' %in% lines)
  expect_true('    - "putting-it-all-together.qmd"' %in% lines)
})

test_that("use_chapters preserves everything outside the block", {
  config <- local_config(c(
    "project:",
    "  type: book",
    "",
    "book:",
    "  title: \"Course\"",
    "  chapters:",
    "    - \"index.qmd\"",
    "",
    "format:",
    "  html:",
    "    theme: cosmo"
  ))

  suppressMessages(use_chapters(local_schedule(), config))
  lines <- readLines(config)

  expect_true("  type: book" %in% lines)
  expect_true("    theme: cosmo" %in% lines)
  expect_true('  title: "Course"' %in% lines)
  expect_true("format:" %in% lines)
})

test_that("use_chapters is idempotent", {
  config <- local_config(c(
    "book:",
    "  chapters:",
    "    - \"index.qmd\"",
    "",
    "format:",
    "  html:"
  ))

  suppressMessages(use_chapters(local_schedule(), config))
  once <- readLines(config)
  suppressMessages(use_chapters(local_schedule(), config))
  twice <- readLines(config)

  expect_equal(once, twice)
})

test_that("use_chapters replaces a long existing list, not just one entry", {
  config <- local_config(c(
    "book:",
    "  chapters:",
    "    - \"index.qmd\"",
    "    - \"old-one.qmd\"",
    "    - \"old-two.qmd\"",
    "    - \"old-three.qmd\"",
    "",
    "format:",
    "  html:"
  ))

  suppressMessages(use_chapters(local_schedule(), config))
  lines <- readLines(config)

  expect_false(any(grepl("old-one", lines)))
  expect_false(any(grepl("old-three", lines)))
  expect_true("format:" %in% lines)
})

test_that("use_chapters can drop the index", {
  config <- local_config(c(
    "book:",
    "  chapters:",
    "    - \"index.qmd\"",
    "",
    "format:"
  ))

  suppressMessages(use_chapters(local_schedule(), config, index = FALSE))

  expect_false(any(grepl("index.qmd", readLines(config))))
})

test_that("use_chapters errors informatively", {
  expect_error(
    use_chapters(local_schedule(), "nope.yml"),
    "Can't find a Quarto config"
  )

  no_block <- local_config(c("project:", "  type: book"))
  expect_error(use_chapters(local_schedule(), no_block), "found 0")

  two_blocks <- local_config(c(
    "  chapters:",
    "    - \"a.qmd\"",
    "x:",
    "  chapters:"
  ))
  expect_error(use_chapters(local_schedule(), two_blocks), "found 2")
})

test_that("use_chapters works on a config from create_course_book", {
  path <- file.path(withr::local_tempdir(), "course")
  suppressMessages(create_course_book(path, open = FALSE))
  schedule <- file.path(path, "schedule.md")

  suppressMessages(use_chapters(schedule, file.path(path, "_quarto.yml")))
  lines <- readLines(file.path(path, "_quarto.yml"))

  expect_true('    - "first-chapter.qmd"' %in% lines)
  expect_true("  pdf:" %in% lines)
})

test_that("create_course_book no longer leaves an empty R/ directory", {
  path <- file.path(withr::local_tempdir(), "course")

  suppressMessages(create_course_book(path, open = FALSE))

  expect_false(dir.exists(file.path(path, "R")))
})
