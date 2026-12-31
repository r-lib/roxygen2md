
<!-- README.md and index.md are generated from README.Rmd.
     Edit that file and render it the usual way: rmarkdown::render(), devtools::build_readme(), or the Knit button.
     The cynkratemplate package must be installed; it supplies the output format. -->

# roxygen2md

<!-- badges: start -->

[![rcc](https://github.com/r-lib/roxygen2md/workflows/rcc/badge.svg)](https://github.com/r-lib/roxygen2md/actions)
[![Codecov test coverage](https://codecov.io/gh/r-lib/roxygen2md/graph/badge.svg)](https://app.codecov.io/gh/r-lib/roxygen2md/tree/main)
[![Lifecycle: stable](https://img.shields.io/badge/lifecycle-stable-brightgreen.svg)](https://lifecycle.r-lib.org/articles/stages.html#stable)
[![CRAN status](https://www.r-pkg.org/badges/version/roxygen2md)](https://cran.r-project.org/package=roxygen2md)
<!-- badges: end -->

The goal of roxygen2md is to replace Rd syntax with Markdown in your package's `roxygen2` documentation.
The following Rd code is converted to the Markdown equivalent:

- `\emph{}`
- `\bold{}` and `\strong{}`
- `\href{}`
- `\url{}`
- `\code{...}`
- Various variants of `\code{\link{...}}` and `\code{\link[...]{...}}` (only with `scope = "full"`, see below)

If necessary, `DESCRIPTION` is edited to enable Markdown in roxygen blocks.
You'll need `roxygen2` version 6.0.0 or later.

Call [`roxygen2md::roxygen2md()`](https://roxygen2md.r-lib.org/reference/roxygen2md.html) in your package's directory, or navigate to "Tools/Addins/Rd to Markdown" in RStudio.

The substitutions are not completely safe, please carefully examine the results!

## Goals and non-goals

roxygen2md aims to:

- Replace Rd syntax with its Markdown equivalent in the roxygen2 comments of the package's R files, for simple markup.
  Currently covering `\emph{}`, `\bold{}` and `\strong{}`, `\href{}`, `\url{}`, `\code{}`, the `\link{}` variants and `\linkS4class{}`.
- Enable Markdown in roxygen blocks: the `Config/roxygen2/markdown` field is added to `DESCRIPTION` when it is missing,
  and when the field exists without Markdown enabled, you are told what to change.
- Let you convert in stages through the `scope` argument,
  which helps isolate mostly automated changes from changes that require review.
- Point at what is left: [`find_rd()`](https://roxygen2md.r-lib.org/reference/find_rd.html) lists the roxygen2 comment lines in your R files that still contain Rd-like markup,
  whether or not the conversion covers that markup, and its result shows in a markers pane when printed in RStudio.
  Not every line it lists needs converting.

It does not try to:

- Run unattended:
  [`roxygen2md()`](https://roxygen2md.r-lib.org/reference/roxygen2md.html) and [`find_rd()`](https://roxygen2md.r-lib.org/reference/find_rd.html) are designed for interactive use, the substitutions are not completely safe,
  and you should carefully examine the results.
  [`cruise_control()`](https://roxygen2md.r-lib.org/reference/cruise_control.html) converts and commits, stage by stage, but it does not judge the results.
  It stops after each stage, and commits only with the next call: review the changes before, whether you or a coding agent makes that call.
  A branch of its own is a good place for this.
- Find a Markdown translation for every nested construct:
  replacements are incomplete and not perfect, and a manual or AI-assisted finish is likely to be required.
- Convert sources in other encodings:
  the package's `DESCRIPTION` must declare `UTF-8` or `ASCII`, so recode your files first if it does not.

## Installation

Install from CRAN using

``` r
install.packages("roxygen2md")
```

Get the latest development version from GitHub with:

``` r
# install.packages("pak", repos = sprintf("https://r-lib.github.io/p/pak/stable/%s/%s/%s", .Platform$pkgType, R.Version()$os, R.Version()$arch))
pak::pak("r-lib/roxygen2md")
```

## Usage

In your package directory, run

``` r
roxygen2md::roxygen2md()
```

If you are using RStudio, choose the item "Rd to Markdown" from your "Addins" menu.

You will be guided through the process.

At any time, choose the item "Find Rd" from your "Addins" menu, or run [`find_rd()`](https://roxygen2md.r-lib.org/reference/find_rd.html), to enumerate Rd elements in your R scripts.

## Step by step, for people and coding agents

Call this again and again in your package directory:

``` r
roxygen2md::cruise_control()
```

Each call runs one stage of the conversion and [`devtools::document()`](https://devtools.r-lib.org/reference/document.html), and says what has changed and what to check.
Review the changes, and edit the files where needed.
The next call commits the result to the current branch, with your edits, and runs the next stage, until nothing is left to convert.
A branch of its own is a good place for this.

[`cruise_control()`](https://roxygen2md.r-lib.org/reference/cruise_control.html) goes through the stages described below, and skips those that would change nothing.
It starts by updating the documentation to the installed version of roxygen2.
It commits only changes in `DESCRIPTION`, `NAMESPACE`, `R` and `man` that belong to a stage.
Before each commit, it runs [`devtools::document()`](https://devtools.r-lib.org/reference/document.html), and stops if this changes a file.
It does not repeat a stage that you have undone, but asks what to do.
A field in `DESCRIPTION` keeps Rd markup on purpose, see [`?cruise_control`](https://roxygen2md.r-lib.org/reference/cruise_control.html).
The function also returns a list, for use in a program, and each call can run in a new R session.

When a coding agent runs [`roxygen2md()`](https://roxygen2md.r-lib.org/reference/roxygen2md.html), it is pointed to [`cruise_control()`](https://roxygen2md.r-lib.org/reference/cruise_control.html).
The file [`standalone-agent.R`](https://github.com/r-lib/roxygen2md/blob/main/R/standalone-agent.R) detects agents.
Use it in your own package with `usethis::use_standalone("r-lib/roxygen2md", "agent")`.

## Converting large packages

For larger existing packages, a three-stage workflow is recommended,
using `roxygen2md(scope = "none")`, `"simple"` and `"full"` in sequence:

- `"none"` only enables Markdown in `DESCRIPTION`
- `"simple"` only converts elements like `\code{}` and `\emph{}`
- `"full"` runs all conversions
- `"unlink"` splits complicated `\code{}` tags with embedded `\link{}`

This helps isolating mostly automated changes from changes that require review.
After this [`find_rd()`](https://roxygen2md.r-lib.org/reference/find_rd.html) shows the lines that still contain Rd-like markup.

See <https://github.com/rstudio/rmarkdown/pull/1583> for an example conversion.

### Baseline

After `roxygen2md(scope = "none")`, interpretation of Markdown elements is enabled.
Running [`devtools::document()`](https://devtools.r-lib.org/reference/document.html) should ideally lead to whitespace-only changes in the `.Rd` files,
this can be verified with `git diff -w -- man` or with a visual diff tool like Meld or diffuse.
Make sure that enabling of Markdown doesn't add unwanted artifacts.
(The second commit in the example PR was necessary due to such artifacts -- the underscore has a special meaning in Markdown.)

### Simple conversion

Running `roxygen2md(scope = "simple")` after `"none"` (and running [`devtools::document()`](https://devtools.r-lib.org/reference/document.html)) should lead to changes in R files mostly,
only very few `.Rd` files should be changed.
Again, make sure this doesn't add unwanted artifacts.

### Removing links

Optionally, run `roxygen2md(scope = "unlink")` after `"simple"` (and running [`devtools::document()`](https://devtools.r-lib.org/reference/document.html)).
This replaces all instances of `\link{...}` with `...`.
This isn't a valid conversion,
but a helper to split up complex instances of `\code{...\link{...}...}` for which no easy-to-read translation to Markdown exists.
Use a visual diff tool like Meld or diffuse to quickly iterate through all changes and keep only those that are intended.
Run [`devtools::document()`](https://devtools.r-lib.org/reference/document.html) and commit if necessary.

Consider inserting `@seealso` tags to link to functions instead.
Render the documentation with [pkgdown](https://pkgdown.r-lib.org/) to take advantage of its [auto-link feature](https://pkgdown.r-lib.org/articles/linking.html) -- all functions gain automatic links without the need for further markup.

### Full conversion

Running [`roxygen2md()`](https://roxygen2md.r-lib.org/reference/roxygen2md.html) after `scope = "simple"` (and running [`devtools::document()`](https://devtools.r-lib.org/reference/document.html)) converts all `\link{}` expressions.
This is the trickiest part of the entire conversion.
Due to the staged approach, the changeset is reduced to a minimum.
Review carefully, luckily `R CMD check` catches bad links introduced in this stage.

### Manual conversion

The [`find_rd()`](https://roxygen2md.r-lib.org/reference/find_rd.html) function shows the positions of lines that still contain Rd-like markup.
In RStudio, a markers pane will open.

## Limitations

The package's `DESCRIPTION` must have its `Encoding` field set to `UTF-8` or `ASCII`:

    Encoding: UTF-8

If you use a different encoding, please recode your files with [`recode`](https://linux.die.net/man/1/recode) or a similar tool and update the `Encoding` field before proceeding.
Example:

``` sh
recode latin1..utf8 R/*
```

GPL-3 © Kirill Müller

------------------------------------------------------------------------

## Code of Conduct

Please note that the roxygen2md project is released with a [Contributor Code of Conduct](https://roxygen2md.r-lib.org/CODE_OF_CONDUCT.html).
By contributing to this project, you agree to abide by its terms.
