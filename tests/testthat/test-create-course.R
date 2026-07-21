local_course <- function(name, env = parent.frame()) {
  file.path(withr::local_tempdir(.local_envir = env), name)
}

test_that("create_course_book writes the expected files", {
  path <- local_course("my-course")

  suppressMessages(create_course_book(path, title = "My Course", open = FALSE))

  expect_true(file.exists(file.path(path, "_quarto.yml")))
  expect_true(file.exists(file.path(path, "index.qmd")))
  expect_true(file.exists(file.path(path, "schedule.md")))
  expect_true(file.exists(file.path(path, "DESCRIPTION")))
  expect_true(file.exists(file.path(path, "LICENSE")))
  expect_true(file.exists(file.path(path, ".gitignore")))
  expect_true(file.exists(file.path(
    path,
    ".github",
    "workflows",
    "quarto-publish.yml"
  )))
})

test_that("create_course_book uses the title given", {
  path <- local_course("my-course")

  suppressMessages(create_course_book(
    path,
    title = "R Best Practices",
    open = FALSE
  ))

  expect_true(any(grepl(
    'title: "R Best Practices"',
    readLines(file.path(path, "_quarto.yml"))
  )))
  expect_true(any(grepl(
    "Title: R Best Practices",
    readLines(file.path(path, "DESCRIPTION"))
  )))
})

test_that("create_course_book falls back to the directory name", {
  path <- local_course("fallback-course")

  suppressMessages(create_course_book(path, open = FALSE))

  expect_true(any(grepl(
    'title: "fallback-course"',
    readLines(file.path(path, "_quarto.yml"))
  )))
})

test_that("create_course_book writes a book project, not a website", {
  path <- local_course("my-course")

  suppressMessages(create_course_book(path, open = FALSE))
  yml <- readLines(file.path(path, "_quarto.yml"))

  expect_true("  type: book" %in% yml)
  expect_true(any(grepl("documentclass", yml)))
})

test_that("create_course_book licenses CC BY-NC-SA", {
  path <- local_course("my-course")

  suppressMessages(create_course_book(
    path,
    author = "Nicholas Tierney",
    open = FALSE
  ))
  licence <- readLines(file.path(path, "LICENSE"))

  expect_true(any(grepl("CC BY-NC-SA 4.0", licence, fixed = TRUE)))
  expect_true(any(grepl("Nicholas Tierney", licence, fixed = TRUE)))
  expect_true(any(grepl(
    "License: CC BY-NC-SA 4.0",
    readLines(file.path(path, "DESCRIPTION"))
  )))
})

test_that("the starter schedule is parseable by draft_book", {
  path <- local_course("my-course")
  suppressMessages(create_course_book(path, open = FALSE))

  slugs <- chapter_slugs(file.path(path, "schedule.md"))

  expect_equal(slugs, c("first-chapter", "second-chapter"))
})

test_that("the book workflow installs tinytex, the slides workflow does not", {
  book <- local_course("my-course")
  slides <- local_course("my-slides")

  suppressMessages(create_course_book(book, open = FALSE))
  suppressMessages(create_course_slides(slides, open = FALSE))

  book_wf <- readLines(file.path(
    book,
    ".github",
    "workflows",
    "quarto-publish.yml"
  ))
  slides_wf <- readLines(file.path(
    slides,
    ".github",
    "workflows",
    "quarto-publish.yml"
  ))

  expect_true(any(grepl("tinytex: true", book_wf)))
  expect_false(any(grepl("tinytex: true", slides_wf)))
})

test_that("create_course_slides writes a revealjs project", {
  path <- local_course("my-slides")

  suppressMessages(create_course_slides(path, open = FALSE))
  yml <- readLines(file.path(path, "_quarto.yml"))

  expect_true(any(grepl("revealjs", yml)))
  expect_false(any(grepl("type: book", yml)))
})

test_that("create_course_exercises makes numbered directories from a schedule", {
  path <- local_course("my-exercises")
  schedule <- system.file("extdata", "schedule.md", package = "rithmatist")

  suppressMessages(create_course_exercises(
    path,
    schedule = schedule,
    open = FALSE
  ))
  dirs <- list.files(file.path(path, "exercises"))

  expect_equal(dirs[1], "01-project-organisation")
  expect_length(dirs, length(chapter_slugs(schedule)))
})

test_that("create_course_exercises works without a schedule", {
  path <- local_course("my-exercises")

  suppressMessages(create_course_exercises(path, open = FALSE))

  expect_true(dir.exists(file.path(path, "exercises")))
  expect_true(dir.exists(file.path(path, "data")))
  expect_length(list.files(file.path(path, "exercises")), 0)
})

test_that("exercise numbering matches the book's chapter order", {
  book <- local_course("my-course")
  exercises <- local_course("my-exercises")
  schedule <- system.file("extdata", "schedule.md", package = "rithmatist")

  suppressMessages(create_course_exercises(
    exercises,
    schedule = schedule,
    open = FALSE
  ))

  slugs <- chapter_slugs(schedule)
  dirs <- list.files(file.path(exercises, "exercises"))

  expect_equal(dirs, sprintf("%02d-%s", seq_along(slugs), slugs))
})

test_that("the gitignore excludes rendered output", {
  path <- local_course("my-course")

  suppressMessages(create_course_book(path, open = FALSE))
  ignore <- readLines(file.path(path, ".gitignore"))

  expect_true("docs" %in% ignore)
  expect_true("/.quarto/" %in% ignore)
})
