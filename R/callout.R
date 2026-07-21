#' Build a Quarto callout block
#'
#' Assembles the `:::` fenced div that Quarto renders as a callout, with blank
#' lines around the body so that markdown inside it parses correctly.
#'
#' @param body Character vector of markdown lines for the callout body.
#' @param title Callout title, shown in the rendered header.
#' @param type Callout type: one of `"note"`, `"tip"`, `"warning"`,
#'   `"caution"`, or `"important"`.
#'
#' @return A character vector of markdown lines.
#' @export
#'
#' @examples
#' cat(callout("1. Render this document to HTML."), sep = "\n")
#' cat(callout("Check your R version.", title = "Before you start", type =
#' "warning"), sep = "\n")
callout <- function(body, title = "Your Turn", type = "note") {
  type <- match.arg(type, c("note", "tip", "warning", "caution", "important"))

  c(
    paste0("::: {.callout-", type, ' title="', title, '"}'),
    "",
    body,
    "",
    ":::"
  )
}

#' Placeholder exercise for a section
#'
#' The default `exercise` used by [draft_book()]. A numbered list with one
#' `TODO` item, ready to be written over once the real exercise exists.
#'
#' @param title Callout title.
#'
#' @return A character vector of markdown lines.
#' @export
#'
#' @examples
#' cat(your_turn(), sep = "\n")
your_turn <- function(title = "Your Turn") {
  callout("1. TODO: exercise for this section.", title = title)
}
