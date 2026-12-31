<!-- NEWS.md is maintained by https://fledge.cynkra.com, contributors should not edit this file -->

# roxygen2md 1.1.0 (2027-01-07)

## Features

- New `cruise_control()` converts a package to Markdown in stages. Each call runs one stage and `devtools::document()`, and says what to check. The next call commits the reviewed changes to the current branch, with your edits, and goes on until nothing is left. `roxygen2md()` points to it if a coding agent is running.

- New standalone file `standalone-agent.R` with `is_agent()`, for other packages: `usethis::use_standalone("r-lib/roxygen2md", "agent")`.

## Bug fixes

- `roxygen2md("full")` keeps all lines if the text of a link is wrapped over several lines. Before, the last roxygen2 line of the file was lost, for example `@export` (#71).

- `roxygen2md("indent")` no longer treats the first lines of a comment as a continuation of a tag in the comment before.

- `roxygen2md()` recognizes Markdown enabled through `Config/roxygen2/markdown` in `DESCRIPTION`, and with roxygen2 8.0.0 or later it writes that field instead of `Roxygen`.

- The hint to update the `Config/roxygen2/markdown` field in `DESCRIPTION` no longer ends in a stray brace.

## Documentation

- New "Goals and non-goals" section in the README: the conversion covers simple markup, a manual or AI-assisted finish is likely to be required, and `roxygen2md()` and `find_rd()` are meant for interactive use.

- The README describes `find_rd()` as it works: it lists every roxygen2 comment line that still contains Rd-like markup, whether or not the conversion covers that markup.


# roxygen2md 1.0.1 (2024-02-18)

## Bug fixes

- Refine regular expression for matching roxygen2 blocks.

## Features

- Prefer brio over enc (#16, #21).
- New `"indent"` scope for adding indent to `@param` and `@return` tags.

## Documentation

- Prefer pak.
- Update code of conduct.
- Use tidytemplate.
- Package documentation.
- Fix URLs.

## Testing

- Use testthat edition 3.

## Uncategorized

- Internal changes only.
- Harmonize yaml formatting.
- Revert changes to matrix section.
- Reduce parallelism.
- Also check dev on cran-\* branches.
- Update hash key for dev.
- Remove R 3.3.
- Merge pull request #15 from r-lib/b-gha.
- New `scope = "unlink"` to help hunt down unwanted `\link{...}` elements.
- Same as previous version.


# roxygen2md 1.0.0 (2019-06-17)

Initial release.

- Function `roxygen2md()` that can be run in the package's directory and converts all roxygen2 comments to Markdown, guiding the user with helpful output.
    - The `DESCRIPTION` is edited if necessary, or a message is given that the user should edit themselves.
    - Runs `document()` automatically if `markdown = TRUE` in `DESCRIPTION`.
    - Perform only partial conversion by specifying the `scope` argument.
    - Makes use of `usethis::proj_get()`.
- Function `find_rd()` to find the remaining Rd syntax
- Function `markdownify()` converts Rd to Markdown in character vectors (#10, @alexpghayes).
- RStudio add-in with menu items "Rd to Markdown" and "Find Rd.
