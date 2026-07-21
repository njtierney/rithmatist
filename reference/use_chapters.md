# Update `_quarto.yml` to list the schedule's chapters

Rewrites the `chapters:` block of a Quarto book config so it matches the
outline, in order. Without this, chapters drafted by
[`draft_book()`](https://njtierney.github.io/rithmatist/reference/draft_book.md)
exist as files but are not part of the book — Quarto book projects
ignore any file that is not listed in `chapters:`.

## Usage

``` r
use_chapters(path = "schedule.md", config = "_quarto.yml", index = TRUE)
```

## Arguments

- path:

  Path to a markdown outline. Defaults to `"schedule.md"`.

- config:

  Path to the Quarto book config.

- index:

  Keep `index.qmd` as the first chapter?

## Value

Invisibly, the path to the config.

## Details

Only the `chapters:` block is touched; the rest of the config is left
alone.

## Examples

``` r
book <- withr::local_tempdir()
schedule <- system.file("extdata", "schedule.md", package = "rithmatist")
create_course_book(book, open = FALSE)
#> ✔ Creating /tmp/Rtmpe7cYU7/file1a7242792b45/.
#> ✔ Setting active project to "/tmp/Rtmpe7cYU7/file1a7242792b45".
#> ✔ Creating R/.
#> ✔ Writing file1a7242792b45.Rproj.
#> ✔ Adding ".Rproj.user" to .gitignore.
#> ✔ Setting active project to "<no active project>".
#> ✔ Created course book at /tmp/Rtmpe7cYU7/file1a7242792b45.
#> • Edit schedule.md, then run `rithmatist::draft_book()`.
#> • Push to GitHub, then tick Use your GitHub Pages website in the About section.
file.copy(schedule, file.path(book, "schedule.md"), overwrite = TRUE)
#> [1] TRUE

use_chapters(file.path(book, "schedule.md"), file.path(book, "_quarto.yml"))
#> ✔ Listed 7 chapters in /tmp/Rtmpe7cYU7/file1a7242792b45/_quarto.yml.
```
