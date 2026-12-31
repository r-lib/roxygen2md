test_that("cruise_control() leads through a whole conversion", {
  local_mocked_bindings(has_roxygen2_config = function() TRUE, installed_roxygen2_version = function() "8.0.1")

  r <- c("#' Use \\code{x} with \\code{\\link{f}}", "#' and \\eqn{y}.", "f <- function() NULL")
  with_package(r = r, description = package_description(version = "8.0.0"), {
    step <- get_step()
    expect_equal(step$step, "document")
    expect_false(step$done)
    expect_equal(step$commands, c(R = "devtools::document()"))

    desc::desc_set("Config/roxygen2/version" = "8.0.1")
    step <- get_step()
    expect_equal(step$step, "commit")
    expect_match(step$commands, "Update documentation", all = FALSE)
    commit_all()

    step <- get_step()
    expect_equal(step$step, "none")
    expect_equal(step$commands, c(R = "roxygen2md::roxygen2md(\"none\")"))

    desc::desc_set("Config/roxygen2/markdown" = "TRUE")
    step <- get_step()
    expect_equal(step$step, "commit")
    expect_match(step$commands, "Enable Markdown", all = FALSE)
    commit_all()

    step <- get_step()
    expect_equal(step$step, "simple")
    expect_equal(step$commands, c(R = "roxygen2md::roxygen2md(\"simple\")"))
    expect_equal(step$lines$file, "R/pkg.R")
    expect_equal(step$lines$line, 1)
    expect_equal(step$check, character())

    convert_package("simple")
    step <- get_step()
    expect_equal(step$step, "commit")
    expect_match(step$commands, "Convert simple Rd markup", all = FALSE)
    expect_match(step$check, "Only very few files", all = FALSE)
    expect_match(step$check, "Config/roxygen2md/keep\", \"simple", all = FALSE)
    commit_all()

    step <- get_step()
    expect_equal(step$step, "full")
    expect_equal(step$commands, c(R = "roxygen2md::roxygen2md(\"full\")"))

    convert_package("full")
    brio::write_lines("\\name{g}", "man/f.Rd")
    step <- get_step()
    expect_equal(step$step, "commit")
    expect_match(step$commands, "Convert Rd links", all = FALSE)
    expect_equal(step$lines$text, "#' Use `x` with [f()]")
    expect_match(step$check, "one by one", all = FALSE)
    commit_all()

    step <- get_step()
    expect_equal(step$step, "done")
    expect_true(step$done)
    expect_equal(step$lines$line, 2)
    expect_match(step$why, "eqn", all = FALSE)
  })
})

test_that("cruise_control() works without git", {
  with_package(git = FALSE, r = "#' \\code{x} and \\link{y}\nNULL", {
    step <- get_step()
    expect_equal(step$step, "simple")
    expect_match(step$check, "no backticks", all = FALSE)
    expect_match(step$check, "on purpose", all = FALSE)

    convert_package("simple")
    step <- get_step()
    expect_equal(step$step, "full")
    expect_match(step$check, "All links work", all = FALSE)

    convert_package("full")
    expect_true(get_step()$done)
  })
})

test_that("cruise_control() ignores a repository that ignores the package", {
  with_package(git = FALSE, r = "#' \\code{x}\nNULL", {
    skip_if(!nzchar(Sys.which("git")), "git is not installed")
    git("init", "--quiet")
    brio::write_lines("*", ".gitignore")
    git("add", "--force", ".gitignore")
    git("commit", "--quiet", "--message", "Ignore")

    step <- get_step()
    expect_equal(step$step, "simple")
    expect_match(step$check, "no backticks", all = FALSE)
  })
})

test_that("cruise_control() works for a package in a subdirectory of a repository", {
  with_package(git = FALSE, {
    skip_if(!nzchar(Sys.which("git")), "git is not installed")
    dir.create("sub/R", recursive = TRUE)
    brio::write_lines(package_description("Roxygen: list(markdown = TRUE)"), "sub/DESCRIPTION")
    brio::write_lines("#' \\code{x}\nNULL", "sub/R/a.R")
    git("init", "--quiet")
    commit_all()
    brio::write_lines("# Change", "R/pkg.R")

    # with_package() restores the directory
    setwd("sub")
    expect_equal(get_step()$step, "simple")

    convert_package("simple")
    step <- get_step()
    expect_equal(step$step, "commit")
    expect_match(step$why, "`R/a.R`", fixed = TRUE, all = FALSE)
    expect_match(step$commands, "git commit -m \"docs: Convert simple Rd markup to Markdown\" -- DESCRIPTION R", fixed = TRUE, all = FALSE)
  })
})

test_that("cruise_control() only cares for changes that matter for the conversion", {
  with_package({
    brio::write_lines("Notes", "notes.txt")
    expect_true(get_step()$done)

    brio::write_lines("#' Title\nNULL", "R/new.R")
    step <- get_step()
    expect_equal(step$step, "commit")
    expect_match(step$why, "R/new.R", all = FALSE)
    expect_match(step$why, "may not come from a conversion", all = FALSE)
    # Must not open an editor
    expect_match(step$commands, "git commit -m", all = FALSE)

    unlink("R/new.R")
    unlink("R/pkg.R")
    expect_equal(get_step()$step, "commit")
  })
})

test_that("cruise_control() asks for a review in each step without git", {
  local_mocked_bindings(has_roxygen2_config = function() TRUE, installed_roxygen2_version = function() "8.0.1")

  with_package(description = package_description(version = "8.0.0"), git = FALSE, {
    expect_match(get_step()$check, "got lost", all = FALSE)
    desc::desc_set("Config/roxygen2/version" = "8.0.1")
    expect_match(get_step()$check, "whitespace only", all = FALSE)
    desc::desc_set("Config/roxygen2/markdown" = "TRUE")
    expect_true(get_step()$done)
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

test_that("cruise_control() prints the step", {
  with_package(r = c("#' \\code{x}", "NULL"), {
    messages <- capture_messages(expect_invisible(cruise_control()))
    expect_match(messages, "In R: `roxygen2md::roxygen2md(\"simple\")`", fixed = TRUE)
    expect_match(messages, "R/pkg.R:1: #' \\code{x}", fixed = TRUE)
  })
  with_package(r = c(rep("#' \\code{x}", 51), "NULL"), {
    expect_message(cruise_control(), "More lines, see `cruise_control()$lines`: R/pkg.R (1)", fixed = TRUE)
  })
})

test_that("cruise_control() finishes without markup, and without roxygen2 comments", {
  with_package(r = "#' Some `code`\nNULL", {
    step <- get_step()
    expect_true(step$done)
    expect_equal(nrow(step$lines), 0)
  })
  with_package(r = "f <- function() NULL", description = package_description(), {
    expect_true(get_step()$done)
  })
})

test_that("cruise_control() lists macros without arguments at the end", {
  with_package(r = c("#' a\\cr", "#' b \\\\cr \\n", "#' \\itemize{", "NULL"), {
    step <- get_step()
    expect_true(step$done)
    expect_equal(step$lines$line, c(1, 3))
    expect_match(step$why, "`\\cr`, `\\itemize`", fixed = TRUE)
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
    with_envvars(c(LC_ALL = NA), {
      expect_null(git("rev-parse", "--git-dir"))
      expect_equal(Sys.getenv("LC_ALL", NA), NA_character_)
    })
    with_envvars(c(LC_ALL = "C"), expect_null(git("rev-parse", "--git-dir")))
    with_envvars(c(PATH = tempfile()), expect_null(git("--version")))
  })
})

test_that("cruise_control() asks for a first commit", {
  with_package(git = FALSE, {
    skip_if(!nzchar(Sys.which("git")), "git is not installed")
    git("init", "--quiet")
    step <- get_step()
    expect_equal(step$step, "commit")
    expect_match(step$title, "before the conversion")
  })
})

test_that("the commands of cruise_control() commit new and deleted files, and nothing else that is staged", {
  skip_on_os("windows")

  with_package({
    brio::write_lines("Other", "other.txt")
    git("add", "other.txt")
    brio::write_lines("#' New\nNULL", "R/new.R")
    brio::write_lines("\\name{new}", "man/new.Rd")
    unlink("man/f.Rd")

    commands <- get_step()$commands
    shell <- unname(commands[names(commands) == "shell"])
    expect_length(shell, 3)
    # Before the commit, the diff shows new files
    system(shell[[1]], ignore.stdout = TRUE)
    diff <- system(shell[[2]], intern = TRUE)
    expect_match(diff, "+++ b/man/new.Rd", fixed = TRUE, all = FALSE)
    system(shell[[3]], ignore.stdout = TRUE)

    expect_equal(git("status", "--porcelain"), "A  other.txt")
    expect_true(get_step()$done)
  })
})

test_that("cruise_control() skips scopes that DESCRIPTION keeps", {
  with_package(git = FALSE, r = c("#' \\code{x}", "#' \\link{z}", "NULL"), {
    desc::desc_set("Config/roxygen2md/keep" = "simple")
    step <- get_step()
    expect_equal(step$step, "full")
    expect_equal(step$lines$line, 2)

    desc::desc_set("Config/roxygen2md/keep" = "full")
    step <- get_step()
    expect_true(step$done)
    expect_equal(step$lines$line, 1:2)
  })
})

test_that("cruise_control() does not take an edit by hand for a conversion", {
  with_package(r = c("#' \\code{x}", "NULL"), {
    brio::write_lines(c("#' Something else", "NULL"), "R/pkg.R")
    expect_match(get_step()$why, "may not come from a conversion", all = FALSE)
  })
})

test_that("cruise_control() leaves generated files alone", {
  with_package({
    rcpp <- c("# Generated by using Rcpp::compileAttributes() -> do not edit by hand", "", "#' \\code{x}", "NULL")
    brio::write_lines(rcpp, "R/RcppExports.R")
    commit_all()
    expect_true(get_step()$done)

    convert_package("simple")
    expect_match(get_step()$why, "with their source only: `R/RcppExports.R`", all = FALSE)
  })
})

test_that("cruise_control() names files that are not UTF-8, after a commit, and does not change them", {
  description <- setdiff(package_description("Roxygen: list(markdown = TRUE)"), "Encoding: UTF-8")
  with_package(description = description, {
    step <- get_step()
    expect_equal(step$step, "encoding")
    expect_equal(step$commands, c(R = "desc::desc_set(\"Encoding\", \"UTF-8\")"))

    writeBin(as.raw(c(0x23, 0x27, 0x20, 0xe4, 0x0a)), "R/pkg.R")
    expect_equal(get_step()$step, "commit")
    commit_all()

    step <- get_step()
    expect_equal(step$step, "encoding")
    expect_match(step$why, "R/pkg.R")
    expect_length(step$commands, 0)
  })
})

test_that("cruise_control() explains how to enable Markdown if a field is in the way", {
  local_mocked_bindings(has_roxygen2_config = function() TRUE)

  with_package(description = package_description("Roxygen: list(markdown = FALSE)"), {
    step <- get_step()
    expect_equal(step$step, "none")
    expect_match(step$why, "Add `Config/roxygen2/markdown: TRUE`")
    expect_match(step$then, "convert nothing: `desc::desc_set(\"Config/roxygen2md/keep\", \"full\")`", fixed = TRUE, all = FALSE)
  })
})

test_that("cruise_control() asks to document if the version is unknown or in the old field", {
  local_mocked_bindings(installed_roxygen2_version = function() "8.0.0")

  for (field in c("RoxygenNote: 7.3.3", "Language: en")) {
    with_package(description = c("Package: pkg", "Encoding: UTF-8", field), {
      expect_equal(get_step()$step, "document")
    })
  }
})

test_that("cruise_control() detects a conversion with Windows line endings", {
  with_package(r = c("#' \\code{x}\r", "NULL\r"), {
    convert_package("simple")
    expect_match(get_step()$commands, "Convert simple Rd markup", all = FALSE)
  })
})

test_that("cruise_control() detects a conversion that was corrected by hand", {
  with_package(r = c("#' A \\code{\\link[base]{regex}}", "NULL"), {
    brio::write_lines(c("#' A [`regex`][base::regex]", "NULL"), "R/pkg.R")
    expect_match(get_step()$commands, "Convert Rd links", all = FALSE)

    # Not if the line is gone
    brio::write_lines("NULL", "R/pkg.R")
    expect_match(get_step()$why, "may not come from a conversion", all = FALSE)
  })
})

test_that("cruise_control() has a message for changed fields in DESCRIPTION", {
  description <- setdiff(package_description("Roxygen: list(markdown = TRUE)"), "Encoding: UTF-8")
  with_package(description = description, {
    desc::desc_set("Encoding" = "UTF-8")
    expect_match(get_step()$commands, "Convert to UTF-8", all = FALSE)
    commit_all()
    desc::desc_set("Config/roxygen2md/keep" = "simple")
    step <- get_step()
    expect_match(step$commands, "Keep Rd markup", all = FALSE)
    expect_no_match(step$why, "may not come from a conversion")
  })
})

test_that("cruise_control() says that the last conversion undoes `keep: simple`", {
  description <- package_description("Roxygen: list(markdown = TRUE)", "Config/roxygen2md/keep: simple")
  with_package(description = description, r = c("#' \\code{x}", "#' \\link{y}", "NULL"), {
    expect_equal(get_step()$step, "full")
    convert_package("full")
    step <- get_step()
    expect_equal(step$step, "commit")
    expect_match(step$check, "Change these lines back", all = FALSE)
  })
})

test_that("cruise_control() lists new links with parentheses until their file is staged", {
  r <- c("#' [f()]", "#' \\code{\\link{f}}", "NULL")
  with_package(r = r, {
    brio::write_lines(r, "R/two.R")
    commit_all()

    convert_package("full")
    step <- get_step()
    # The first line has the same text
    expect_equal(step$lines$file, c("R/pkg.R", "R/two.R"))
    expect_equal(step$lines$line, c(2, 2))
    expect_match(step$check, "git add", all = FALSE)

    git("add", "R/pkg.R")
    expect_equal(get_step()$lines$file, "R/two.R")
    git("add", "R/two.R")
    step <- get_step()
    expect_equal(nrow(step$lines), 0)
    expect_match(step$commands, "Convert Rd links", all = FALSE)
  })
})

test_that("cruise_control() detects a conversion of lines that are indented with tabs", {
  with_package(r = c("\t#' \\code{x}", "\tNULL"), {
    convert_package("simple")
    expect_match(get_step()$commands, "Convert simple Rd markup", all = FALSE)
  })
})

test_that("cruise_control() detects a recoded file", {
  with_package({
    for (path in c("DESCRIPTION", "R/pkg.R")) {
      good <- c(brio::read_lines(path), if (path == "DESCRIPTION") "Title: \u00e4" else "#' \u00e4 \\code{x}")
      writeLines(iconv(good, "UTF-8", "latin1"), path, useBytes = TRUE)
      commit_all()
      brio::write_lines(good, path)

      expect_no_warning(step <- get_step())
      expect_equal(step$step, "commit")
      expect_match(step$commands, "Convert to UTF-8", all = FALSE)
      expect_no_match(step$why, "may not come from a conversion")
      commit_all()
    }
  })
})
