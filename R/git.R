# Runs git in the current directory and returns the lines of the output,
# or `NULL` without git or a repository. Stops for any other error.
git <- function(...) {
  if (!nzchar(Sys.which("git"))) {
    return(NULL)
  }

  # The message is needed in English
  old <- Sys.getenv("LC_ALL", NA)
  stderr <- tempfile("git")
  on.exit({
    if (is.na(old)) Sys.unsetenv("LC_ALL") else Sys.setenv(LC_ALL = old)
    unlink(stderr)
  })
  Sys.setenv(LC_ALL = "C")

  args <- c("-c", "core.quotepath=off", ...)
  out <- suppressWarnings(system2("git", shQuote(args), stdout = TRUE, stderr = stderr))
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

git_has_commit <- function() {
  !any(grepl("^# branch.oid \\(initial\\)", git("status", "--porcelain=v2", "--branch", "--untracked-files=no")))
}

# The paths that a conversion touches, directly or through `devtools::document()`, if they have files that git doesn't ignore
git_paths <- function() {
  paths <- c("DESCRIPTION", "NAMESPACE", "R", "man")
  paths[map_lgl(paths, function(path) length(git("ls-files", "--cached", "--others", "--exclude-standard", "--", path)) > 0)]
}

# Files with uncommitted changes, relative to the package, only the modified ones for `filter = "M"`
git_changed <- function(filter = NULL) {
  paths <- git_paths()
  tracked <- git(
    "diff", "--name-only", "--no-renames", "--no-ext-diff", "--relative", paste0("--diff-filter=", filter)[!is.null(filter)],
    "HEAD", "--", paths
  )
  untracked <- if (is.null(filter)) git("ls-files", "--others", "--exclude-standard", "--", paths)
  c(tracked, untracked)
}

git_show_head <- function(path) {
  git("show", paste0("HEAD:./", path))
}
