schedule_file <- function(lines) {
  path <- withr::local_tempfile(fileext = ".md", .local_envir = parent.frame())
  writeLines(lines, path)
  path
}

test_that("parse_schedule splits on level-two headings", {
  path <- schedule_file(c(
    "# Schedule",
    "",
    "## First Chapter",
    "",
    "- one",
    "- two",
    "",
    "## Second Chapter",
    "",
    "- three"
  ))

  sections <- parse_schedule(path)

  expect_length(sections, 2)
  expect_equal(sections[[1]]$title, "First Chapter")
  expect_equal(sections[[1]]$bullets, c("- one", "- two"))
  expect_equal(sections[[2]]$bullets, "- three")
})

test_that("parse_schedule keeps indentation on nested bullets", {
  path <- schedule_file(c("## Chapter", "- parent", "  - child"))

  expect_equal(parse_schedule(path)[[1]]$bullets, c("- parent", "  - child"))
})

test_that("parse_schedule ignores the level-one title", {
  path <- schedule_file(c(
    "# Schedule",
    "- not a chapter bullet",
    "## Real Chapter",
    "- yes"
  ))

  sections <- parse_schedule(path)

  expect_length(sections, 1)
  expect_equal(sections[[1]]$title, "Real Chapter")
})

test_that("parse_schedule handles a chapter with no bullets", {
  path <- schedule_file(c("## Empty Chapter", "", "## Full Chapter", "- one"))

  sections <- parse_schedule(path)

  expect_length(sections[[1]]$bullets, 0)
})

test_that("parse_schedule errors informatively", {
  expect_error(parse_schedule("nope.md"), "Can't find a schedule")

  path <- schedule_file(c("# Title only", "- a bullet"))
  expect_error(parse_schedule(path), "No .* headings found")
})

test_that("chapter_slugs returns slugs in schedule order", {
  path <- schedule_file(c("## Second Thing", "- a", "## First Thing", "- b"))

  expect_equal(chapter_slugs(path), c("second-thing", "first-thing"))
})
