# Chapter slugs, in schedule order

The filenames
[`draft_book()`](https://njtierney.github.io/rithmatist/reference/draft_book.md)
would write, without the `.qmd` extension. Useful for cross-referencing
chapters or checking a `_quarto.yml` against the schedule.

## Usage

``` r
chapter_slugs(path = "schedule.md")
```

## Arguments

- path:

  Path to a markdown outline. Defaults to `"schedule.md"`.

## Value

A character vector of slugs.

## Examples

``` r
schedule <- system.file("extdata", "schedule.md", package = "rithmatist")
chapter_slugs(schedule)
#> [1] "project-organisation"             "code-style-and-readability"      
#> [3] "writing-readable-code"            "writing-functions"               
#> [5] "writing-a-reprex-getting-unstuck" "putting-it-all-together"         
```
