test_that("markdownify_roxy_lines() keeps all lines with a wrapped link (#71)", {
  link <- c("#' See \\link[stats]{the linear", "#' model}")
  new_link <- c("#' See [the linear", "#' model][stats::the linear model]")
  start <- c("#' \\code{Title}", "#'")
  new_start <- c("#' `Title`", "#'")
  end <- c("#'", "#' @export")
  code <- "f <- function() 1"

  # In the middle, at the start, and at the end of a comment, which can also end the file
  expect_silent({
    expect_equal(markdownify_roxy_lines(c(start, link, end, code), "full", "a.R"), c(new_start, new_link, end, code))
    expect_equal(markdownify_roxy_lines(c(link, end, code, start), "full", "a.R"), c(new_link, end, code, new_start))
    expect_equal(markdownify_roxy_lines(c(code, start, link), "full", "a.R"), c(code, new_start, new_link))
    expect_equal(markdownify_roxy_lines(code, "full", "a.R"), code)
  })
})

test_that("markdownify_roxy_lines() leaves a comment alone if the number of lines would change", {
  local_mocked_bindings(markdownify = function(text, scope) sub("two", "two\n#' three", text))

  text <- c("#' one", "#' \\two", "NULL", "#' @export", "NULL")
  expect_warning(
    expect_equal(markdownify_roxy_lines(text, "full", "R/a.R"), text),
    "skips lines 1 to 2 of .*R/a.R"
  )
  expect_warning(markdownify_roxy_lines("#' \\two", "full", "R/a.R"), "skips line 1 of .*R/a.R")
})

test_that("transform_files() does not lose the last line of a comment (#71)", {
  local_mocked_bindings(is_roxygen_field_markdown = function(...) FALSE)
  path <- tempfile(fileext = ".R")
  on.exit(unlink(path))
  brio::write_lines(c("#' See \\link[stats]{the linear", "#' model} for more.", "#' @export", "f <- function() 1"), path)

  expect_silent(suppressMessages(transform_files(path, "full")))
  expect_equal(
    brio::read_lines(path),
    c("#' See [the linear", "#' model][stats::the linear model] for more.", "#' @export", "f <- function() 1")
  )
})

test_that("markdownify_roxy_lines() converts each comment on its own", {
  text <- c("#' @param x Argument", "f <- function(x) x", "#' Title", "#' @return Value", "#' More", "NULL")
  expect_equal(
    markdownify_roxy_lines(text, "indent", "a.R"),
    c(text[1:4], "#'   More", "NULL")
  )
})
