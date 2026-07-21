# Placeholder exercise for a section

The default `exercise` used by
[`draft_book()`](https://njtierney.github.io/rithmatist/reference/draft_book.md).
A numbered list with one `TODO` item, ready to be written over once the
real exercise exists.

## Usage

``` r
your_turn(title = "Your Turn")
```

## Arguments

- title:

  Callout title.

## Value

A character vector of markdown lines.

## Examples

``` r
cat(your_turn(), sep = "\n")
#> ::: {.callout-note title="Your Turn"}
#> 
#> 1. TODO: exercise for this section.
#> 
#> :::
```
