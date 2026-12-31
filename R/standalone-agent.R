# ---
# repo: r-lib/roxygen2md
# file: standalone-agent.R
# last-updated: 2026-12-31
# license: https://unlicense.org
# ---
#
# This file detects if the code is run by a coding agent.
# It has no dependencies.
#
# The checks are the same as in the internal function `is_llm()`,
# which these packages have as a copy:
#
# * testthat: <https://github.com/r-lib/testthat/blob/main/R/reporter-llm.R>
# * devtools: <https://github.com/r-lib/devtools/blob/main/R/utils.R>
# * cli: <https://github.com/r-lib/cli/blob/main/R/tty.R>
#
# ## Changelog
#
# 2026-12-31:
# * Initial version with `is_agent()`.
#
# nocov start

# Detects Posit Assistant, Claude Code, Gemini CLI, Cursor, and Codex.
# For any other agent, set the environment variable `AGENT` to a non-empty value.
is_agent <- function() {
  isTRUE(getOption("posit_assistant")) ||
    any(nzchar(Sys.getenv(c("AGENT", "CLAUDECODE", "GEMINI_CLI", "CURSOR_AGENT", "CODEX_CI"))))
}

# nocov end
