# Runs git in the current directory and returns the lines of the output,
# or `NULL` without git or a repository. Stops for any other error.
git <- function(...) {
  if (!nzchar(Sys.which("git"))) {
    return(NULL)
  }

  # The message is needed in English, in the encoding of the session.
  # Signing a commit must not ask for a passphrase in the terminal.
  vars <- c(LANGUAGE = "en", GPG_TTY = "")
  old <- Sys.getenv(names(vars), names = TRUE)
  stderr <- tempfile("git")
  on.exit({
    do.call(Sys.setenv, as.list(old))
    unlink(stderr)
  })
  do.call(Sys.setenv, as.list(vars))

  args <- c("-c", "core.quotepath=off", ...)
  out <- suppressWarnings(system2("git", shQuote(args), stdout = TRUE, stderr = stderr, input = character()))
  if (!is.null(attr(out, "status"))) {
    message <- readLines(stderr, warn = FALSE)
    if (any(grepl("not a git repository", message, fixed = TRUE))) {
      return(NULL)
    }
    command <- paste(c("git", ...), collapse = " ")
    cli::cli_abort(c("{.code {command}} failed.", set_names(escape_braces(message), rep("x", length(message)))))
  }

  # brio drops Windows line endings, too
  out <- sub("\r$", "", out, useBytes = TRUE)
  Encoding(out) <- "UTF-8"
  out
}

# The commit and the branch that are checked out, `"(initial)"` and `"(detached)"` without one
git_head <- function() {
  status <- git("status", "--porcelain=v2", "--branch", "--untracked-files=no")
  get <- function(field) sub(field, "", grep(field, status, value = TRUE))
  list(commit = get("^# branch.oid "), branch = get("^# branch.head "))
}

# Is a merge, rebase, or similar in progress?
git_is_busy <- function() {
  files <- c("MERGE_HEAD", "CHERRY_PICK_HEAD", "REVERT_HEAD", "BISECT_LOG", "rebase-merge", "rebase-apply")
  any(file.exists(git("rev-parse", rbind("--git-path", files))))
}

# The paths that a conversion touches, directly or through `devtools::document()`, if they have files that git doesn't ignore
git_paths <- function() {
  paths <- c("DESCRIPTION", "NAMESPACE", "R", "man")
  paths[map_lgl(paths, function(path) length(git("ls-files", "--cached", "--others", "--exclude-standard", "--", path)) > 0)]
}

# Files with uncommitted changes, relative to the package
git_changed <- function() {
  paths <- git_paths()
  c(
    git("diff", "--name-only", "--no-renames", "--no-ext-diff", "--relative", "HEAD", "--", paths),
    git("ls-files", "--others", "--exclude-standard", "--", paths)
  )
}
