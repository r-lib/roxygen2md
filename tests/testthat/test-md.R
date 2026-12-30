test_that("add_roxygen_field() adds a missing Roxygen field", {
  dir <- tempfile()
  dir.create(dir)
  old <- setwd(dir)
  on.exit({
    setwd(old)
    unlink(dir, recursive = TRUE)
  })
  writeLines("Package: pkg", "DESCRIPTION")
  rlang::local_options(usethis.quiet = FALSE)
  local_mocked_bindings(has_roxygen2_config = function() FALSE)

  expect_message(add_roxygen_field(), "Updated")

  expect_equal(unname(desc::desc_get("Roxygen")), "list(markdown = TRUE)")
  expect_true(is.na(desc::desc_get("Config/roxygen2/markdown")))
  expect_silent(add_roxygen_field())
})

test_that("add_roxygen_field() adds a missing Config/roxygen2/markdown field with roxygen2 8", {
  dir <- tempfile()
  dir.create(dir)
  old <- setwd(dir)
  on.exit({
    setwd(old)
    unlink(dir, recursive = TRUE)
  })
  writeLines("Package: pkg", "DESCRIPTION")
  rlang::local_options(usethis.quiet = FALSE)
  local_mocked_bindings(has_roxygen2_config = function() TRUE)

  expect_message(add_roxygen_field(), "Updated")

  expect_equal(unname(desc::desc_get("Config/roxygen2/markdown")), "TRUE")
  expect_true(is.na(desc::desc_get("Roxygen")))
  expect_silent(add_roxygen_field())
})

test_that("add_roxygen_field() keeps a field with Markdown enabled", {
  dir <- tempfile()
  dir.create(dir)
  old <- setwd(dir)
  on.exit({
    setwd(old)
    unlink(dir, recursive = TRUE)
  })
  writeLines(c("Package: pkg", "Roxygen: list(markdown = TRUE, roclets = \"rd\")"), "DESCRIPTION")
  before <- readLines("DESCRIPTION")

  rlang::local_options(usethis.quiet = FALSE)
  expect_silent(add_roxygen_field())

  expect_equal(readLines("DESCRIPTION"), before)
})

test_that("add_roxygen_field() asks to update a field without Markdown", {
  dir <- tempfile()
  dir.create(dir)
  old <- setwd(dir)
  on.exit({
    setwd(old)
    unlink(dir, recursive = TRUE)
  })
  writeLines(c("Package: pkg", "Roxygen: list(roclets = \"rd\")"), "DESCRIPTION")
  before <- readLines("DESCRIPTION")
  rlang::local_options(usethis.quiet = FALSE)

  local_mocked_bindings(has_roxygen2_config = function() FALSE)
  expect_message(
    add_roxygen_field(),
    "Update the 'Roxygen' field in 'DESCRIPTION' to include `list(markdown = TRUE)`",
    fixed = TRUE
  )
  expect_equal(readLines("DESCRIPTION"), before)

  local_mocked_bindings(has_roxygen2_config = function() TRUE)
  expect_message(
    add_roxygen_field(),
    "Add `Config/roxygen2/markdown: TRUE` to 'DESCRIPTION'",
    fixed = TRUE
  )
  expect_equal(readLines("DESCRIPTION"), before)
})

test_that("add_roxygen_field() keeps the Config/roxygen2/markdown field", {
  dir <- tempfile()
  dir.create(dir)
  old <- setwd(dir)
  on.exit({
    setwd(old)
    unlink(dir, recursive = TRUE)
  })
  rlang::local_options(usethis.quiet = FALSE)
  local_mocked_bindings(has_roxygen2_config = function() TRUE)

  for (value in c("TRUE", "true")) {
    writeLines(c("Package: pkg", paste0("Config/roxygen2/markdown: ", value)), "DESCRIPTION")
    before <- readLines("DESCRIPTION")

    expect_silent(add_roxygen_field())

    expect_equal(readLines("DESCRIPTION"), before)
  }
})

test_that("add_roxygen_field() asks to update Config/roxygen2/markdown without Markdown", {
  dir <- tempfile()
  dir.create(dir)
  old <- setwd(dir)
  on.exit({
    setwd(old)
    unlink(dir, recursive = TRUE)
  })
  rlang::local_options(usethis.quiet = FALSE)
  local_mocked_bindings(has_roxygen2_config = function() TRUE)

  # roxygen2 rejects "yes" since roxygen2 8.1.0
  for (value in c("FALSE", "yes", "TRUE'")) {
    writeLines(c("Package: pkg", paste0("Config/roxygen2/markdown: ", value)), "DESCRIPTION")
    before <- readLines("DESCRIPTION")

    expect_message(add_roxygen_field(), "Config/roxygen2/markdown")

    expect_equal(readLines("DESCRIPTION"), before)
  }
})

test_that("add_roxygen_field() lets Config/roxygen2/markdown override the Roxygen field", {
  dir <- tempfile()
  dir.create(dir)
  old <- setwd(dir)
  on.exit({
    setwd(old)
    unlink(dir, recursive = TRUE)
  })
  rlang::local_options(usethis.quiet = FALSE)
  local_mocked_bindings(has_roxygen2_config = function() TRUE)

  writeLines(c("Package: pkg", "Config/roxygen2/markdown: TRUE", "Roxygen: list(markdown = FALSE)"), "DESCRIPTION")
  before <- readLines("DESCRIPTION")
  expect_silent(add_roxygen_field())
  expect_equal(readLines("DESCRIPTION"), before)

  writeLines(c("Package: pkg", "Config/roxygen2/markdown: FALSE", "Roxygen: list(markdown = TRUE)"), "DESCRIPTION")
  before <- readLines("DESCRIPTION")
  expect_message(add_roxygen_field(), "Config/roxygen2/markdown")
  expect_equal(readLines("DESCRIPTION"), before)
})

test_that("add_roxygen_field() ignores Config/roxygen2/markdown before roxygen2 8.0.0", {
  dir <- tempfile()
  dir.create(dir)
  old <- setwd(dir)
  on.exit({
    setwd(old)
    unlink(dir, recursive = TRUE)
  })
  rlang::local_options(usethis.quiet = FALSE)
  local_mocked_bindings(has_roxygen2_config = function() FALSE)

  for (value in c("TRUE", "FALSE")) {
    writeLines(c("Package: pkg", paste0("Config/roxygen2/markdown: ", value)), "DESCRIPTION")

    expect_message(add_roxygen_field(), "Updated")

    expect_equal(unname(desc::desc_get("Roxygen")), "list(markdown = TRUE)")
  }

  writeLines(c("Package: pkg", "Config/roxygen2/markdown: FALSE", "Roxygen: list(markdown = TRUE)"), "DESCRIPTION")
  before <- readLines("DESCRIPTION")
  expect_silent(add_roxygen_field())
  expect_equal(readLines("DESCRIPTION"), before)
})

test_that("add_roxygen_field() asks to fix a Roxygen field that does not parse", {
  dir <- tempfile()
  dir.create(dir)
  old <- setwd(dir)
  on.exit({
    setwd(old)
    unlink(dir, recursive = TRUE)
  })
  rlang::local_options(usethis.quiet = FALSE)
  local_mocked_bindings(has_roxygen2_config = function() TRUE)

  for (value in c("TRUE", "FALSE")) {
    writeLines(c("Package: pkg", paste0("Config/roxygen2/markdown: ", value), "Roxygen: list(markdown = "), "DESCRIPTION")
    before <- readLines("DESCRIPTION")

    expect_false(is_roxygen_field_markdown())
    expect_message(add_roxygen_field(), "Update the 'Roxygen' field")

    expect_equal(readLines("DESCRIPTION"), before)
  }
})
