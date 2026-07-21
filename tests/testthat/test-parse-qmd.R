qmd_file <- function(lines) {
  path <- withr::local_tempfile(fileext = ".qmd", .local_envir = parent.frame())
  writeLines(lines, path)
  path
}

test_that("parse_qmd finds headings", {
  path <- qmd_file(c("# Title", "", "Prose.", "", "## Section", "", "### Sub"))

  blocks <- parse_qmd(path)

  expect_length(blocks, 3)
  expect_equal(blocks[[1]]$level, 1)
  expect_equal(blocks[[1]]$text, "Title")
  expect_equal(blocks[[3]]$level, 3)
})

test_that("parse_qmd ignores prose", {
  path <- qmd_file(c("# Title", "", "A paragraph.", "Another line."))

  expect_length(parse_qmd(path), 1)
})

test_that("parse_qmd skips YAML front matter", {
  path <- qmd_file(c(
    "---",
    "title: Something",
    "format: html",
    "---",
    "",
    "# Real Title"
  ))

  blocks <- parse_qmd(path)

  expect_length(blocks, 1)
  expect_equal(blocks[[1]]$text, "Real Title")
})

test_that("parse_qmd does not read # inside a code chunk as a heading", {
  path <- qmd_file(c(
    "# Title",
    "",
    "```{r}",
    "# this is an R comment, not a heading",
    "x <- 1",
    "```",
    "",
    "## Real Section"
  ))

  blocks <- parse_qmd(path)
  headings <- Filter(function(b) b$type == "heading", blocks)

  expect_length(headings, 2)
  expect_equal(headings[[2]]$text, "Real Section")
})

test_that("parse_qmd captures executable chunks but not plain fences", {
  path <- qmd_file(c(
    "# Title",
    "",
    "```{r}",
    "x <- 1",
    "```",
    "",
    "```",
    "plain output, not a chunk",
    "```"
  ))

  chunks <- Filter(function(b) b$type == "chunk", parse_qmd(path))

  expect_length(chunks, 1)
  expect_true(any(grepl("x <- 1", chunks[[1]]$lines)))
})

test_that("parse_qmd errors on a missing file", {
  expect_error(parse_qmd("nope.qmd"), "Can't find a document")
})

test_that("structure_hash ignores prose changes", {
  before <- qmd_file(c("# Title", "", "Some prose.", "", "## Section"))
  after <- qmd_file(c(
    "# Title",
    "",
    "Completely different prose here.",
    "",
    "## Section"
  ))

  expect_equal(structure_hash(before), structure_hash(after))
})

test_that("structure_hash responds to structural changes", {
  base <- qmd_file(c("# Title", "", "## One", "", "## Two"))

  renamed <- qmd_file(c("# Title", "", "## One", "", "## Renamed"))
  added <- qmd_file(c("# Title", "", "## One", "", "## Two", "", "## Three"))
  reordered <- qmd_file(c("# Title", "", "## Two", "", "## One"))
  relevelled <- qmd_file(c("# Title", "", "## One", "", "### Two"))

  expect_false(structure_hash(base) == structure_hash(renamed))
  expect_false(structure_hash(base) == structure_hash(added))
  expect_false(structure_hash(base) == structure_hash(reordered))
  expect_false(structure_hash(base) == structure_hash(relevelled))
})

test_that("structure_hash responds to code changes", {
  before <- qmd_file(c("# Title", "", "```{r}", "x <- 1", "```"))
  after <- qmd_file(c("# Title", "", "```{r}", "x <- 2", "```"))

  expect_false(structure_hash(before) == structure_hash(after))
})

test_that("structure_hash is stable and short", {
  path <- qmd_file(c("# Title", "", "## Section"))

  expect_equal(structure_hash(path), structure_hash(path))
  expect_equal(nchar(structure_hash(path)), 12)
})
