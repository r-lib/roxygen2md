test_that("is_agent() detects each agent", {
  expect_false(with_agent(is_agent()))
  expect_false(with_agent(is_agent(), AGENT = ""))

  expect_true(with_agent(is_agent(), AGENT = "1"))
  expect_true(with_agent(is_agent(), CLAUDECODE = "1"))
  expect_true(with_agent(is_agent(), GEMINI_CLI = "1"))
  expect_true(with_agent(is_agent(), CURSOR_AGENT = "1"))
  expect_true(with_agent(is_agent(), CODEX_CI = "1"))
  expect_true(with_agent({
    rlang::local_options(posit_assistant = TRUE)
    is_agent()
  }))
})

test_that("only agents are pointed to cruise_control()", {
  rlang::local_options(usethis.quiet = FALSE)
  local_mocked_bindings(is_roxygen_field_markdown = function(...) FALSE)

  with_package(git = FALSE, {
    messages <- capture_messages(with_agent(transform_files("R/pkg.R", "simple"), AGENT = "1"))
    expect_match(messages, "cruise_control", all = FALSE)
    expect_no_match(messages, "stricter")

    messages <- capture_messages(with_agent(transform_files("R/pkg.R", "simple")))
    expect_no_match(messages, "cruise_control")
    expect_match(messages, "stricter", all = FALSE)
  })
})
