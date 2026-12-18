#' Read and write Stata DTA files
#'
#' @description
#' Currently haven can read and write logical, integer, numeric, character
#' and factors. See [labelled()] for how labelled variables in
#' Stata are handled in R.
#'
#' Character vectors will be stored as `strL` if any components are
#' `strl_threshold` bytes or longer (and `version` >= 13); otherwise they will
#' be stored as the appropriate `str#`.
#'
#' @section Character encoding:
#' Prior to Stata 14, files did not declare a text encoding, and the
#' default encoding differed across platforms. If `encoding = NULL`,
#' haven assumes the encoding is windows-1252, the text encoding used by
#' Stata on Windows. Unfortunately Stata on Mac and Linux use a different
#' default encoding, "latin1". If you encounter an error such as
#' "Unable to convert string to the requested encoding", try
#' `encoding = "latin1"`
#'
#' For Stata 14 and later, you should not need to manually specify `encoding`
#' value unless the value was incorrectly recorded in the source file.
#'
#' Because older files don't declare an encoding, `write_dta()` errors if the
#' data contains non-ASCII text and `version` is less than 14.
#'
#' @section Stata versions:
#' The `version` argument controls which Stata file format is used, which
#' determines compatibility with different versions and flavours of Stata.
#' The following table shows the supported versions:
#'
#' \tabular{llll}{
#'   \strong{version} \tab \strong{File format} \tab \strong{Stata version} \tab \strong{Compatible flavours} \cr
#'   8-9   \tab 113 \tab Stata 8-9   \tab BE, SE, MP \cr
#'   10-11 \tab 114 \tab Stata 10-11 \tab BE, SE, MP \cr
#'   12    \tab 115 \tab Stata 12    \tab BE, SE, MP \cr
#'   13    \tab 117 \tab Stata 13    \tab BE, SE, MP \cr
#'   14    \tab 118 \tab Stata 14+   \tab BE, SE, MP \cr
#'   15    \tab 119 \tab Stata 15+   \tab MP only
#' }
#'
#' In most cases you should use the default `version = 14`:
#' \itemize{
#'   \item Versions 8-14 create files readable by all flavours of Stata
#'     (Stata/BE, Stata/SE, and Stata/MP).
#'   \item Version 15 creates format 119 files, designed for datasets exceeding
#'     32,767 variables. These files can only be opened by Stata/MP, even if
#'     your dataset has fewer variables. Stata/BE and Stata/SE will refuse to
#'     open these files with an error like "dataset too large".
#' }
#'
#' Only use `version = 15` if you need to write a dataset with more than 32,767
#' variables and your recipients have access to Stata/MP.
#'
#' @inheritParams read_spss
#' @param encoding The character encoding used for the file. Generally,
#'   only needed for Stata 13 files and earlier. See Encoding section
#'   for details.
#' @inherit labelled-output return
#' @export
#' @examples
#' path <- system.file("examples", "iris.dta", package = "haven")
#' read_dta(path)
#'
#' tmp <- tempfile(fileext = ".dta")
#' write_dta(mtcars, tmp)
#' read_dta(tmp)
#' read_stata(tmp)
read_dta <- function(
  file,
  encoding = NULL,
  col_select = NULL,
  skip = 0,
  n_max = Inf,
  progress = NULL,
  .name_repair = "unique"
) {
  check_string(encoding, allow_null = TRUE)
  check_number_whole(skip, min = 0)
  n_max <- check_n_max(n_max)
  progress <- local_progress_bar(progress)

  encoding <- encoding %||% ""

  spec <- datasource(file)
  header <- read(spec, df_parse_options("dta", encoding))
  cols <- select_cols(names(header), {{ col_select }}, .name_repair)

  options <- df_parse_options(
    "dta",
    encoding = encoding,
    cols_skip = cols$skip,
    n_max = n_max,
    rows_skip = skip,
    progress = progress
  )
  data <- read(spec, options)
  output_cols(data, cols)
}

#' @export
#' @rdname read_dta
read_stata <- read_dta

#' @export
#' @rdname read_dta
#' @param data Data frame to write. File and variable metadata stored with
#'   [meta()] is used where possible; see [meta_df_stata()] and
#'   [meta_var_stata()] for the fields that affect the output.
#' @param version File version to use. Supports versions 8-15. Defaults to
#'   the version recorded in the metadata of `data` (if it was read with
#'   [read_dta()]), otherwise 14. See the "Stata versions" section below for
#'   details on compatibility.
#' @param label Dataset label to use, or `NULL`. Defaults to the value stored in
#'   the "label" attribute of `data`. Must be <= 80 characters.
#' @param strl_threshold Any character vectors with a maximum length greater
#'   than `strl_threshold` bytes will be stored as a long string (strL) instead
#'   of a standard string (str#) variable if `version` >= 13. This defaults to
#'   2045, the maximum length of str# variables. See the Stata [long
#'   string](https://www.stata.com/features/overview/long-strings/)
#'   documentation for more details.
#' @param adjust_tz Stata, SPSS and SAS do not have a concept of time zone,
#'   and all [date-time] variables are treated as UTC. `adjust_tz` controls
#'   how the timezone of date-time values is treated when writing.
#'
#'   * If `TRUE` (the default) the timezone of date-time values is ignored, and
#'   they will display the same in R and Stata/SPSS/SAS, e.g.
#'   `"2010-01-01 09:00:00 NZDT"` will be written as `"2010-01-01 09:00:00"`.
#'   Note that this changes the underlying numeric data, so use caution if
#'   preserving between-time-point differences is critical.
#'   * If `FALSE`, date-time values are written as the corresponding UTC value,
#'   e.g. `"2010-01-01 09:00:00 NZDT"` will be written as
#'   `"2009-12-31 20:00:00"`.
write_dta <- function(
  data,
  path,
  version = NULL,
  label = attr(data, "label"),
  strl_threshold = 2045,
  adjust_tz = TRUE
) {
  check_data_frame(data)
  check_string(path)
  version <- version %||% meta_df_field(data, "stata", "version") %||% 14
  check_number_whole(version)
  check_dta_label(label)
  check_number_whole(strl_threshold, min = 0, max = 2045)
  check_bool(adjust_tz)
  check_dta(data, version)
  check_dta_ascii(data, version, label)

  if (isTRUE(adjust_tz)) {
    data_out <- adjust_tz(data)
  } else {
    data_out <- data
  }

  write_dta_(
    data_out,
    normalizePath(path, mustWork = FALSE),
    version = stata_file_format(version),
    label = label,
    strl_threshold = strl_threshold,
    meta = writer_meta(data_out, "stata")
  )

  invisible(data)
}

stata_file_format <- function(version, call = caller_env()) {
  check_number_whole(version, call = call)
  version <- as.integer(version)

  if (version == 15L) {
    119
  } else if (version == 14L) {
    118
  } else if (version == 13L) {
    117
  } else if (version == 12L) {
    115
  } else if (version %in% c(10L, 11L)) {
    114
  } else if (version %in% c(8L, 9L)) {
    113
  } else {
    cli_abort(
      "Stata version {.val {version}} is not currently supported.",
      call = call
    )
  }
}

check_dta <- function(data, version, call = caller_env()) {
  # Check variable names
  bad_name <- !grepl("^[A-Za-z_][A-Za-z0-9_]*$", names(data))
  bad_length <- nchar(names(data)) > 32
  bad_vars <- if (version >= 14) bad_length else bad_length | bad_name
  if (any(bad_vars)) {
    cli_abort(
      c(
        "Variables in {.arg data} must have valid Stata variable names.",
        x = "Problems: {.var {var_names(data, bad_vars)}}"
      ),
      call = call
    )
  }

  # Check double vectors can only have labelled integers
  bad_labels <- vapply(data, has_non_integer_labels, logical(1))
  if (any(bad_labels)) {
    cli_abort(
      c(
        "Stata only supports labelling integers between -2,147,483,647 and 2,147,483,620.",
        x = "Problems: {.var {var_names(data, bad_labels)}}"
      ),
      call = call
    )
  }
}

# Files before version 14 don't declare an encoding, and ReadStat writes the
# UTF-8 bytes as is, so they would be misread
check_dta_ascii <- function(data, version, label, call = caller_env()) {
  if (version >= 14) {
    return(invisible())
  }

  meta <- writer_meta(data, "stata")
  bad_text <- vapply(data, has_non_ascii_text, logical(1))
  bad_format <- vapply(meta$vars, \(x) is_non_ascii(x$format), logical(1))
  bad_vars <- bad_text | bad_format
  problems <- c(
    if (any(bad_vars)) "Problems: {.var {var_names(data, bad_vars)}}",
    if (is_non_ascii(label)) "Problem: {.arg label}",
    if (is_non_ascii(meta$df$notes)) "Problem: file notes"
  )
  if (length(problems) > 0) {
    cli_abort(
      c(
        "{.arg data} can't contain non-ASCII text when {.arg version} is less than 14.",
        set_names(problems, "x"),
        i = "Use {.code version = 14} to write text as UTF-8."
      ),
      call = call
    )
  }
}

check_dta_label <- function(
  label,
  arg = caller_arg(label),
  call = caller_env()
) {
  if (!is.null(label)) {
    check_string(label, arg = arg, call = call)

    if (nchar(label) > 80) {
      cli_abort("{.arg label} must be 80 characters or fewer.", call = call)
    }
  }
}


# helpers -----------------------------------------------------------------

has_non_integer_labels <- function(x) {
  if (is.null(attr(x, "labels"))) {
    return(FALSE)
  }

  if (!is.labelled(x)) {
    return(FALSE)
  }

  if (!is.double(x)) {
    return(FALSE)
  }

  !is_stata_long(attr(x, "labels"))
}

has_non_ascii_text <- function(x) {
  is_non_ascii(attr(x, "label", exact = TRUE)) ||
    (is.labelled(x) && is_non_ascii(names(attr(x, "labels")))) ||
    is_non_ascii(if (is.factor(x)) levels(x) else x)
}

is_non_ascii <- function(x) {
  is.character(x) &&
    any(grepl("[\\x80-\\xff]", x, perl = TRUE, useBytes = TRUE))
}

# Stata stores value label values as 4-byte integers, with values above
# 2,147,483,620 reserved for missing values
is_stata_long <- function(x) {
  if (!typeof(x) %in% c("double", "integer")) {
    return(FALSE)
  }

  x <- x[!is.na(x)]
  all(x == trunc(x) & x >= -2147483647 & x <= 2147483620)
}
