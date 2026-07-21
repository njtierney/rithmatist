#' Parse the structural elements of a Quarto document
#'
#' Walks a `.qmd` and picks out the elements that have stable identity across
#' formats: headings and code chunks. Prose is deliberately ignored — it is the
#' part that must be rewritten rather than carried over. YAML front matter is
#' skipped, and `#` inside a code chunk is not mistaken for a heading.
#'
#' @param path Path to a `.qmd` file.
#'
#' @return A list of blocks, each a list with a `type` of either `"heading"`
#'   (with `level` and `text`) or `"chunk"` (with `lines`).
#' @export
#'
#' @examples
#' chapter <- withr::local_tempfile(fileext = ".qmd")
#' writeLines(c("# Title", "", "Some prose.", "", "## A section"), chapter)
#' parse_qmd(chapter)
parse_qmd <- function(path) {
  if (!file.exists(path)) {
    cli::cli_abort("Can't find a document at {.path {path}}.")
  }

  lines <- readLines(path, warn = FALSE)
  start <- skip_yaml(lines)

  blocks <- list()
  chunk_start <- NA_integer_
  in_chunk <- FALSE

  for (i in seq_along(lines)) {
    if (i < start) {
      next
    }
    line <- lines[i]

    # Fenced code. Only fences that open with `{` are executable chunks, but
    # any fence must suspend heading detection so that `#` comments inside are
    # not read as headings.
    if (!in_chunk && grepl("^\\s*```", line)) {
      in_chunk <- TRUE
      chunk_start <- i
      next
    }

    if (in_chunk) {
      if (grepl("^\\s*```\\s*$", line)) {
        in_chunk <- FALSE
        if (grepl("^\\s*```+\\{", lines[chunk_start])) {
          blocks <- c(
            blocks,
            list(list(
              type = "chunk",
              lines = lines[chunk_start:i]
            ))
          )
        }
      }
      next
    }

    if (grepl("^#{1,6} ", line)) {
      blocks <- c(
        blocks,
        list(list(
          type = "heading",
          level = nchar(gsub("^(#+).*$", "\\1", line)),
          text = sub("^#+\\s*", "", line)
        ))
      )
    }
  }

  blocks
}

# Index of the first line after YAML front matter, or 1 if there is none.
skip_yaml <- function(lines) {
  if (length(lines) == 0 || !grepl("^---\\s*$", lines[1])) {
    return(1L)
  }

  closes <- which(grepl("^---\\s*$", lines))
  if (length(closes) < 2) {
    return(1L)
  }

  closes[2] + 1L
}

#' Summarise a document's structure as text
#'
#' Flattens the structural blocks of a `.qmd` into a character vector suitable
#' for hashing. Two documents with the same headings and the same code produce
#' the same summary regardless of their prose.
#'
#' @inheritParams parse_qmd
#'
#' @return A character vector, one element per structural block.
#' @export
#'
#' @examples
#' chapter <- withr::local_tempfile(fileext = ".qmd")
#' writeLines(c("# Title", "", "Prose here.", "", "## A section"), chapter)
#' structure_summary(chapter)
structure_summary <- function(path) {
  blocks <- parse_qmd(path)

  vapply(
    blocks,
    function(block) {
      if (block$type == "heading") {
        paste0("h", block$level, ":", block$text)
      } else {
        paste0("chunk:", paste(block$lines, collapse = "\n"))
      }
    },
    character(1)
  )
}

#' Hash a document's structure
#'
#' A short digest of [structure_summary()], stored in generated slide decks so
#' that [check_slides_sync()] can tell when a chapter's structure has moved.
#' Deliberately insensitive to prose: editing a paragraph does not change the
#' hash, but adding, removing, renaming or reordering a section does.
#'
#' @inheritParams parse_qmd
#'
#' @return A single string: the first 12 characters of the hash.
#' @export
#'
#' @examples
#' chapter <- withr::local_tempfile(fileext = ".qmd")
#' writeLines(c("# Title", "", "Prose.", "", "## A section"), chapter)
#' structure_hash(chapter)
#'
#' # editing prose does not change the hash
#' writeLines(c("# Title", "", "Different prose.", "", "## A section"), chapter)
#' structure_hash(chapter)
structure_hash <- function(path) {
  summary <- structure_summary(path)
  substr(rlang::hash(paste(summary, collapse = "\n")), 1, 12)
}
