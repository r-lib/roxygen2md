#' Say what comes next in the conversion to Markdown
#'
#' @description
#' Call this function again and again in the package directory to convert a package in stages, with a review after each.
#' It says which step comes next and why, which commands to run, what to check afterwards, and when to go on.
#' The function itself never changes anything:
#' you, or the coding agent that works for you, run the commands and judge the results.
#'
#' The next step follows from the package alone, from `DESCRIPTION`, the R files, and git.
#' You can stop at any time, and continue later in a new R session.
#'
#' @details
#' With uncommitted changes in `DESCRIPTION`, `NAMESPACE`, `R` or `man`, the next step is `"commit"`: review and commit them.
#' The commit tells the function that it can go on.
#' With everything committed, it is the first of the following steps that is still needed:
#'
#' - `"encoding"`: Convert the package to UTF-8.
#' - `"document"`: Update the documentation with the installed version of roxygen2,
#'   so that these changes don't mix with those from the conversion.
#' - `"none"`, `"simple"`, `"full"`: Run [roxygen2md()] with this `scope`.
#' - `"done"`: Nothing is left that [roxygen2md()] converts.
#'   Lines that still contain Rd markup are listed, not all of them need converting.
#'
#' Without git, the function can't see if you have reviewed the changes, and gives the hints for the review with each conversion.
#' Generated files, such as `R/RcppExports.R`, never ask for a conversion.
#'
#' # Keep Rd markup on purpose
#'
#' If you undo a part of a conversion, the function proposes the same step again.
#' To keep the remaining lines as they are, add the field `Config/roxygen2md/keep` to `DESCRIPTION`:
#' with the value `simple`, the step `"simple"` is skipped, and with the value `full`, all conversions are.
#'
#' @return A list, invisibly, with the following elements:
#'
#' - `step`: The name of the step, `"commit"` or one of those listed under "Details".
#' - `done`: `TRUE` if the conversion is complete, `FALSE` otherwise.
#' - `title`: What to do, in a few words.
#' - `why`: The reasons for this step.
#' - `commands`: A character vector of commands to run in this order, with names `"R"` or `"shell"`.
#'   If `why` asks for an edit by hand, that comes first.
#' - `check`: What to look for in the changes.
#' - `then`: When to go on, and other ways to do so.
#' - `lines`: A data frame with columns `file`, `line`, and `text`: the lines that the step converts,
#'   the lines with links that need a decision during the review, or the lines with Rd markup left at the end.
#'
#' @seealso [roxygen2md()] for the conversion, [find_rd()] for finding remaining Rd markup.
#' @export
#' @examples
#' if (interactive()) {
#'   # Repeat until nothing is left
#'   cruise_control()
#' }
cruise_control <- function() {
  package <- tryCatch(suppressWarnings(read.dcf("DESCRIPTION", "Package")), error = function(e) NA)
  if (length(package) == 0 || is.na(package[1])) {
    cli::cli_abort("{.fn cruise_control} must be called in the directory of a package, {.path {getwd()}} is none.")
  }

  step <- with_project(code = cruise_control_local(), quiet = TRUE)
  inform_step(step)
  invisible(step)
}

cruise_control_local <- function() {
  # A package in a directory that the repository ignores is not under version control
  use_git <- length(git("ls-files", "--cached", "--others", "--exclude-standard", "--", "DESCRIPTION")) > 0
  if (use_git) {
    if (!git_has_commit()) {
      return(new_step("commit", "Commit the package before the conversion", then = then_next("Commit it")))
    } else if (length(git_changed()) > 0) {
      return(step_commit())
    }
  }

  files <- find_r_files()
  step <- step_encoding(files)
  if (!is.null(step)) {
    return(step)
  }

  files <- files[!is_generated(files)]
  keep <- desc::desc_get("Config/roxygen2md/keep")[[1]]
  has_comments <- nrow(find_lines(files, function(text, path) get_roxy_lines(text))) > 0
  if (keep %in% "full" || !has_comments) {
    return(step_done(files))
  }

  simple <- if (keep %in% "simple") empty_lines() else find_lines(files, function(text, path) is_pending(text, "simple", path))
  full <- find_lines(files, function(text, path) is_pending(text, "full", path))

  is_markdown <- is_roxygen_field_markdown()
  if (is_markdown && nrow(simple) == 0 && nrow(full) == 0) {
    step_done(files)
  } else if (is_roxygen2_newer()) {
    step_document(use_git)
  } else if (!is_markdown) {
    step_none(use_git)
  } else if (nrow(simple) > 0) {
    step_convert("simple", "Convert simple markup, such as `\\code{}` and `\\emph{}`", simple, use_git)
  } else {
    step_convert("full", "Convert links", full, use_git)
  }
}

# Steps ------------------------------------------------------------------------

new_step <- function(step, title, why = character(), commands = character(), check = NULL, then = character(), lines = empty_lines()) {
  check <- as.character(check)
  list(step = step, done = step == "done", title = title, why = why, commands = commands, check = check, then = then, lines = lines)
}

step_commit <- function() {
  stages <- find_stages()
  changed <- git_changed()
  generated <- grep("^R/", changed[file.exists(changed)], value = TRUE)
  generated <- generated[is_generated(generated)]

  # Without a message, git would open an editor and wait
  message <- c(
    other = "<describe the changes>",
    encoding = "chore: Convert to UTF-8",
    keep = "docs: Keep Rd markup on purpose",
    document = "docs: Update documentation with current roxygen2",
    none = "docs: Enable Markdown in roxygen2 comments",
    simple = "docs: Convert simple Rd markup to Markdown",
    full = "docs: Convert Rd links to Markdown"
  )[[c("other", stages)[[length(stages) + 1]]]]

  lines <- if ("full" %in% stages) find_new_calls() else empty_lines()
  # Leaves other changes alone, also those that are staged
  paths <- paste(git_paths(), collapse = " ")
  new_step(
    "commit",
    "Review and commit the changes",
    why = c(
      paste0("Uncommitted changes in ", code_list(changed), "."),
      if (length(stages) == 0) "They may not come from a conversion. If these are not yours to commit, set them aside first.",
      if (length(generated) > 0) paste0("Generated files should change with their source only: ", code_list(generated), ".")
    ),
    commands = c(
      # With a newer roxygen2, documenting is a step of its own
      if (!is_roxygen2_newer()) c(R = "devtools::document()"),
      # Makes the diff show new files
      shell = paste("git add -N --", paths),
      shell = paste("git diff -w --ignore-blank-lines HEAD --", paths),
      shell = paste0("git commit -m \"", message, "\" -- ", paths)
    ),
    check = c(
      "If a command fails, fix that first, and commit nothing.",
      review_hints(stages),
      if (nrow(lines) > 0) "Run `git add` for each file whose lines below you have reviewed, and the next call lists only the others."
    ),
    then = then_next("Commit"),
    lines = lines
  )
}

step_encoding <- function(files) {
  files <- c("DESCRIPTION", files)
  invalid <- files[!map_lgl(files, is_utf8)]
  if (length(invalid) > 0) {
    return(new_step(
      "encoding",
      "Convert these files to UTF-8 by hand",
      why = paste0("Not in UTF-8: ", code_list(invalid), ". Find out the encoding of each file, and recode only these."),
      then = then_next()
    ))
  }

  if (!(desc::desc_get("Encoding") %in% c("UTF-8", "ASCII"))) {
    new_step(
      "encoding",
      "Declare the encoding",
      why = "All files are in UTF-8, but `DESCRIPTION` does not say so.",
      commands = c(R = "desc::desc_set(\"Encoding\", \"UTF-8\")"),
      then = then_next()
    )
  }
}

step_document <- function(use_git) {
  new_step(
    "document",
    "Update the documentation with the installed roxygen2",
    why = "The package was documented with an older roxygen2. This step keeps the changes from the update apart from the conversion.",
    commands = c(R = "devtools::document()"),
    check = if (!use_git) review_hints("document"),
    then = then_next()
  )
}

step_none <- function(use_git) {
  advice <- markdown_advice()
  if (is.null(advice)) {
    why <- "`DESCRIPTION` does not enable Markdown yet. This step changes nothing else, and shows how Markdown affects existing text."
    commands <- c(R = "roxygen2md::roxygen2md(\"none\")")
  } else {
    why <- paste0("A field in `DESCRIPTION` is in the way, please edit it. ", cli::ansi_strip(advice), ".")
    commands <- c(R = "devtools::document()")
  }
  new_step(
    "none",
    "Enable Markdown",
    why = why,
    commands = commands,
    check = if (!use_git) review_hints("none"),
    then = c(then_next(), if (!is.null(advice)) paste0("Or keep Markdown switched off, and convert nothing: ", keep_command("full"), "."))
  )
}

step_convert <- function(scope, title, pending, use_git) {
  new_step(
    scope,
    title,
    why = "The lines below have an equivalent in Markdown.",
    commands = set_names(paste0("roxygen2md::roxygen2md(\"", scope, "\")"), "R"),
    check = if (!use_git) review_hints(scope),
    then = then_next(),
    lines = pending
  )
}

step_done <- function(files) {
  left <- find_lines(files, function(text, path) get_roxy_lines(text) & lengths(find_macros(text)) > 0)
  macros <- unique(unlist(find_macros(left$text)))
  if (nrow(left) == 0) {
    return(new_step("done", "No Rd markup is left"))
  }
  new_step(
    "done",
    "Nothing is left that `roxygen2md()` converts",
    why = paste0("These macros remain: ", code_list(paste0("\\", macros), Inf), "."),
    check = paste0(
      "Optionally, convert some of the lines below by hand, such as lists, line breaks with `\\cr`, or nested code and links. ",
      "Others, such as `\\eqn{}`, `\\describe{}` or `\\dontrun{}`, are right as they are."
    ),
    lines = left
  )
}

then_next <- function(what = "Do this") {
  paste0(what, ", then call `roxygen2md::cruise_control()` again.")
}

keep_command <- function(scope) {
  paste0("`desc::desc_set(\"Config/roxygen2md/keep\", \"", scope, "\")`")
}

# What to look for in the changes
review_hints <- function(stages) {
  keep <- function(scope) {
    paste0("If you change lines back to Rd on purpose, also run ", keep_command(scope), ", or they are proposed again.")
  }
  hints <- list(
    document = "The changes come from the newer roxygen2 alone. No text or topic got lost.",
    none = c(
      "The changes in `man/` are whitespace only, or intended. Markdown now interprets `_`, `*`, backticks, `[]` and `<>` in the text.",
      "Where this is not intended, put code in backticks, or escape the character with a backslash."
    ),
    simple = c(
      "Only very few files in `man/` have changed, and no backticks show up there, for example inside other Rd markup or from `@rawRd`.",
      if (!("full" %in% stages)) keep("simple")
    ),
    full = c(
      paste0(
        "The help shows new parentheses for all links that become `[x()]` in the lines below, although the text may not mean a call, ",
        "as in \"returns a [tibble::tibble()]\", or for a data set, a class or a package. ",
        "Go through these links one by one. To keep the text as it was, use ``[`x`]``, ``[`x`][pkg::x]`` or ``[`x`][y]``."
      ),
      if (desc::desc_get("Config/roxygen2md/keep") %in% "simple") {
        "`roxygen2md(\"full\")` also converts the simple markup that you keep as Rd. Change these lines back."
      },
      "No links inside backticks, such as `` `f([x])` ``: they show up as text.",
      "All links work: see the messages from `devtools::document()`, and run `devtools::check()`.",
      keep("full")
    )
  )
  unlist(hints[stages], use.names = FALSE)
}

# The steps that have led to the uncommitted changes
find_stages <- function() {
  changed <- git_changed(filter = "M")
  # Files that were recoded can't be compared
  recoded <- !map_lgl(changed, function(path) all(validUTF8(git_show_head(path))))
  stages <- if (any(recoded)) "encoding" else character()
  changed <- changed[!recoded]

  if ("DESCRIPTION" %in% changed) {
    old <- desc::desc(text = git_show_head("DESCRIPTION"))
    fields <- compact(list(
      encoding = "Encoding",
      keep = "Config/roxygen2md/keep",
      document = roxygen2_version_fields,
      none = if (is_roxygen_field_markdown()) c("Config/roxygen2/markdown", "Roxygen")
    ))
    stages <- union(stages, names(keep(fields, function(x) !identical(old$get(x), desc::desc_get(x)))))
  }

  files <- grep("^R/.*[.][rR]$", changed, value = TRUE)
  files <- files[map_lgl(files, is_utf8)]
  for (scope in c("simple", "full")) {
    is_converted <- map_lgl(files, function(path) {
      old <- git_show_head(path)
      new <- brio::read_lines(path)
      # Also after a correction by hand, but not if a line is only removed or replaced
      sum(is_pending(new, scope, path)) < sum(is_pending(old, scope, path)) &&
        any(get_roxy_lines(new) & is_new(new, old) & grepl("[]`*>]", new))
    })
    if (any(is_converted)) {
      stages <- c(stages, scope)
    }
  }

  stages
}

# Changed lines with links that have parentheses, without files that are staged
find_new_calls <- function() {
  files <- intersect(git_changed(filter = "M"), git("diff", "--name-only", "--relative", "--no-ext-diff"))
  find_lines(grep("^R/.*[.][rR]$", files, value = TRUE), function(text, path) {
    get_roxy_lines(text) & grepl("\\[`?[^][`]+\\(\\)`?\\]", text) & is_new(text, git_show_head(path))
  })
}

is_new <- function(text, old) {
  if (length(text) == length(old)) text != old else !(text %in% old)
}

# Since roxygen2 8.0.0, the version is in the first of these fields
roxygen2_version_fields <- c("Config/roxygen2/version", "RoxygenNote")

installed_roxygen2_version <- function() getNamespaceVersion("roxygen2")[[1]]

# An older roxygen2 leaves the version in `DESCRIPTION` alone, documenting would not lead anywhere
is_roxygen2_newer <- function() {
  fields <- desc::desc_get(roxygen2_version_fields)
  current <- package_version(trimws(fields[!is.na(fields)][1]), strict = FALSE)
  is.na(current) || current < installed_roxygen2_version()
}

empty_lines <- function() {
  tibble::tibble(file = character(), line = integer(), text = character())
}

# `fun` takes the lines and the path of a file, and returns a logical vector
find_lines <- function(files, fun) {
  lines <- map(files, function(path) {
    text <- brio::read_lines(path)
    line <- which(fun(text, path))
    tibble::tibble(file = rep(path, length(line)), line = line, text = text[line])
  })
  do.call(rbind, c(list(empty_lines()), lines))
}

# Lines that a scope would still convert, for `scope = "full"` only what `scope = "simple"` leaves alone
is_pending <- function(text, scope, path) {
  before <- if (scope == "full") markdownify_roxy_lines(text, "simple", path) else text
  before != markdownify_roxy_lines(text, scope, path)
}

# Macros with an argument, and the common ones without
find_macros <- function(text) {
  regmatches(
    text,
    gregexpr("(?<=(?<!\\\\)\\\\)(?:(?:cr|dots|item|ldots|R|tab)\\b|[a-zA-Z0-9]+(?= *[\\[{]))", text, perl = TRUE)
  )
}

is_utf8 <- function(path) {
  all(validUTF8(readLines(path, warn = FALSE)))
}

is_generated <- function(files) {
  map_lgl(files, function(path) {
    header <- brio::read_lines(path, n = 5)
    any(grepl("^#.*(do not edit by hand|generated by .*compileAttributes)", header, ignore.case = TRUE, useBytes = TRUE))
  })
}

inform_step <- function(step, max_lines = 50) {
  # Commands and locations must stay on one line
  local_options(cli.width = 10000L)

  is_r <- names(step$commands) == "R"
  lines <- paste0(step$lines$file, ":", step$lines$line, ": ", step$lines$text, recycle0 = TRUE)
  if (length(lines) > max_lines) {
    more <- table(step$lines$file[-seq_len(max_lines)])
    more <- paste0(names(more), " (", more, ")", collapse = ", ")
    lines <- c(lines[seq_len(max_lines)], paste0("More lines, see `cruise_control()$lines`: ", more))
  }

  bullets <- list(
    i = step$why,
    "*" = paste0(ifelse(is_r, "In R: `", "In a shell: `"), step$commands, "`", recycle0 = TRUE),
    "!" = paste0("Check: ", step$check, recycle0 = TRUE),
    ">" = step$then,
    " " = lines
  )
  cli::cli_inform(escape_braces(c(
    paste0(if (step$done) "Done: " else "Next step: ", step$title),
    set_names(unlist(bullets, use.names = FALSE), rep(names(bullets), lengths(bullets)))
  )))
}

escape_braces <- function(x) {
  gsub("}", "}}", gsub("{", "{{", x, fixed = TRUE), fixed = TRUE)
}

code_list <- function(x, max = 10) {
  out <- paste0("`", x[seq_len(min(length(x), max))], "`", collapse = ", ")
  if (length(x) > max) paste0(out, ", and ", length(x) - max, " more") else out
}
