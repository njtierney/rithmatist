# Create a course slides project

Scaffolds a sibling repository for revealjs decks, one per book chapter.

## Usage

``` r
create_course_slides(
  path,
  title = NULL,
  author = NULL,
  open = rlang::is_interactive()
)
```

## Arguments

- path:

  Directory to create.

- title:

  Course title, used in `_quarto.yml` and `DESCRIPTION`.

- author:

  Author name.

- open:

  Open the new project in RStudio or Positron?

## Value

Invisibly, the path to the project.

## Details

Slides live in their own repository rather than beside the book, because
Quarto book projects cannot render revealjs at all — the format is
silently dropped. Keeping them separate also lets the book stay a book
project with full PDF output. See `design/book-slides-research.md`.

## Examples

``` r
path <- file.path(withr::local_tempdir(), "my-course-slides")
create_course_slides(path, title = "My Course", open = FALSE)
#> Error in check_path_is_directory(path_dir(path)): ✖ Directory /tmp/Rtmpe7cYU7/file1a7272dfd6d3 does not exist.
list.files(path)
#> character(0)
```
