test_that("cruise_control() leads through a whole conversion", {
  local_mocked_bindings(has_roxygen2_config = function() TRUE, installed_roxygen2_version = function() "8.0.1")
  document <- function() desc::desc_set("Config/roxygen2/version" = "8.0.1")

  r <- c("#' Use \\code{x} with \\code{\\link{f}}", "#' and \\eqn{y}.", "f <- function() NULL")
  description <- setdiff(package_description(version = "8.0.0"), "Encoding: UTF-8")
  with_package(r = r, description = description, {
    # Together with the encoding, roxygen2 needs it
    step <- get_step(document)
    expect_equal(step$status, "review")
    expect_equal(step$stage, "document")
    expect_equal(step$files, "DESCRIPTION")
    expect_null(step$committed)
    expect_equal(desc::desc_get("Encoding")[[1]], "UTF-8")
    expect_equal(git("rev-list", "--count", "HEAD"), "1")

    step <- get_step()
    expect_equal(step$stage, "none")
    expect_equal(step$committed$stage, "document")
    expect_equal(step$committed$message, "docs: Update documentation with current roxygen2")
    expect_equal(step$committed$hash, git("rev-parse", "--short", "HEAD"))
    expect_equal(git("log", "-1", "--format=%B")[3], "Roxygen2md-Stage: pkg document-8.0.1")

    step <- get_step()
    expect_equal(step$stage, "simple")
    expect_equal(step$committed$stage, "none")
    expect_equal(step$files, "R/pkg.R")
    expect_match(step$text, "1 line in 1 file$", all = FALSE)
    expect_match(step$text, "The next stage is `full`", all = FALSE)

    # Edits are committed, too
    brio::write_lines("NULL", "R/new.R")
    unlink("man/f.Rd")
    step <- get_step()
    expect_equal(step$stage, "full")
    expect_equal(step$committed$stage, "simple")
    expect_setequal(git("show", "--name-only", "--format=", "HEAD"), c("R/new.R", "R/pkg.R", "man/f.Rd"))
    expect_equal(step$lines$text, "#' Use `x` with [f()]")
    expect_match(step$text, "Nothing is left to convert after that", all = FALSE)

    step <- get_step()
    expect_equal(step$status, "done")
    expect_equal(step$stage, NA_character_)
    expect_equal(step$committed$stage, "full")
    expect_equal(step$lines$line, 2)
    expect_match(step$text, "eqn", all = FALSE)
    expect_equal(git("status", "--porcelain"), character())

    expect_equal(get_step()$status, "done")
    expect_null(get_step()$committed)
  })
})

test_that("cruise_control() documents the package", {
  with_package(r = c("#' Title", "#'", "#' \\code{x}", "#' @name g", "NULL"), {
    messages <- capture_messages(step <- cruise_control())
    expect_equal(step$status, "review")
    expect_setequal(step$files, c("NAMESPACE", "R/pkg.R", "man/g.Rd"))
    expect_match(brio::read_lines("man/g.Rd"), "\\code{x}", fixed = TRUE, all = FALSE)
    expect_no_match(messages, "Writing|Loading|Updating")

    # A comment was edited without documenting
    brio::write_lines(sub("Title", "New title", brio::read_lines("R/pkg.R")), "R/pkg.R")
    messages <- capture_messages(step <- cruise_control())
    expect_equal(step$status, "action")
    expect_equal(step$stage, "simple")
    expect_equal(step$files, "man/g.Rd")
    expect_match(messages, "has changed `man/g.Rd`", all = FALSE)
    expect_equal(git("rev-list", "--count", "HEAD"), "1")

    # Fails
    brio::write_lines("stop('Oops')", "R/bad.R")
    expect_error(suppressMessages(cruise_control()), "failed with the uncommitted changes")
    expect_equal(git("rev-list", "--count", "HEAD"), "1")
    unlink("R/bad.R")

    messages <- capture_messages(step <- cruise_control())
    expect_equal(step$status, "done")
    expect_equal(step$committed$stage, "simple")
    expect_match(messages, "Committed .* \"docs: Convert simple Rd markup", all = FALSE)
    expect_equal(git("status", "--porcelain"), character())
  })
})

test_that("cruise_control() asks to commit changes that are not from a stage", {
  with_package(r = "#' \\code{x}\nNULL", {
    brio::write_lines("Notes", "notes.txt")
    brio::write_lines("#' Title\nNULL", "R/new.R")
    step <- get_step()
    expect_equal(step$status, "action")
    expect_match(step$text, "Uncommitted changes in `R/new.R`", all = FALSE)
    expect_match(step$text, "`git add -- DESCRIPTION R man`, then `git commit -m \"<describe the changes>\" -- DESCRIPTION R man`", fixed = TRUE, all = FALSE)

    # The check runs here, too
    step <- get_step(function() brio::write_lines("\\name{new}", "man/new.Rd"))
    expect_equal(step$status, "action")
    expect_equal(step$files, "man/new.Rd")
    expect_error(get_step(function() stop("Oops")), "failed with the uncommitted changes")
    expect_equal(git("rev-list", "--count", "HEAD"), "1")

    # Not if it would do more than expected
    local_mocked_bindings(is_roxygen2_newer = function() TRUE)
    step <- get_step(function() stop("Oops"))
    expect_equal(step$status, "action")
    expect_match(step$text, "is newer than the version", all = FALSE)
  })
})

test_that("cruise_control() leaves other changes alone, also staged ones", {
  with_package(r = "#' \\code{x}\nNULL", {
    brio::write_lines("Other", "other.txt")
    git("add", "other.txt")
    get_step()
    expect_equal(get_step()$status, "done")
    expect_equal(git("status", "--porcelain"), "A  other.txt")
  })
})

test_that("cruise_control() goes on after a commit by hand", {
  with_package(r = "#' \\code{x} \\link{y}\nNULL", {
    get_step()
    commit_all()
    step <- get_step()
    expect_equal(step$stage, "full")
    expect_null(step$committed)

    # The rest is not from the stage any more
    brio::write_lines("NULL", "R/new.R")
    git("add", "R/pkg.R")
    git("commit", "--quiet", "--message", "Only a part")
    step <- get_step()
    expect_equal(step$status, "action")
    expect_match(step$text, "not from a stage", all = FALSE)
  })
})

test_that("cruise_control() does not repeat a stage that was discarded", {
  r <- "#' \\code{x}\nNULL"
  with_package(r = r, {
    get_step()
    git("checkout", "--quiet", "--", "R")
    step <- get_step()
    expect_equal(step$status, "action")
    expect_equal(step$stage, "simple")
    expect_equal(step$lines$line, 1)
    expect_match(step$text, "`roxygen2md::roxygen2md(\"simple\")`", fixed = TRUE, all = FALSE)

    # Other changes are not from this stage
    brio::write_lines("NULL", "R/new.R")
    expect_match(get_step()$text, "not from a stage", all = FALSE)
    unlink("R/new.R")
    desc::desc_set("Config/roxygen2md/keep" = "simple")
    expect_match(get_step()$text, "not from a stage", all = FALSE)
    git("checkout", "--quiet", "--", "DESCRIPTION")

    # Run after all
    brio::write_lines("#' `x`\nNULL", "R/pkg.R")
    step <- get_step()
    expect_equal(step$status, "done")
    expect_equal(step$committed$stage, "simple")
  })

  # A new branch is a new start
  with_package(r = r, {
    get_step()
    git("checkout", "--quiet", "--", "R")
    git("checkout", "--quiet", "-b", "other")
    expect_equal(get_step()$status, "review")
  })
})

test_that("cruise_control() does not repeat a stage that was undone after its commit", {
  with_package(r = "#' \\code{x}\nNULL", {
    get_step()
    get_step()
    git("reset", "--quiet", "--hard", "HEAD~")
    expect_equal(get_step()$status, "action")

    git("reset", "--quiet", "--hard", "HEAD@{1}")
    git("revert", "--no-edit", "HEAD")
    expect_equal(get_step()$status, "action")

    # In a clone, only the message of the commit is left
    unlink(log_path())
    step <- get_step()
    expect_equal(step$status, "action")
    expect_equal(step$stage, "simple")

    # Other packages in the same repository don't count
    desc::desc_set("Package" = "pk")
    commit_all()
    expect_equal(get_step()$status, "review")
  })
})

test_that("cruise_control() commits lines that were put back to Rd, and asks about them", {
  with_package(r = c("#' \\code{x} \\link{y}", "#' \\link{z}", "NULL"), {
    expect_equal(get_step()$stage, "simple")
    expect_equal(get_step()$stage, "full")
    brio::write_lines(c("#' \\code{x} [y]", "#' [z]", "NULL"), "R/pkg.R")
    step <- get_step()
    # The simple stage has nothing new to do, except for what a later stage has left behind
    expect_equal(step$status, "action")
    expect_equal(step$stage, "simple")
    expect_equal(step$committed$stage, "full")
    expect_equal(step$lines$line, 1)

    desc::desc_set("Config/roxygen2md/keep" = "simple")
    expect_equal(get_step()$status, "action")
    commit_all()
    expect_equal(get_step()$status, "done")
  })
})

test_that("cruise_control() keeps markup according to DESCRIPTION", {
  r <- c("#' \\code{x}", "#' \\link{z}", "#' \\emph{a", "#' b} \\link{z}", "NULL")
  with_package(git = FALSE, r = r, {
    desc::desc_set("Config/roxygen2md/keep" = "simple")
    step <- get_step()
    expect_equal(step$stage, "full")
    expect_match(step$text, "Change it back where you keep it", all = FALSE)
    expect_equal(brio::read_lines("R/pkg.R"), c("#' \\code{x}", "#' [z]", "#' *a", "#' b* [z]", "NULL"))
    expect_equal(get_step()$status, "done")

    brio::write_lines(r, "R/pkg.R")
    desc::desc_set("Config/roxygen2md/keep" = "full")
    step <- get_step()
    expect_equal(step$status, "done")
    expect_equal(step$lines$line, 1:4)
  })
})

test_that("cruise_control() does not commit a stage that has failed", {
  with_package(r = "#' \\code{x}\nNULL", {
    expect_error(get_step(function() stop("Oops")), "failed half way.*Files that have changed: `R/pkg.R`")
    step <- get_step()
    expect_equal(step$status, "action")
    expect_match(step$text, "not from a stage", all = FALSE)

    # Starts again
    git("stash", "push", "--quiet", "--include-untracked", "--", git_paths())
    expect_equal(get_step()$status, "review")
  })

  with_package(r = "#' \\code{x}\nNULL", {
    # Without an end
    expect_error(get_step(function() brio::write_lines("#' \\code{x}\nNULL", "R/pkg.R")), "failed half way.*No file has changed")

    local_mocked_bindings(transform_lines = function(path, ...) c("R/{pkg}.R" = NA))
    expect_error(get_step(), "failed half way")
  })
})

test_that("cruise_control() keeps the stage if the commit fails", {
  with_package(r = "#' \\code{x}\nNULL", {
    get_step()
    brio::write_lines("\\name{new}", "man/new.Rd")
    git("config", "user.useConfigOnly", "true")
    with_envvars(c(GIT_AUTHOR_EMAIL = NA, GIT_COMMITTER_EMAIL = NA, EMAIL = NA), {
      expect_error(get_step(), "Could not commit the stage `simple`")
    })

    # A hook, also one that asks for input
    skip_on_os("windows")
    dir.create(".git/hooks", showWarnings = FALSE)
    brio::write_lines(c("#!/bin/sh", "read x", "echo Hook {fails} >&2", "exit 1"), ".git/hooks/pre-commit")
    Sys.chmod(".git/hooks/pre-commit", "755")
    expect_error(get_step(), "Could not commit the stage `simple`")

    # A hook that changes files
    brio::write_lines(c("#!/bin/sh", "echo NULL > R/hook.R"), ".git/hooks/pre-commit")
    step <- get_step()
    expect_equal(step$status, "action")
    expect_equal(step$committed$stage, "simple")
    expect_match(step$text, "Uncommitted changes in `R/hook.R`", all = FALSE)
  })
})

test_that("cruise_control() needs a branch with a commit, and no merge in progress", {
  with_package(git = FALSE, {
    skip_if(!nzchar(Sys.which("git")), "git is not installed")
    git("init", "--quiet")
    step <- get_step()
    expect_equal(step$status, "action")
    expect_match(step$text, "before the conversion", all = FALSE)

    commit_all()
    writeLines(git_head()$commit, ".git/MERGE_HEAD")
    expect_match(get_step()$text, "Finish or abort", all = FALSE)
    unlink(".git/MERGE_HEAD")

    git("checkout", "--quiet", "--detach")
    expect_match(get_step()$text, "No branch", all = FALSE)
  })
})

test_that("cruise_control() works without git", {
  with_package(git = FALSE, r = "#' \\code{x} and \\link{y}\nNULL", {
    step <- get_step()
    expect_equal(step$status, "review")
    expect_equal(step$stage, "simple")
    expect_match(step$text, "Without git", all = FALSE)
    expect_equal(get_step()$stage, "full")
    expect_equal(get_step()$status, "done")
  })
  with_package(git = FALSE, r = "#' \\code{x}\nNULL", {
    error <- expect_error(get_step(function() stop("Oops")), "failed half way")
    expect_no_match(conditionMessage(error), "git")
  })
})

test_that("cruise_control() ignores a repository that ignores the package", {
  with_package(git = FALSE, r = "#' \\code{x}\nNULL", {
    skip_if(!nzchar(Sys.which("git")), "git is not installed")
    git("init", "--quiet")
    brio::write_lines("*", ".gitignore")
    git("add", "--force", ".gitignore")
    git("commit", "--quiet", "--message", "Ignore")

    expect_match(get_step()$text, "Without git", all = FALSE)
  })
})

test_that("cruise_control() works for a package in a subdirectory, and in a worktree", {
  with_package(git = FALSE, {
    skip_if(!nzchar(Sys.which("git")), "git is not installed")
    dir.create("sub/R", recursive = TRUE)
    brio::write_lines(package_description("Roxygen: list(markdown = TRUE)"), "sub/DESCRIPTION")
    brio::write_lines("#' \\code{x}\nNULL", "sub/R/a.R")
    git("init", "--quiet")
    commit_all()
    git("worktree", "add", "--quiet", "-b", "other", "tree")
    brio::write_lines("# Change", "R/pkg.R")

    # with_package() restores the directory
    root <- getwd()
    setwd("sub")
    expect_equal(get_step()$files, "R/a.R")
    step <- get_step()
    expect_equal(step$status, "done")
    expect_equal(git("show", "--name-only", "--format=", "HEAD"), "sub/R/a.R")

    setwd(file.path(root, "tree/sub"))
    expect_equal(get_step()$status, "review")
    expect_equal(get_step()$committed$stage, "simple")
  })
})

test_that("cruise_control() fails outside of a package", {
  dir <- tempfile()
  dir.create(dir)
  old <- setwd(dir)
  on.exit({
    setwd(old)
    unlink(dir, recursive = TRUE)
  })

  expect_error(cruise_control(), "must be called in the directory of a package")
  writeLines("Title: No package", "DESCRIPTION")
  expect_error(cruise_control(), "must be called in the directory of a package")
})

test_that("code_list() shortens long lists", {
  expect_equal(code_list(c("a", "b", "c"), max = 2), "`a`, `b`, and 1 more")
})

test_that("cruise_control() prints lines as they are, and not too many", {
  with_package(git = FALSE, r = c("#' \\item{x} {.file y}", rep("#' \\item{x}", 50), "NULL"), {
    messages <- capture_messages(expect_invisible(cruise_control()))
    expect_match(messages, "R/pkg.R:1: #' \\item{x} {.file y}", fixed = TRUE)
    expect_match(messages, "More lines, see `lines` in the returned list: R/pkg.R (1)", fixed = TRUE)
  })
})

test_that("cruise_control() finishes without markup, and without roxygen2 comments", {
  with_package(r = "#' Some `code`\nNULL", {
    step <- get_step()
    expect_equal(step$status, "done")
    expect_equal(nrow(step$lines), 0)
  })
  with_package(r = "f <- function() NULL", description = package_description(), {
    expect_equal(get_step()$status, "done")
  })
})

test_that("cruise_control() lists macros without arguments at the end", {
  with_package(r = c("#' a\\cr", "#' b \\\\cr \\n", "#' \\itemize{", "NULL"), {
    step <- get_step()
    expect_equal(step$status, "done")
    expect_equal(step$lines$line, c(1, 3))
    expect_match(step$text, "`\\cr`, `\\itemize`", fixed = TRUE, all = FALSE)
  })
})

test_that("cruise_control() stops if git fails", {
  with_package({
    writeLines("[broken", ".git/config")
    expect_error(cruise_control(), "bad config")
  })
})

test_that("git() returns NULL without a repository or without git", {
  with_package(git = FALSE, {
    skip_if(!nzchar(Sys.which("git")), "git is not installed")
    with_envvars(c(GPG_TTY = "tty"), {
      expect_null(git("rev-parse", "--git-dir"))
      expect_equal(Sys.getenv("GPG_TTY"), "tty")
    })
    with_envvars(c(PATH = tempfile()), expect_null(git("--version")))
  })
})

test_that("cruise_control() leaves generated files alone", {
  with_package({
    rcpp <- c("# Generated by using Rcpp::compileAttributes() -> do not edit by hand", "", "#' \\code{x}", "NULL")
    brio::write_lines(rcpp, "R/RcppExports.R")
    brio::write_lines("#' \\code{x}\nNULL", "R/pkg.R")
    commit_all()
    expect_equal(get_step()$files, "R/pkg.R")
    expect_equal(get_step()$status, "done")
  })
})

test_that("cruise_control() declares the encoding, but does not convert files", {
  description <- setdiff(package_description("Roxygen: list(markdown = TRUE)"), "Encoding: UTF-8")
  latin1 <- as.raw(c(0x23, 0x27, 0x20, 0xe4, 0x0a))
  with_package(description = description, {
    step <- get_step()
    expect_equal(step$status, "review")
    expect_equal(step$stage, "encoding")
    expect_equal(desc::desc_get("Encoding")[[1]], "UTF-8")
    expect_equal(get_step()$committed$stage, "encoding")

    writeBin(latin1, "R/pkg.R")
    step <- get_step()
    expect_equal(step$status, "action")
    expect_equal(step$stage, "encoding")
    expect_match(step$text, "Not in UTF-8: `R/pkg.R`", all = FALSE)
    expect_equal(readBin("R/pkg.R", "raw", 10), latin1)
  })
  with_package(description = description, {
    get_step()
    git("checkout", "--quiet", "--", "DESCRIPTION")
    expect_match(get_step()$text, "desc_set(\"Encoding\", \"UTF-8\")", fixed = TRUE, all = FALSE)

    writeBin(latin1, "man/f.Rd")
    expect_match(get_step()$text, "Not in UTF-8: `man/f.Rd`", all = FALSE)
  })
})

test_that("cruise_control() explains how to enable Markdown if a field is in the way", {
  local_mocked_bindings(has_roxygen2_config = function() TRUE)

  with_package(description = package_description("Roxygen: list(markdown = FALSE)"), {
    step <- get_step()
    expect_equal(step$status, "action")
    expect_equal(step$stage, "none")
    expect_match(step$text, "Add `Config/roxygen2/markdown: TRUE`", all = FALSE)
    expect_match(step$text, "convert nothing: `desc::desc_set(\"Config/roxygen2md/keep\", \"full\")`", fixed = TRUE, all = FALSE)
    expect_equal(git("status", "--porcelain"), character())
  })
})

test_that("cruise_control() asks before it documents again with the same version", {
  document <- function() desc::desc_set("Config/roxygen2/version" = "8.0.0")

  for (field in c("RoxygenNote: 7.3.3", "Language: en")) {
    with_package(description = c("Package: pkg", "Encoding: UTF-8", field), {
      local_mocked_bindings(installed_roxygen2_version = function() "8.0.0")
      expect_equal(get_step(document)$stage, "document")
      git("checkout", "--quiet", "--", "DESCRIPTION")
      step <- get_step(document)
      expect_equal(step$status, "action")
      expect_equal(nrow(step$lines), 0)
      expect_match(step$text, "`devtools::document()`", fixed = TRUE, all = FALSE)

      local_mocked_bindings(installed_roxygen2_version = function() "8.0.1")
      expect_equal(get_step(function() desc::desc_set("Config/roxygen2/version" = "8.0.1"))$status, "review")
    })
  }
})

test_that("cruise_control() keeps Windows line endings, and converts lines that are indented with tabs", {
  with_package(r = c("\t#' \\code{x}\r", "\tNULL\r"), {
    # Independent of `native_eol()`
    writeBin(charToRaw("\t#' \\code{x}\r\n\tNULL\r\n"), "R/pkg.R")
    commit_all()
    expect_equal(get_step()$status, "review")
    expect_equal(rawToChar(readBin("R/pkg.R", "raw", 100)), "\t#' `x`\r\n\tNULL\r\n")
    expect_equal(get_step()$status, "done")
  })
})
