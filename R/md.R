#' Convert from Rd to Markdown in roxygen2 comments
#'
#' Performs various substitutions in all `.R` files in a package to make use of the Markdown functionality in `roxygen2`.
#' This function is designed for interactive use, see [markdownify()] for details on the transformations.
#' Also attempts to enable Markdown support in `roxygen2`, unless it is enabled already:
#' with roxygen2 8.0.0 and later, by adding the `Config/roxygen2/markdown` field to `DESCRIPTION`,
#' with older versions, which ignore that field, by adding the `Roxygen` field.
#' If `DESCRIPTION` already has a field that doesn't enable Markdown, you are told what to change.
#' `Config/roxygen2/markdown` takes precedence over the `Roxygen` field.
#' Carefully examine the results after running this function!
#'
#' @param scope The scope of transformations:
#'   `"simple"` runs only transformations that shouldn't substantially change the resulting `.Rd` files,
#'   `"full"` runs all transformations.
#'   In larger packages, run `"none"`, double-check and track the changes, and then run `"simple"` and then `"full"`.
#'
#' @return List of changed files, invisibly
#'
#' @export
#' @examples
#' if (interactive()) {
#'   # Convert roxygen to Markdown in one run
#'   roxygen2md()
#' }
#'
#' # Alternatively, convert in three steps:
#' if (interactive()) {
#'   # 1. Enable Markdown processing
#'   roxygen2md("none")
#'
#'   menu("Please examine/commit the changes and press 1 <enter> to continue.")
#'
#'   # 2. Convert simple markup
#'   roxygen2md("simple")
#'
#'   menu("Please examine/commit the changes and press 1 <enter> to continue.")
#'
#'   # 3. (Optionally) Remove some of the \code{} expressions
#'   roxygen2md("unlink")
#'
#'   menu(paste0(
#'     "Please remove all unwanted changes, commit the wanted ones, ",
#'     "and press 1 <enter> to continue."
#'   ))
#'
#'   # 4. Convert everything, including links
#'   roxygen2md("full")
#' }
roxygen2md <- function(scope = c("full", "simple", "unlink", "indent", "none")) {
  scope <- match.arg(scope)
  with_project(code = roxygen2md_local(scope))
}

roxygen2md_local <- function(scope) {
  files <- find_r_files()
  check_utf8()
  add_roxygen_field()
  transform_files(files, scope)
}

check_utf8 <- function() {
  encoding <- desc::desc_get("Encoding")
  if (is.null(encoding) || is.na(encoding) || !(encoding %in% c("UTF-8", "ASCII"))) {
    abort(c(
      "roxygen2md requires UTF-8 encoding.",
      i = "Please make sure that the DESCRIPTION file contains a field `Encoding: UTF-8`."
    ))
  }
}

add_roxygen_field <- function() {
  roxygen_field <- desc::desc_get("Roxygen")
  if (is_roxygen_field_markdown(roxygen_field)) {
    return()
  }

  advice <- markdown_advice()
  if (!is.null(advice)) {
    ui_todo("{advice}")
    return(invisible())
  }

  if (has_roxygen2_config()) {
    desc::desc_set("Config/roxygen2/markdown" = "TRUE")
  } else {
    desc::desc_set("Roxygen" = "list(markdown = TRUE)")
  }
  ui_done("Updated {ui_path('DESCRIPTION')}")

  invisible()
}

# What to change in `DESCRIPTION` by hand to enable Markdown,
# `NULL` if no field is in the way and the right one can be added
markdown_advice <- function() {
  roxygen_field <- desc::desc_get("Roxygen")

  # roxygen2 lets this field override `Roxygen`, adding the latter would have no effect.
  # A broken `Roxygen` field must be fixed first, roxygen2 fails on it regardless.
  config_field <- get_config_markdown()
  if (!is.na(config_field) && is_valid_roxygen_field(roxygen_field)) {
    return(paste0(
      "Set the ", ui_value("Config/roxygen2/markdown"), " field in ", ui_path("DESCRIPTION"),
      " to ", ui_code("TRUE"), ". Current value: ", ui_code(config_field)
    ))
  }

  if (is.na(roxygen_field)) {
    return(NULL)
  }

  # A broken `Roxygen` field gets the old advice, the new field would not help
  if (has_roxygen2_config() && is_valid_roxygen_field(roxygen_field)) {
    paste0(
      "Add ", ui_code("Config/roxygen2/markdown: TRUE"), " to ", ui_path("DESCRIPTION"),
      ". Current value of the ", ui_value("Roxygen"), " field: ", ui_code(roxygen_field)
    )
  } else {
    paste0(
      "Update the ", ui_value("Roxygen"), " field in ", ui_path("DESCRIPTION"),
      " to include ", ui_code("list(markdown = TRUE)"), ". Current value: ", ui_code(roxygen_field)
    )
  }
}

is_roxygen_field_markdown <- function(roxygen_field = desc::desc_get("Roxygen")) {
  # Same precedence and parsing as roxygen2::load_options() since roxygen2 8.1.0
  config_field <- get_config_markdown()
  if (!is.na(config_field)) {
    # scan() warns about unbalanced quotes
    config_values <- suppressWarnings(
      scan(text = config_field, what = "character", sep = ",", strip.white = TRUE, quiet = TRUE)
    )
    return(is_valid_roxygen_field(roxygen_field) && isTRUE(as.logical(toupper(config_values))))
  }

  if (is.na(roxygen_field)) {
    return(FALSE)
  }
  roxygen_field_new <- "list(markdown = TRUE)"
  if (identical(unname(roxygen_field), roxygen_field_new)) {
    return(TRUE)
  }

  roxygen_field_val <- try_eval_text(roxygen_field)
  isTRUE(roxygen_field_val$markdown)
}

get_config_markdown <- function() {
  # Older versions of roxygen2 ignore the field
  if (!has_roxygen2_config()) {
    return(NA_character_)
  }
  desc::desc_get("Config/roxygen2/markdown")
}

has_roxygen2_config <- function() {
  # The version of the loaded roxygen2 decides, since that is the one that will run,
  # not a version that happens to be installed elsewhere in the library.
  requireNamespace("roxygen2", quietly = TRUE) &&
    package_version(getNamespaceVersion("roxygen2")) >= "8.0.0"
}

is_valid_roxygen_field <- function(roxygen_field) {
  if (is.na(roxygen_field)) {
    return(TRUE)
  }
  tryCatch(
    {
      eval(parse(text = roxygen_field))
      TRUE
    },
    error = function(e) FALSE
  )
}

try_eval_text <- function(text) {
  tryCatch(
    eval(parse(text = text)),
    error = function(e) NULL
  )
}
