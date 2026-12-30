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

  expect_message(add_roxygen_field(), "Updated")

  expect_equal(unname(desc::desc_get("Roxygen")), "list(markdown = TRUE)")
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

  expect_message(
    add_roxygen_field(),
    "to include `list(markdown = TRUE)`. Current value:",
    fixed = TRUE
  )

  expect_equal(readLines("DESCRIPTION"), before)
})
