#' Convert a heading into a file-safe slug
#'
#' Lowercases, replaces any run of non-alphanumeric characters with a single
#' hyphen, and trims leading and trailing hyphens.
#'
#' @param x Character vector of headings.
#'
#' @return A character vector of slugs, the same length as `x`.
#' @export
#'
#' @examples
#' slugify("Project Organisation")
#' slugify("Writing a reprex / getting unstuck")
#' slugify('"Good Enough" principles')
slugify <- function(x) {
  x <- tolower(x)
  x <- gsub("[^a-z0-9]+", "-", x)
  gsub("^-|-$", "", x)
}
