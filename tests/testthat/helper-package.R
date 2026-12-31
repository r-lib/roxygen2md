# Evaluates `code` with these environment variables, `NA` unsets a variable
with_envvars <- function(vars, code) {
  old <- Sys.getenv(names(vars), unset = NA, names = TRUE)
  set <- function(vars) {
    Sys.unsetenv(names(vars)[is.na(vars)])
    vars <- vars[!is.na(vars)]
    if (length(vars) > 0) {
      do.call(Sys.setenv, as.list(vars))
    }
  }
  on.exit(set(old))
  set(vars)
  force(code)
}

# Evaluates `code` as if exactly this agent was running, by default none
with_agent <- function(code, ...) {
  rlang::local_options(posit_assistant = NULL)
  vars <- c(AGENT = NA, CLAUDECODE = NA, GEMINI_CLI = NA, CURSOR_AGENT = NA, CODEX_CI = NA)
  agent <- c(...)
  vars[names(agent)] <- agent
  with_envvars(vars, code)
}

# By default, the package needs a newer roxygen2 than any that is installed, and `cruise_control()` does not ask to document it
package_description <- function(..., version = "99.0.0") {
  c(
    "Package: pkg",
    "Version: 0.0.1",
    "Encoding: UTF-8",
    paste0("Config/roxygen2/version: ", version),
    ...
  )
}

# Evaluates `code` in the directory of a temporary package, with everything committed if `git` is `TRUE`
with_package <- function(code, r = "#' Title\nf <- function() NULL", description = package_description("Roxygen: list(markdown = TRUE)"),
                         git = TRUE) {
  if (git) {
    skip_if(!nzchar(Sys.which("git")), "git is not installed")
  }

  dir <- tempfile("pkg")
  dir.create(file.path(dir, "R"), recursive = TRUE)
  dir.create(file.path(dir, "man"))
  old <- setwd(dir)
  on.exit({
    setwd(old)
    unlink(dir, recursive = TRUE, force = TRUE)
  })

  brio::write_lines(description, "DESCRIPTION")
  brio::write_lines(r, "R/pkg.R")
  brio::write_lines("\\name{f}", "man/f.Rd")

  # Independent of the configuration of the user, and of a repository around the temporary directory
  vars <- c(
    GIT_CONFIG_GLOBAL = if (.Platform$OS.type == "windows") "NUL" else "/dev/null",
    GIT_CONFIG_NOSYSTEM = "1",
    GIT_CEILING_DIRECTORIES = dirname(normalizePath(dir)),
    GIT_AUTHOR_NAME = "Test",
    GIT_AUTHOR_EMAIL = "test@example.com",
    GIT_COMMITTER_NAME = "Test",
    GIT_COMMITTER_EMAIL = "test@example.com"
  )
  with_envvars(vars, {
    if (git) {
      git("init", "--quiet")
      commit_all()
    }
    code
  })
}

commit_all <- function(message = "Commit", ...) {
  git("add", "--all")
  git("commit", "--quiet", "--allow-empty", "--message", message, ...)
}

# Without the message
get_step <- function() {
  suppressMessages(cruise_control())
}

# What `roxygen2md()` does to the R files, without the documentation
convert_package <- function(scope) {
  transform_lines(find_r_files(), function(text, path) markdownify_roxy_lines(text, scope, path), verbose = FALSE)
}
