transform_files <- function(files, scope) {
  force(scope)

  changed <- transform_lines(files, function(text, path) markdownify_roxy_lines(text, scope, path))

  if (is_roxygen_field_markdown()) {
    ui_info("Running {ui_code('devtools::document()')}")
    devtools::document(proj_get())
  } else {
    ui_todo("Run {ui_code('devtools::document()')}")
  }

  ui_todo("Review the changes carefully")
  ui_todo("Commit the changes to version control")
  if (is_agent()) {
    ui_todo("Call {ui_code('roxygen2md::cruise_control()')} for what is left, it converts in stages, and commits each stage after your review")
  } else if (scope != "full") {
    ui_todo("Run {ui_code('roxygen2md::roxygen2md()')} with a stricter {ui_code('scope')} argument")
  }

  invisible(changed)
}

markdownify_roxy_lines <- function(text, scope, path) {
  roxy_lines <- which(get_roxy_lines(text))
  blocks <- split(roxy_lines, cumsum(c(0, diff(roxy_lines)) != 1))

  for (block in blocks) {
    # All other scopes only convert macros
    if (scope != "indent" && !any(grepl("\\", text[block], fixed = TRUE))) next
    new_text <- strsplit(markdownify(paste(text[block], collapse = "\n"), scope), "\n")[[1]]
    if (length(new_text) == length(block)) {
      text[block] <- new_text
    } else {
      # Other lines would be lost, or end up in the wrong place
      lines <- if (length(block) == 1) paste("line", block) else paste("lines", block[1], "to", block[length(block)])
      cli::cli_warn(c(
        "The conversion skips {lines} of {.file {path}}.",
        "i" = "The number of lines would change. Please edit these lines by hand."
      ))
    }
  }

  text
}

get_roxy_lines <- function(text) {
  re_matches(
    text,
    rex(
      start,
      any_blanks,
      one_or_more("#"),
      "'"
    )
  )
}
