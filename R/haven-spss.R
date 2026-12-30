#' Read and write SPSS files
#'
#' `read_sav()` reads both `.sav` and `.zsav` files; `write_sav()` creates
#' `.zsav` files when `compress = TRUE`. `read_por()` reads `.por` files.
#' `read_spss()` uses either `read_por()` or `read_sav()` based on the
#' file extension.
#'
#' Currently haven can read and write logical, integer, numeric, character
#' and factors. See [labelled_spss()] for how labelled variables in
#' SPSS are handled in R.
#'
#' @section Reproducible output:
#' Files include a creation time, so by default writing the same data twice
#' produces files that differ slightly. For byte-for-byte reproducible output,
#' set the
#' [`SOURCE_DATE_EPOCH`](https://reproducible-builds.org/specs/source-date-epoch/)
#' environment variable to a whole number of seconds since 1970-01-01 UTC. It's
#' used in place of the current time, and the creation time stored inside the
#' file is recorded in UTC.
#'
#' * `write_sav()`, `write_dta()`, and `write_xpt()`: these formats don't record
#'   a time zone, so when read outside UTC, the creation time will be off by the
#'   UTC offset.
#' * `write_dta()`: Stata files can't record a creation time of 0, so it's left
#'   blank.
#'
#' If the [meta()] of `data` includes a `created` time (e.g. because `data` was
#' read by haven), that is used instead of `SOURCE_DATE_EPOCH`. Use [zap_meta()]
#' to remove it.
#'
#' @inheritParams tibble::as_tibble
#' @param file Either a path to a file, a URL, a connection, or a raw vector.
#'   Remote files are downloaded before reading.
#' @param path Path to a file where the data will be written.
#' @param data Data frame to write.
#' @param encoding The character encoding used for the file. The default,
#'   `NULL`, use the encoding specified in the file, but sometimes this
#'   value is incorrect and it is useful to be able to override it.
#' @param col_select Columns to include in the results. You can use the same
#'   mini-language as `dplyr::select()` to refer to the columns by name. Use
#'   `c()` to use more than one selection expression. Although this
#'   usage is less common, `col_select` also accepts a numeric column index. See
#'   [`?tidyselect::language`][tidyselect::language] for full details on the
#'   selection language.
#'
#'   Predicates using [`where()`][tidyselect::where] are not supported.
#' @param skip Number of lines to skip before reading data.
#' @param n_max Maximum number of lines to read.
#'
#'   Set to 0 to return just metadata, i.e. data frame containing correctly
#'   typed (but empty) columns along with all data frame and variable metadata.
#' @param progress Display a progress bar? The default, `NULL`, only displays
#'   it in an interactive session. The automatic progress bar can be disabled
#'   with `options(haven.show_progress = FALSE)`.
#' @inherit labelled-output return
#' @name read_spss
#' @examples
#' path <- system.file("examples", "iris.sav", package = "haven")
#' read_sav(path)
#'
#' tmp <- tempfile(fileext = ".sav")
#' write_sav(mtcars, tmp)
#' read_sav(tmp)
NULL

#' @export
#' @rdname read_spss
read_sav <- function(
  file,
  encoding = NULL,
  user_na = FALSE,
  col_select = NULL,
  skip = 0,
  n_max = Inf,
  progress = NULL,
  .name_repair = "unique"
) {
  check_string(encoding, allow_null = TRUE)
  check_bool(user_na)
  check_number_whole(skip, min = 0)
  n_max <- check_n_max(n_max)
  progress <- local_progress_bar(progress)

  encoding <- encoding %||% ""

  spec <- datasource(file)
  header <- read(spec, df_parse_options("sav", encoding = encoding))
  cols <- select_cols(names(header), {{ col_select }}, .name_repair)

  options <- df_parse_options(
    "sav",
    encoding = encoding,
    user_na = user_na,
    cols_skip = cols$skip,
    n_max = n_max,
    rows_skip = skip,
    progress = progress
  )
  data <- read(spec, options)
  output_cols(data, cols)
}

#' @export
#' @rdname read_spss
read_por <- function(
  file,
  user_na = FALSE,
  col_select = NULL,
  skip = 0,
  n_max = Inf,
  progress = NULL,
  .name_repair = "unique"
) {
  check_bool(user_na)
  check_number_whole(skip, min = 0)
  n_max <- check_n_max(n_max)
  progress <- local_progress_bar(progress)

  spec <- datasource(file)
  header <- read(spec, df_parse_options("por"))
  cols <- select_cols(names(header), {{ col_select }}, .name_repair)

  options <- df_parse_options(
    "por",
    user_na = user_na,
    cols_skip = cols$skip,
    n_max = n_max,
    rows_skip = skip,
    progress = progress
  )
  data <- read(spec, options)

  output_cols(data, cols)
}

#' @export
#' @rdname read_spss
#' @param data Data frame to write. File and variable metadata stored with
#'   [meta()] is used where possible; see [meta_df_spss()] and
#'   [meta_var_spss()] for the fields that affect the output.
#' @param compress Compression type to use:
#'
#'   * "byte": the default, uses byte compression.
#'   * "none": no compression. This is useful for software that has issues with
#'     byte compressed `.sav` files (e.g. SAS).
#'   * "zsav": uses zlib compression and produces a `.zsav` file. zlib
#'     compression is supported by SPSS version 21.0 and above.
#'
#'   `TRUE` and `FALSE` can be used for backwards compatibility, and correspond
#'   to the "zsav" and "none" options respectively.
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
#' @param label Dataset label to use, or `NULL`. Defaults to the value stored in
#'   the "label" attribute of `data`. Must be <= 64 bytes.
write_sav <- function(
  data,
  path,
  compress = c("byte", "none", "zsav"),
  adjust_tz = TRUE,
  label = attr(data, "label")
) {
  check_sav(data)
  check_string(path)
  check_sav_label(label)
  if (isTRUE(compress)) {
    compress <- "zsav"
  } else if (isFALSE(compress)) {
    compress <- "none"
  } else {
    compress <- arg_match(compress)
  }
  check_bool(adjust_tz)

  if (isTRUE(adjust_tz)) {
    data_out <- adjust_tz(data)
  } else {
    data_out <- data
  }

  meta <- writer_meta(data_out, "spss")
  with_writer_timezone(
    meta,
    write_sav_(
      data_out,
      normalizePath(path, mustWork = FALSE),
      compress = compress,
      label = label,
      meta = meta
    )
  )
  invisible(data)
}

#' @export
#' @rdname read_spss
#' @param user_na If `TRUE` variables with user defined missing will
#'   be read into [labelled_spss()] objects. If `FALSE`, the
#'   default, user-defined missings will be converted to `NA`.
read_spss <- function(
  file,
  user_na = FALSE,
  col_select = NULL,
  skip = 0,
  n_max = Inf,
  progress = NULL,
  .name_repair = "unique"
) {
  check_bool(user_na)
  check_number_whole(skip, min = 0)
  n_max <- check_n_max(n_max)
  check_bool(progress, allow_null = TRUE)

  ext <- tolower(tools::file_ext(file))

  switch(
    ext,
    sav = read_sav(
      file,
      user_na = user_na,
      col_select = {{ col_select }},
      n_max = n_max,
      skip = skip,
      progress = progress,
      .name_repair = .name_repair
    ),
    zsav = read_sav(
      file,
      user_na = user_na,
      col_select = {{ col_select }},
      n_max = n_max,
      skip = skip,
      progress = progress,
      .name_repair = .name_repair
    ),
    por = read_por(
      file,
      user_na = user_na,
      col_select = {{ col_select }},
      n_max = n_max,
      skip = skip,
      progress = progress,
      .name_repair = .name_repair
    ),
    cli_abort("Unknown extension {.file .{ext}}.")
  )
}

check_sav_label <- function(
  label,
  arg = caller_arg(label),
  call = caller_env()
) {
  check_string(label, allow_null = TRUE, arg = arg, call = call)
  if (!is.null(label) && nchar(label, type = "bytes") > 64) {
    cli_abort("{.arg {arg}} must be 64 bytes or fewer.", call = call)
  }
}

check_sav <- function(data, call = caller_env()) {
  check_data_frame(data, call = call)

  # Check variable names
  # https://www.ibm.com/docs/en/spss-statistics/28.0.0?topic=variables-variable-names
  #
  # SPSS variable names support non-ASCII characters.
  # The first character must be a letter or @ symbol. After the first letter,
  # SPSS ostensibly supports "letters, numbers, nonpunctuation characters, and a
  # period". In practice it's hard to tell exactly what non-punctuation
  # characters are supported.
  #
  # For simplicity, we allow characters with the Unicode properties
  # letters (\pL), numbers (\pN) and currency symbols (\pSc).
  bad_name <- !grepl(
    "^[\\pL@]([\\pL\\pN\\pSc._$#@]*[\\pL\\pN\\pSc_$#@])?$",
    names(data),
    perl = TRUE
  )
  reserved_keyword <-
    toupper(names(data)) %in%
    c(
      "ALL",
      "AND",
      "BY",
      "EQ",
      "GE",
      "GT",
      "LE",
      "LT",
      "NE",
      "NOT",
      "OR",
      "TO",
      "WITH"
    )
  bad_length <- nchar(names(data), type = "bytes") > 64
  bad_vars <- bad_length | bad_name | reserved_keyword
  if (any(bad_vars)) {
    cli_abort(
      c(
        "Variables in {.arg data} must have valid SPSS variable names.",
        x = "Problems: {.var {var_names(data, bad_vars)}}"
      ),
      call = call
    )
  }

  # Check variable name duplication
  dupe_vars <- duplicated(tolower(names(data))) |
    duplicated(tolower(names(data)), fromLast = TRUE)
  if (any(dupe_vars)) {
    cli_abort(
      c(
        "SPSS does not allow duplicate variable names.",
        i = "Variable names are case-insensitive in SPSS.",
        x = "Problems: {.var {var_names(data, dupe_vars)}}"
      ),
      call = call
    )
  }

  # Check factor lengths
  level_lengths <- vapply(data, max_level_length, integer(1))

  bad_lengths <- level_lengths > 120
  if (any(bad_lengths)) {
    cli_abort(
      c(
        "SPSS only supports levels with <= 120 characters.",
        x = "Problems: {.var {var_names(data, bad_lengths)}}"
      ),
      call = call
    )
  }
}

# Helpers -----------------------------------------------------------------

max_level_length <- function(x) {
  if (!is.factor(x)) {
    return(0L)
  }

  max(0L, nchar(levels(x)), na.rm = TRUE)
}
