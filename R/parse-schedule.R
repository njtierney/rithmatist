#' Parse a course schedule into sections
#'
#' Reads a markdown outline and splits it at each level-two (`##`) heading.
#' Every heading becomes one chapter; the bullet points beneath it become that
#' chapter's sections. Bullets indented by two or more spaces are treated as
#' sub-points and are nested one heading level deeper.
#'
#' @param path Path to a markdown outline. Defaults to `"schedule.md"`.
#'
#' @return A list of sections, each a list with elements:
#'   \describe{
#'     \item{`title`}{The heading text, without the leading `##`.}
#'     \item{`bullets`}{Character vector of bullet lines, indentation intact.}
#'   }
#' @export
#'
#' @examples
#' schedule <- system.file("extdata", "schedule.md", package = "coursebookr")
#' sections <- parse_schedule(schedule)
#' length(sections)
#' sections[[1]]$title
parse_schedule <- function(path = "schedule.md") {
  if (!file.exists(path)) {
    cli::cli_abort("Can't find a schedule at {.path {path}}.")
  }

  lines <- readLines(path, warn = FALSE)
  starts <- grep("^## ", lines)

  if (length(starts) == 0) {
    cli::cli_abort(
      message = c(
        "No {.code ##} headings found in {.path {path}}.",
        i = "Each chapter is a level-two heading, e.g. \\
        {.code ## Project Organisation}."
      )
    )
  }

  ends <- c(starts[-1] - 1, length(lines))

  Map(
    function(start, end) {
      body <- lines[(start + 1):end]
      list(
        title = sub("^## ", "", lines[start]),
        bullets = grep("^\\s*- ", body, value = TRUE)
      )
    },
    starts,
    ends
  )
}

#' Chapter slugs, in schedule order
#'
#' The filenames [draft_book()] would write, without the `.qmd` extension.
#' Useful for cross-referencing chapters or checking a `_quarto.yml` against
#' the schedule.
#'
#' @inheritParams parse_schedule
#'
#' @return A character vector of slugs.
#' @export
#'
#' @examples
#' schedule <- system.file("extdata", "schedule.md", package = "coursebookr")
#' chapter_slugs(schedule)
chapter_slugs <- function(path = "schedule.md") {
  vapply(
    parse_schedule(path),
    function(section) slugify(section$title),
    character(1)
  )
}
