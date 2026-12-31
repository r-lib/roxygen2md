#' Convert a package to Markdown, stage by stage
#'
#' @description
#' Call this function again and again in the package directory, until nothing is left to convert.
#' Each call runs one stage of the conversion and `devtools::document()`, and says what to check.
#' Review the changes, and edit the files where needed.
#'
#' **The next call commits the changes to the current branch, with your edits**, and runs the next stage.
#' A branch of its own is a good place for this.
#' The function drives, and you keep your hands on the wheel: the substitutions are not completely safe.
#'
#' @details
#' These are the stages, those that would change nothing are skipped:
#'
#' - `"document"`: Update the documentation with the installed version of roxygen2,
#'   so that these changes don't mix with those from the conversion.
#' - `"encoding"`: Declare the encoding in `DESCRIPTION`, if all files are in UTF-8.
#'   Files in other encodings are only listed, please convert them by hand.
#' - `"none"`, `"simple"`, `"full"`: Do the same as [roxygen2md()] with this `scope`, except for generated files, such as `R/RcppExports.R`.
#'
#' You can stop at any time, commit by hand instead, and continue later in a new R session.
#' Without git, each call runs a stage and commits nothing, and undone changes are not recognized.
#'
#' # What is committed
#'
#' Only changes in `DESCRIPTION`, `NAMESPACE`, `R` and `man` are committed, and only if they are from a stage, including your edits.
#' Other changes in the repository stay as they are, also if they are staged.
#' If there are changes in these paths without a stage, the function asks you to commit them or to set them aside.
#'
#' With uncommitted changes in these paths, each call runs `devtools::document()` first, and expects that this changes no file.
#' Otherwise it stops there, typically because a comment was edited without documenting again.
#' Look at the new changes, and call the function again.
#' This check is left out if the installed roxygen2 is newer than the version in `DESCRIPTION`.
#'
#' # Keep Rd markup on purpose
#'
#' A stage runs only once.
#' If you discard or revert its changes, change lines back to Rd, or add new Rd markup later, the function asks what to do.
#' To convert the lines, call [roxygen2md()].
#' To keep them, add the field `Config/roxygen2md/keep` to `DESCRIPTION`:
#' with the value `simple`, the stage `"simple"` is skipped, and with the value `full`, the entire conversion is.
#'
#' Stages that have run are recognized by a line in the message of their commit, `Roxygen2md-Stage:`, and by a file in the git directory.
#' Keep this line if you squash the commits.
#'
#' @return A list, invisibly, with the following elements:
#'
#' - `status`: `"review"` if a stage was run and its changes wait for a review,
#'   `"action"` if you need to decide or to do something before the function can go on,
#'   and `"done"` if nothing is left to convert.
#'   Only repeat the call without a change of your own after `"review"`.
#' - `stage`: The name of the stage that was run or needs an action, or `NA`.
#' - `text`: What the function has printed about this, a character vector.
#' - `files`: The files that this call has changed and not committed.
#' - `lines`: A data frame with columns `file`, `line`, and `text`: the lines that need a decision,
#'   or the lines with Rd markup left at the end, not all of them need converting.
#' - `committed`: `NULL`, or a list with the `stage`, `hash` and `message` of the commit that this call has made.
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
  inform_text(step$text)
  invisible(step)
}

cruise_control_local <- function() {
  invalid <- find_invalid_files()
  if (length(invalid) > 0) {
    return(new_step("action", "encoding", c(
      "!" = paste0("Not in UTF-8: ", code_list(invalid)),
      ">" = paste0("Find out the encoding of each file, and convert only these by hand. ", then_next)
    )))
  }

  # A package in a directory that the repository ignores is not under version control
  use_git <- length(git("ls-files", "--cached", "--others", "--exclude-standard", "--", "DESCRIPTION")) > 0
  committed <- NULL
  if (use_git) {
    step <- check_repository()
    if (is.null(step) && length(git_changed()) > 0) {
      stage <- find_waiting_stage()
      step <- check_changes(stage)
      if (is.null(step)) {
        committed <- commit_stage(stage)
        # A hook can change files
        step <- if (length(git_changed()) > 0) check_changes(NULL)
      }
    }
    if (!is.null(step)) {
      step["committed"] <- list(committed)
      return(step)
    }
  }

  todo <- find_stage()
  advice <- if (identical(todo$stage, "none")) markdown_advice()
  step <- if (is.null(todo)) {
    step_done()
  } else if (!is.null(advice)) {
    new_step("action", "none", c(
      "!" = "A field in `DESCRIPTION` is in the way of enabling Markdown",
      ">" = paste0(cli::ansi_strip(advice), ". ", then_next),
      ">" = paste0("Or convert nothing: ", keep_command("full"), ".")
    ))
  } else if (use_git && has_run(todo$stage)) {
    step_undone(todo)
  } else {
    run_stage(todo, use_git)
  }
  step["committed"] <- list(committed)
  step
}

new_step <- function(status, stage, text, files = character(), lines = empty_lines()) {
  list(status = status, stage = stage, text = text, files = files, lines = lines, committed = NULL)
}

# Stages -----------------------------------------------------------------------

# In this order, except for `"document"`, which comes first and depends on the version of roxygen2
stages <- c("encoding", "none", "simple", "full")

commit_messages <- c(
  document = "docs: Update documentation with current roxygen2",
  encoding = "chore: Declare the encoding",
  none = "docs: Enable Markdown in roxygen2 comments",
  simple = "docs: Convert simple Rd markup to Markdown",
  full = "docs: Convert Rd links to Markdown"
)

# The first stage that is still needed, with the lines to convert, or `NULL`
find_stage <- function() {
  keep <- desc::desc_get("Config/roxygen2md/keep")[[1]]
  has_comments <- nrow(find_lines(find_source_files(), function(text, path) get_roxy_lines(text))) > 0
  if (keep %in% "full" || !has_comments) {
    return(NULL)
  }

  for (stage in setdiff(stages, if (keep %in% "simple") "simple")) {
    lines <- find_work(stage)
    if (nrow(lines) > 0) {
      # Documenting comes first, but only if there is anything else to do
      stage <- if (is_roxygen2_newer()) "document" else stage
      return(list(stage = stage, lines = if (stage == "document") find_work(stage) else lines))
    }
  }
}

# The lines that a stage converts. For the other stages, one line stands for the change in `DESCRIPTION`.
find_work <- function(stage) {
  is_needed <- switch(stage,
    document = is_roxygen2_newer(),
    encoding = !is_encoding_declared(),
    none = !is_roxygen_field_markdown(),
    return(find_pending(stage))
  )
  tibble::tibble(file = "DESCRIPTION", line = NA_integer_, text = "")[is_needed, ]
}

find_pending <- function(scope) {
  # The conversion itself warns, too
  suppressWarnings(find_lines(find_source_files(), function(text, path) text != convert_lines(text, scope, path)))
}

run_stage <- function(todo, use_git) {
  stage <- todo$stage
  old <- hash_files()

  tryCatch(
    {
      if (stage %in% c("document", "encoding") && !is_encoding_declared()) {
        desc::desc_set("Encoding", "UTF-8")
      } else if (stage == "none") {
        add_roxygen_field()
      } else if (stage %in% c("simple", "full")) {
        changed <- transform_lines(unique(todo$lines$file), function(text, path) convert_lines(text, stage, path), verbose = FALSE)
        if (anyNA(changed)) {
          cli::cli_abort("Could not convert {.file {names(changed)[is.na(changed)]}}.")
        }
      }
      document_package()

      following <- find_stage()$stage
      if (identical(following, stage)) {
        cli::cli_abort("The stage {.val {stage}} is still needed after it was run.")
      }
    },
    error = function(cnd) {
      files <- find_changed_files(old)
      abort_text(cnd, c(
        paste0("The stage `", stage, "` failed half way."),
        i = if (length(files) == 0) "No file has changed." else paste0("Files that have changed: ", code_list(files), "."),
        i = if (use_git) "Nothing was committed, and the next call will not commit these changes.",
        if (use_git && length(files) > 0) {
          c(">" = paste0("To start again: ", stash_command(), "."), ">" = paste0("Or finish the stage by hand: run `devtools::document()`, then ", commit_command(stage), "."))
        }
      ))
    }
  )

  if (use_git) {
    log_stage(todo)
  }

  files <- find_changed_files(old)
  # The text may not mean a call
  lines <- if (stage == "full") {
    find_lines(unique(todo$lines$file), function(text, path) {
      seq_along(text) %in% todo$lines$line[todo$lines$file == path] & grepl("\\[`?[^][`]+\\(\\)`?\\]", text)
    })
  }
  count <- cli::pluralize("{nrow(todo$lines)} line{?s} in {length(unique(todo$lines$file))} file{?s}")
  title <- switch(stage,
    document = paste0("Updated the documentation with roxygen2 ", installed_roxygen2_version()),
    encoding = "Declared the encoding in `DESCRIPTION`",
    none = "Enabled Markdown in `DESCRIPTION`",
    simple = paste0("Converted simple markup, such as `\\code{}` and `\\emph{}`: ", count),
    full = paste0("Converted links: ", count)
  )
  rest <- if (is.null(following)) "Nothing is left to convert after that." else paste0("The next stage is `", following, "`.")
  new_step("review", stage, files = files, lines = lines %||% empty_lines(), text = c(
    v = title,
    i = paste0("Changed files: ", code_list(files), "."),
    set_names(as.character(review_hints(stage)), "!"),
    format_lines(lines),
    if (use_git) {
      c(
        i = paste0("To see the changes: `git diff -w -- ", git_path_list(), "`. To discard them: ", stash_command(), "."),
        ">" = paste0(
          "Nothing is committed yet. Edit the files where needed, and run `devtools::document()`. The next call of `cruise_control()` commits all of this to the branch `",
          git_head()$branch, "`. ", rest
        )
      )
    } else {
      c(
        i = "Without git, nothing is committed, and lines that you change back to Rd are converted again.",
        ">" = paste0("Edit the files where needed, and run `devtools::document()`. Then call `cruise_control()` again. ", rest)
      )
    }
  ))
}

# With `scope = "full"`, simple markup is only converted next to links, for `Config/roxygen2md/keep: simple`
convert_lines <- function(text, scope, path) {
  new_text <- markdownify_roxy_lines(text, scope, path)
  if (scope == "full") {
    links <- new_text != markdownify_roxy_lines(text, "simple", path)
    # Markup that spans lines must be converted as a whole
    spans <- new_text != text
    group <- cumsum(c(TRUE, diff(spans) != 0))[seq_along(text)]
    spans[spans] <- new_text[spans] != markdownify(text[spans], "full")
    keep <- !(links | (spans & group %in% group[links]))
    new_text[keep] <- text[keep]
  }
  new_text
}

# What to look for in the changes
review_hints <- function(stage) {
  switch(stage,
    document = "Check that no text or topic got lost.",
    none = c(
      "Check that the changes in `man` are whitespace only, or intended. Markdown now interprets `_`, `*`, backticks, `[]` and `<>`.",
      "Where this is not intended, put code in backticks, or escape the character with a backslash."
    ),
    simple = "Check that only very few files in `man` have changed, and that no backticks show up there, for example inside other Rd markup.",
    full = c(
      "Check that there are no links inside backticks, such as `` `f([x])` ``, and see the messages above for links that don't work.",
      if (desc::desc_get("Config/roxygen2md/keep") %in% "simple") {
        "Simple markup next to links was converted, too. Change it back where you keep it as Rd."
      },
      paste0(
        "Decide for each link that is now `[x()]`: the help shows parentheses, although the text may not mean a call, for example for a class or a data set. ",
        "To keep the text as it was, use ``[`x`]``, ``[`x`][pkg::x]`` or ``[`x`][y]``."
      )
    )
  )
}

step_undone <- function(todo) {
  stage <- todo$stage
  command <- switch(stage,
    document = "devtools::document()",
    encoding = "desc::desc_set(\"Encoding\", \"UTF-8\")",
    paste0("roxygen2md::roxygen2md(\"", stage, "\")")
  )
  lines <- todo$lines[!is.na(todo$lines$line), ]
  new_step("action", stage, lines = lines, text = c(
    "!" = paste0("The stage `", stage, "` has already run, and is needed again"),
    i = "Its changes were discarded or reverted, or there is new markup. It does not run a second time without your decision.",
    format_lines(lines),
    ">" = paste0("To run it after all: `", command, "`, then review and commit the changes."),
    ">" = paste0("To skip it for good: ", keep_command(if (stage == "simple") "simple" else "full"), ", then commit `DESCRIPTION`."),
    ">" = then_next
  ))
}

step_done <- function() {
  left <- find_lines(find_source_files(), function(text, path) get_roxy_lines(text) & lengths(find_macros(text)) > 0)
  macros <- unique(unlist(find_macros(left$text)))
  new_step("done", NA_character_, lines = left, text = c(
    v = "Done, nothing is left to convert",
    if (nrow(left) > 0) {
      c(
        i = paste0("These macros remain: ", code_list(paste0("\\", macros), Inf), "."),
        i = paste0(
          "Optionally, convert some of them by hand, such as lists, line breaks with `\\cr`, or nested code and links. ",
          "Others, such as `\\eqn{}`, `\\describe{}` or `\\dontrun{}`, are right as they are."
        ),
        format_lines(left)
      )
    }
  ))
}

# Uncommitted changes ----------------------------------------------------------

check_repository <- function() {
  head <- git_head()
  text <- if (git_is_busy()) {
    "Finish or abort the merge, rebase, or similar operation in this repository first"
  } else if (head$commit == "(initial)") {
    "Commit the package before the conversion"
  } else if (head$branch == "(detached)") {
    "No branch is checked out, create or switch to one first"
  }
  if (!is.null(text)) {
    new_step("action", NA_character_, c("!" = text, ">" = then_next))
  }
}

# Returns `NULL` if the changes can be committed for this stage
check_changes <- function(stage) {
  by_hand <- c(
    ">" = paste0("Commit them: ", commit_command(stage), "."),
    ">" = paste0("Or set them aside: ", stash_command(), "."),
    ">" = then_next
  )
  changed <- paste0("Uncommitted changes in ", code_list(git_changed()))

  if (is_roxygen2_newer()) {
    # Documenting is a stage of its own then
    why <- "`devtools::document()` was not run, because the installed roxygen2 is newer than the version in `DESCRIPTION`. Its changes would mix with yours."
    return(new_step("action", stage %||% NA_character_, c("!" = changed, i = why, by_hand)))
  }

  old <- hash_files()
  tryCatch(document_package(), error = function(cnd) {
    abort_text(cnd, c(
      "`devtools::document()` failed with the uncommitted changes.",
      i = "Nothing was committed. Fix this, and call `cruise_control()` again."
    ))
  })
  files <- find_changed_files(old)

  if (length(files) > 0) {
    new_step("action", stage %||% NA_character_, files = files, text = c(
      "!" = paste0("`devtools::document()` has changed ", code_list(files)),
      i = "Typically, a comment was edited without documenting again. Nothing was committed.",
      ">" = paste0("Look at these changes. ", then_next)
    ))
  } else if (is.null(stage)) {
    new_step("action", NA_character_, c("!" = changed, i = "They are not from a stage that waits for a commit.", by_hand))
  }
}

commit_stage <- function(stage) {
  paths <- git_paths()
  tryCatch(
    {
      # Only for new files, the commit takes the paths from the working tree, and leaves other staged changes alone
      git("add", "--", paths)
      git("commit", "--quiet", "--message", commit_messages[[stage]], "--message", stage_line(stage), "--", paths)
    },
    error = function(cnd) {
      abort_text(cnd, c(
        paste0("Could not commit the stage `", stage, "`."),
        i = "All changes are still there. Fix the cause, and call `cruise_control()` again.",
        i = paste0("Or set them aside: ", stash_command(), ".")
      ))
    }
  )

  committed <- list(stage = stage, hash = git("rev-parse", "--short", "HEAD"), message = commit_messages[[stage]])
  # At once, the next stage can fail
  inform_text(c(v = paste0(
    "Committed ", committed$hash, " \"", committed$message, "\", to undo: `git revert --no-edit ", committed$hash, "`"
  )))
  committed
}

# Stages that have run ---------------------------------------------------------

# A file in the git directory has a line for each stage: commit and branch where it ran, number of lines from `find_work()`, and label.
log_path <- function() {
  git("rev-parse", "--git-path", paste0("roxygen2md-", desc::desc_get("Package")[[1]]))
}

log_stage <- function(todo) {
  head <- git_head()
  cat(head$commit, head$branch, nrow(todo$lines), stage_label(todo$stage), "\n", file = log_path(), append = TRUE)
}

read_log <- function() {
  path <- log_path()
  log <- if (file.exists(path)) strsplit(readLines(path), " ", fixed = TRUE)
  map(log, set_names, c("commit", "branch", "lines", "label"))
}

# Documenting is needed again with each new version of roxygen2
stage_label <- function(stage) {
  if (stage == "document") paste0("document-", installed_roxygen2_version()) else stage
}

# In the message of a commit, for clones and merged branches
stage_line <- function(stage) {
  paste("Roxygen2md-Stage:", desc::desc_get("Package")[[1]], if (!is.null(stage)) stage_label(stage))
}

# The stage that the uncommitted changes are from, or `NULL`
find_waiting_stage <- function() {
  log <- read_log()
  last <- if (length(log) > 0) log[[length(log)]]
  if (is.null(last) || last[["commit"]] != git_head()$commit) {
    return(NULL)
  }
  stage <- sub("-.*", "", last[["label"]])
  # Otherwise, all of it was discarded, and these are other changes
  if (nrow(find_work(stage)) < as.integer(last[["lines"]])) stage
}

has_run <- function(stage) {
  branch <- git_head()$branch
  logged <- map(read_log(), function(x) if (x[["branch"]] == branch) x[["label"]])
  start <- stage_line(NULL)
  message <- trimws(git("rev-list", "--format=%B", paste0("--grep=", start), "HEAD"))
  committed <- substring(message[startsWith(message, start)], nchar(start) + 1)

  # Later stages build on earlier ones
  labels <- if (stage == "document") stage_label(stage) else stages[seq(match(stage, stages), length(stages))]
  any(labels %in% c(unlist(logged), committed))
}

# Package ----------------------------------------------------------------------

document_package <- function() {
  withCallingHandlers(
    devtools::document(proj_get()),
    # Keeps the messages that matter visible
    message = function(cnd) {
      if (grepl("^(Writing|. (Updating|Loading)) ", cli::ansi_strip(conditionMessage(cnd)))) {
        tryInvokeRestart("muffleMessage")
      }
    }
  )
}

# The contents of all files that a stage can change
hash_files <- function() {
  files <- c("DESCRIPTION", "NAMESPACE", dir(c("R", "man"), recursive = TRUE, full.names = TRUE))
  files <- files[file.exists(files)]
  set_names(hash_file(files), files)
}

find_changed_files <- function(old) {
  new <- hash_files()
  files <- union(names(old), names(new))
  files[!(paste(files, old[files]) == paste(files, new[files]))]
}

find_source_files <- function() {
  files <- find_r_files()
  files[!is_generated(files)]
}

find_invalid_files <- function() {
  files <- c("DESCRIPTION", find_r_files(), if (!is_encoding_declared()) dir("man", "[.][rR]d$", full.names = TRUE))
  files[!map_lgl(files, function(path) all(validUTF8(readLines(path, warn = FALSE))))]
}

is_encoding_declared <- function() {
  desc::desc_get("Encoding") %in% c("UTF-8", "ASCII")
}

installed_roxygen2_version <- function() getNamespaceVersion("roxygen2")[[1]]

# An older roxygen2 leaves the version in `DESCRIPTION` alone, documenting would not lead anywhere
is_roxygen2_newer <- function() {
  # Since roxygen2 8.0.0, the version is in the first of these fields
  fields <- desc::desc_get(c("Config/roxygen2/version", "RoxygenNote"))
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

# Macros with an argument, and the common ones without
find_macros <- function(text) {
  regmatches(
    text,
    gregexpr("(?<=(?<!\\\\)\\\\)(?:(?:cr|dots|item|ldots|R|tab)\\b|[a-zA-Z0-9]+(?= *[\\[{]))", text, perl = TRUE)
  )
}

is_generated <- function(files) {
  map_lgl(files, function(path) {
    header <- brio::read_lines(path, n = 5)
    any(grepl("^#.*(do not edit by hand|generated by .*compileAttributes)", header, ignore.case = TRUE, useBytes = TRUE))
  })
}

# Text -------------------------------------------------------------------------

then_next <- "Then call `cruise_control()` again."

keep_command <- function(scope) {
  paste0("`desc::desc_set(\"Config/roxygen2md/keep\", \"", scope, "\")`")
}

git_path_list <- function() paste(git_paths(), collapse = " ")

# Without a message, git would open an editor
commit_command <- function(stage) {
  message <- if (is.null(stage)) "<describe the changes>" else c(commit_messages[[stage]], stage_line(stage))
  paste0("`git add -- ", git_path_list(), "`, then `git commit", paste0(" -m \"", message, "\"", collapse = ""), " -- ", git_path_list(), "`")
}

stash_command <- function() {
  paste0("`git stash push --include-untracked -- ", git_path_list(), "`")
}

format_lines <- function(lines, max = 50) {
  text <- paste0(lines$file, ":", lines$line, ": ", lines$text, recycle0 = TRUE)
  if (length(text) > max) {
    more <- table(lines$file[-seq_len(max)])
    text <- c(text[seq_len(max)], paste0("More lines, see `lines` in the returned list: ", paste0(names(more), " (", more, ")", collapse = ", ")))
  }
  set_names(text, rep(" ", length(text)))
}

inform_text <- function(text) {
  # Commands and locations must stay on one line
  local_options(cli.width = 10000L)
  cli::cli_inform(escape_braces(text))
}

abort_text <- function(cnd, text) {
  local_options(cli.width = 10000L)
  cli::cli_abort(escape_braces(text), parent = cnd, call = NULL)
}

escape_braces <- function(x) {
  gsub("}", "}}", gsub("{", "{{", x, fixed = TRUE), fixed = TRUE)
}

code_list <- function(x, max = 10) {
  out <- paste0("`", x[seq_len(min(length(x), max))], "`", collapse = ", ")
  if (length(x) > max) paste0(out, ", and ", length(x) - max, " more") else out
}
