test_that("slugify lowercases and hyphenates", {
  expect_equal(slugify("Project Organisation"), "project-organisation")
  expect_equal(
    slugify("Code Style and Readability"),
    "code-style-and-readability"
  )
})

test_that("slugify collapses runs of punctuation into one hyphen", {
  expect_equal(
    slugify("Writing a reprex / getting unstuck"),
    "writing-a-reprex-getting-unstuck"
  )
  expect_equal(slugify("Q & A"), "q-a")
})

test_that("slugify trims leading and trailing hyphens", {
  expect_equal(slugify('"Good Enough" principles'), "good-enough-principles")
  expect_equal(slugify("...wrap up!"), "wrap-up")
})

test_that("slugify is vectorised", {
  expect_equal(
    slugify(c("One Thing", "Two Things")),
    c("one-thing", "two-things")
  )
})
