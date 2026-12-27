# read_sas ----------------------------------------------------------------

test_that("variable label stored as attributes", {
  df <- read_sas(test_path("sas/hadley.sas7bdat"))
  expect_equal(attr(df$gender, "label"), NULL)
  expect_equal(attr(df$q1, "label"), "The instructor was well prepared")
})

test_that("value labels parsed from bcat file", {
  df <- read_sas(
    test_path("sas/hadley.sas7bdat"),
    test_path("sas/formats.sas7bcat")
  )

  expect_s3_class(df$gender, "haven_labelled")
  expect_equal(attr(df$gender, "labels"), c(Female = "f", Male = "m"))
  expect_equal(attr(df$workshop, "labels"), c(R = 1, SAS = 2))
})

test_that("data and catalog files can be different kinds of input", {
  data_path <- test_path("sas/hadley.sas7bdat")
  cat_path <- test_path("sas/formats.sas7bcat")
  data_raw <- readBin(data_path, "raw", file.size(data_path))

  df <- read_sas(data_raw, cat_path)
  expect_equal(attr(df$workshop, "labels"), c(R = 1, SAS = 2))
})

test_that("value labels read in as same type as vector", {
  df <- read_sas(
    test_path("sas/hadley.sas7bdat"),
    test_path("sas/formats.sas7bcat")
  )

  expect_equal(typeof(df$gender), typeof(attr(df$gender, "labels")))
  expect_equal(typeof(df$workshop), typeof(attr(df$workshop, "labels")))
})

test_that("date times are converted into corresponding R types", {
  df <- read_sas(test_path("sas/datetime.sas7bdat"))
  expect_equal(df$VAR1[1], ISOdatetime(2015, 02, 02, 14, 42, 12, "UTC"))
  expect_equal(df$VAR2[1], as.Date("2015-02-02"))
  expect_equal(df$VAR3[1], as.Date("2015-02-02"))
  expect_equal(df$VAR4[1], as.Date("2015-02-02"))
  expect_equal(df$VAR5[1], hms::hms(52932))
})

test_that("dates after year 4000 match SAS's calendar (#728)", {
  df <- read_xpt(test_path("sas/far-future-dates.xpt"))
  dates <- as.Date(c("2022-08-10", "7777-07-07", "9999-09-09"))
  expect_equal(zap_meta(df$date), dates)
  expect_equal(
    zap_meta(df$datetime),
    as.POSIXct(paste(dates, "12:00"), tz = "UTC")
  )
})

test_that("tagged missings are read correctly", {
  x <- read_sas(
    test_path("sas/tagged-na.sas7bdat"),
    test_path("sas/tagged-na.sas7bcat")
  )$x
  expect_equal(na_tag(x), c(rep(NA, 5), "a", "h", "z"))

  labels <- attr(x, "labels")
  expect_equal(na_tag(labels), c("a", "z"))
})

test_that("connections are read", {
  file_conn <- file(test_path("sas/hadley.sas7bdat"))
  expect_identical(read_sas(file_conn), read_sas("sas/hadley.sas7bdat"))
})


# Row skipping ------------------------------------------------------------

test_that("using skip returns correct number of rows", {
  rows_after_skipping <- function(n) {
    nrow(read_sas(test_path("sas/hadley.sas7bdat"), skip = n))
  }

  n <- rows_after_skipping(0)

  expect_equal(rows_after_skipping(1), n - 1)
  expect_equal(rows_after_skipping(n - 1), 1)
  expect_equal(rows_after_skipping(n + 0), 0)
  expect_equal(rows_after_skipping(n + 1), 0)
})

# Row limiting ------------------------------------------------------------

test_that("can limit the number of rows to read", {
  rows_with_limit <- function(n) {
    nrow(read_sas(test_path("sas/hadley.sas7bdat"), n_max = n))
  }

  n <- rows_with_limit(Inf)
  expect_equal(rows_with_limit(0), 0)
  expect_equal(rows_with_limit(1), 1)
  expect_equal(rows_with_limit(n), n)
  expect_equal(rows_with_limit(n + 1), n)

  # alternatives for unlimited rows
  expect_equal(rows_with_limit(NA), n)
  expect_equal(rows_with_limit(-1), n)
})

test_that("progress controls the progress bar", {
  skip_on_cran()
  local_options(
    cli.progress_show_after = 0,
    cli.progress_handlers_only = "logger"
  )
  path <- test_path("sas/hadley.sas7bdat")

  out <- capture.output(. <- read_sas(path, progress = TRUE))
  expect_match(out, "terminated (done)", fixed = TRUE, all = FALSE)

  out <- capture.output(. <- read_sas(path, progress = FALSE))
  expect_equal(out, character())
})

test_that("n_max = 0 returns correctly typed empty columns with metadata", {
  full <- read_sas(test_path("sas/hadley.sas7bdat"))
  empty <- read_sas(test_path("sas/hadley.sas7bdat"), n_max = 0)

  expect_equal(nrow(empty), 0)
  expect_equal(lapply(empty, class), lapply(full, class))
  expect_equal(lapply(empty, attr, "label"), lapply(full, attr, "label"))
  expect_equal(attr(empty, "haven_meta"), attr(full, "haven_meta"))
})

test_that("throws informative error on bad row limit", {
  rows_with_limit <- function(n) {
    nrow(read_sas(test_path("sas/hadley.sas7bdat"), n_max = n))
  }

  expect_snapshot(error = TRUE, {
    rows_with_limit(1:5)
    rows_with_limit("foo")
  })
})

# Column selection --------------------------------------------------------

test_that("can select columns to read, with tidyselect semantics", {
  with_col_select <- function(x) {
    read_sas(test_path("sas/hadley.sas7bdat"), col_select = {{ x }})
  }

  full_data <- with_col_select(NULL)
  n_col <- ncol(full_data)

  expect_equal(with_col_select("id"), full_data[, "id"])
  expect_equal(with_col_select(id), full_data[, "id"])
  expect_equal(with_col_select(2:3), full_data[, 2:3])
  expect_equal(with_col_select(tidyselect::last_col()), full_data[, n_col])
})

test_that("throws error on empty column selection", {
  with_col_select <- function(x) {
    read_sas(test_path("sas/hadley.sas7bdat"), col_select = {{ x }})
  }

  expect_error(with_col_select(character()), "at least one")
  expect_error(with_col_select(tidyselect::starts_with("x")), "at least one")
})

test_that("can select columns when a catalog file is present", {
  expect_named(
    read_sas(
      test_path("sas/hadley.sas7bdat"),
      test_path("sas/formats.sas7bcat"),
      col_select = "workshop"
    ),
    "workshop"
  )
})

test_that("catalog without encoding uses data file encoding (#836)", {
  df <- read_sas(
    test_path("sas/utf8-catalog.sas7bdat"),
    test_path("sas/utf8-catalog.sas7bcat")
  )
  expect_equal(names(attr(df$x, "labels")), c("\u00c1ple", "Zebra"))
})

test_that("meta records the encoding used to read the file (#796)", {
  path <- test_path("sas/hadley.sas7bdat")
  expect_equal(meta(read_sas(path))@encoding, "WINDOWS-1252")
  expect_equal(meta(read_sas(path, encoding = "latin1"))@encoding, "latin1")
  expect_equal(
    meta(read_sas(test_path("sas/utf8-catalog.sas7bdat")))@encoding,
    "UTF-8"
  )

  # No declared encoding
  raw <- readBin(path, "raw", file.size(path))
  raw[71] <- as.raw(0)
  expect_equal(meta(read_sas(raw))@encoding, "WINDOWS-1252")
})

# read_xpt ----------------------------------------------------------------

test_that("can read date/times", {
  x <- as.Date("2018-01-01")
  df <- data.frame(date = x, datetime = as.POSIXct(x))
  path <- withr::local_tempfile()
  write_xpt(df, path)

  res <- read_xpt(path)
  expect_s3_class(res$date, "Date")
  expect_s3_class(res$datetime, "POSIXct")
})

test_that("date/times with character data throw a warning (#747)", {
  df <- data.frame(
    id = 1:2,
    date = structure(c("20424", "20487"), label = "Date", class = "Date")
  ) # would not work with tibble()

  path <- withr::local_tempfile()
  write_xpt(df, path)

  expect_warning(
    out <- read_xpt(path),
    "will be returned as a regular string variable"
  )

  expect_equal(
    zap_meta(out$date),
    structure(c("20424", "20487"), label = "Date")
  )
  expect_equal(meta(out$date)@format, "DATE")
})

test_that("n_max = 0 returns correctly typed empty columns with metadata (xpt)", {
  full <- read_xpt(test_path("sas/far-future-dates.xpt"))
  empty <- read_xpt(test_path("sas/far-future-dates.xpt"), n_max = 0)

  expect_equal(nrow(empty), 0)
  expect_equal(lapply(empty, class), lapply(full, class))
  expect_equal(lapply(empty, attr, "label"), lapply(full, attr, "label"))
  expect_equal(attr(empty, "haven_meta"), attr(full, "haven_meta"))
})

# write_xpt ---------------------------------------------------------------

test_that("width roundtrips through xpt (#782)", {
  df <- data.frame(date = as.Date("2025-01-02"))
  meta(df$date, "sas")@format <- "DATE9."
  meta(df$date, "sas")@width <- 8L

  out <- roundtrip_file(df, "xpt")
  expect_equal(meta(out$date)@width, 8L)

  # stable on re-write
  out2 <- roundtrip_file(out, "xpt")
  expect_equal(meta(out2$date)@width, 8L)

  df <- data.frame(x = 1.5)
  meta(df$x, "sas")@format <- "DATETIME20.2"

  out <- roundtrip_file(df, "xpt")
  expect_equal(meta(out$x), meta_var_sas(format = "DATETIME20.2", width = 8L))
})

test_that("XPT storage widths are independent of the display format (#880)", {
  values <- c(512.01, 512.02)
  df <- data.frame(wide = values, narrow = values, text = c("a", "b"))
  meta(df$wide) <- meta_var_sas(format = "3.", width = 8)
  meta(df$narrow) <- meta_var_sas(format = "3.", width = 3)
  meta(df$text) <- meta_var_sas(format = "$5.", width = 10)

  for (version in c(5, 8)) {
    out <- roundtrip_file(df, "xpt", version = version, name = "TEST")
    expect_identical(meta(out$wide), meta(df$wide))
    expect_identical(meta(out$narrow), meta(df$narrow))
    expect_identical(meta(out$text), meta(df$text))

    rewritten <- roundtrip_file(out, "xpt")
    expect_identical(zap_meta(rewritten$wide), values)
    expect_identical(zap_meta(rewritten$narrow), c(512, 512))
  }
})

test_that("can roundtrip basic types", {
  x <- runif(10)
  expect_equal(roundtrip_var(x, "xpt"), x)
  expect_equal(roundtrip_var(1:10, "xpt"), 1:10)
  expect_equal(roundtrip_var(c(TRUE, FALSE), "xpt"), c(1, 0))
  expect_equal(roundtrip_var(letters, "xpt"), letters)
})

test_that("can roundtrip missing values (as much as possible)", {
  expect_equal(roundtrip_var(NA, "xpt"), NA_integer_)
  expect_equal(roundtrip_var(NA_real_, "xpt"), NA_real_)
  expect_equal(roundtrip_var(NA_integer_, "xpt"), NA_integer_)
  expect_equal(roundtrip_var(NA_character_, "xpt"), "")
})

test_that("can roundtrip date times", {
  x1 <- c(as.Date("2010-01-01"), NA)
  expect_equal(roundtrip_var(x1, "xpt"), x1)

  # converted to same time in UTC
  x2 <- as.POSIXct("2010-01-01 09:00", tz = "Pacific/Auckland")
  expect_equal(
    roundtrip_var(x2, "xpt"),
    as.POSIXct("2010-01-01 09:00", tz = "UTC")
  )

  x2_utc <- x2
  attr(x2_utc, "tzone") <- "UTC"
  expect_equal(
    roundtrip_var(x2, "xpt", adjust_tz = FALSE),
    x2_utc
  )

  attr(x2, "label") <- "abc"
  expect_equal(attr(roundtrip_var(x2, "xpt"), "label"), "abc")
})

test_that("can roundtrip dates after year 4000 (#728)", {
  x1 <- as.Date(c("3999-12-31", "4000-03-01", "8000-03-01", "9999-12-31"))
  expect_equal(roundtrip_var(x1, "xpt"), x1)

  x2 <- .POSIXct(as.numeric(x1) * 86400 + 45296, tz = "UTC")
  expect_equal(roundtrip_var(x2, "xpt"), x2)
})

test_that("can roundtrip tagged NAs", {
  x <- c(1, 2, tagged_na("a", "b"), NA)
  expect_equal(roundtrip_var(x, "dta"), x)

  tags <- tagged_na("a", "b")
  y <- labelled(
    x,
    c("ABC" = tags[1], "DEF" = tags[2])
  )
  expect_equal(roundtrip_var(y, "xpt"), x)
})

test_that("write_xpt() errors on non-ASCII tagged NAs (#869)", {
  df <- tibble(x = tagged_na("\u00c9"))
  path <- withr::local_tempfile(fileext = ".xpt")

  expect_snapshot(error = TRUE, {
    write_xpt(df, path)
  })
})

test_that("can roundtrip trailing empty rows in xpt v8 (#754)", {
  df <- tibble::tibble(a = c("a", "", ""))
  expect_equal(nrow(roundtrip_xpt(df, version = 8)), 3)
})

test_that("invalid files generate informative errors", {
  expect_snapshot(error = TRUE, {
    write_xpt(mtcars, file.path(withr::local_tempdir(), " temp.xpt"))
  })
})

test_that("write_xpt validates variable name length", {
  path <- withr::local_tempfile(fileext = ".xpt")

  # Version 5: names at exactly 8 bytes should succeed
  df_ok_v5 <- data.frame(X1234567 = 1, ABCDEFGH = 2)
  expect_no_error(write_xpt(df_ok_v5, path, version = 5, name = "test"))

  # Version 5: names exceeding 8 bytes should error
  df_bad_v5 <- data.frame(X12345678 = 1)
  expect_snapshot(error = TRUE, {
    write_xpt(df_bad_v5, path, version = 5, name = "test")
  })

  # Version 5: multiple bad names should all be reported
  df_multi_v5 <- data.frame(X1234567_ABC = 1, X1234567_XYZ = 2)
  expect_snapshot(error = TRUE, {
    write_xpt(df_multi_v5, path, version = 5, name = "test")
  })

  # Version 8: names at exactly 32 bytes should succeed
  df_ok_v8 <- data.frame(X1234567890123456789012345678901 = 1)
  expect_no_error(write_xpt(df_ok_v8, path, version = 8, name = "test"))

  # Version 8: names exceeding 32 bytes should error
  df_bad_v8 <- data.frame(X12345678901234567890123456789012 = 1)
  expect_snapshot(error = TRUE, {
    write_xpt(df_bad_v8, path, version = 8, name = "test")
  })
})

test_that("can roundtrip file labels", {
  df <- tibble(x = 1)
  expect_null(attr(roundtrip_xpt(df), "label"))
  expect_equal(attr(roundtrip_xpt(df, label = "abcd"), "label"), "abcd")

  attr(df, "label") <- "abc"
  expect_equal(attr(roundtrip_xpt(df), "label"), "abc")
  expect_equal(attr(roundtrip_xpt(df, label = "abcd"), "label"), "abcd")
  expect_null(attr(roundtrip_xpt(df, label = NULL), "label"))
})

test_that("can roundtrip format attribute", {
  df <- tibble(
    char_var = structure("Hello!", format.sas = "$CHAR"),
    long_char = structure("111111111111111", format.sas = "$CHAR10"),
    date_var = structure(Sys.Date(), format.sas = "DATE9"),
    a = structure(100.12345, format.sas = "10.3"),
    b = structure(100.12345, format.sas = "10"),
    c = structure(100.12345, format.sas = "F10.3"),
    d = structure(100.12345, format.sas = "F10"),
    e = structure(100.12345, format.sas = "COMMA10.3")
  )

  path <- withr::local_tempfile()

  write_xpt(df, path)
  out <- read_xpt(path)

  # ReadStat reports formats with a width but no decimals with a trailing "."
  expect_equal(
    unname(vapply(out, \(x) meta(x)@format, character(1))),
    c(
      "$CHAR",
      "$CHAR10.",
      "DATE9.",
      "10.3",
      "10.",
      "F10.3",
      "F10.",
      "COMMA10.3"
    )
  )
  expect_identical(zap_meta(out), zap_meta(df))
})

test_that("user-defined formats that start with date format names stay numeric", {
  df <- tibble(
    custom = structure(19000, format.sas = "DAYSV"),
    day = structure(19000, format.sas = "DAY"),
    weekdate = structure(19000, format.sas = "WEEKDATE"),
    monyy = structure(19000, format.sas = "MONYY7"),
    qtr = structure(19000, format.sas = "QTR2"),
    year = structure(19000, format.sas = "YEAR")
  )

  path <- withr::local_tempfile(fileext = ".sas7bdat")
  write_sas(df, path)
  out <- read_sas(path)

  expect_type(out$custom, "double")
  expect_s3_class(out$day, "Date")
  expect_s3_class(out$weekdate, "Date")
  expect_s3_class(out$monyy, "Date")
  expect_s3_class(out$qtr, "Date")
  expect_s3_class(out$year, "Date")
})

test_that("can write/read compressed files", {
  df <- tibble(x = rep(strrep("a", 200), 1000), y = rep(0, 1000))
  path_none <- withr::local_tempfile(fileext = ".sas7bdat")
  write_sas(df, path_none)

  for (compress in c("char", "binary")) {
    path <- withr::local_tempfile(fileext = ".sas7bdat")
    write_sas(df, path, compress = compress)
    # check that compression was actually turned on
    expect_lt(file.size(path), file.size(path_none))
    expect_equal(zap_meta(read_sas(path)), df)
  }
})

test_that("write_xpt() roundtrips metadata", {
  created <- as.POSIXct("2020-01-01 10:00:00", tz = "UTC")
  df <- tibble(x = 1, y = "abc")
  meta(df$x) <- meta_var_sas(format = "DATE9", informat = "DATE9", width = 8)
  meta(df$y) <- meta_var_sas(format = "$CHAR10", width = 10)
  meta(df) <- meta_df_sas(
    created = created,
    table_name = "FOO",
    xpt_version = 5
  )

  out <- roundtrip_file(df, "xpt")
  # ReadStat reports formats with a width but no decimals with a trailing "."
  expect_equal(
    meta(out$x),
    meta_var_sas(format = "DATE9.", informat = "DATE9.", width = 8)
  )
  expect_equal(meta(out$y), meta_var_sas(format = "$CHAR10.", width = 10))
  expect_equal(meta(out)@created, created)
  expect_equal(meta(out)@table_name, "FOO")
  expect_equal(meta(out)@xpt_version, 5L)

  out <- roundtrip_file(df, "xpt", version = 8, name = "BAR")
  expect_equal(meta(out)@table_name, "BAR")
  expect_equal(meta(out)@xpt_version, 8L)
})

test_that("sas7bdat metadata carries over to xpt", {
  df <- read_sas(system.file("examples", "iris.sas7bdat", package = "haven"))
  out <- roundtrip_file(df, "xpt")

  num <- meta_var_sas(format = "BEST12.", informat = "BEST32.", width = 8)
  for (var in c("Sepal_Length", "Sepal_Width", "Petal_Length", "Petal_Width")) {
    expect_equal(meta(out[[var]]), num)
  }
  expect_equal(
    meta(out$Species),
    meta_var_sas(format = "$6.", informat = "$6.", width = 6)
  )
  expect_equal(meta(out)@table_name, meta(df)@table_name)
  expect_equal(meta(out)@created, meta(df)@created)
})

test_that("user width warns appropriately when data is wider than value", {
  df <- tibble(
    a = c("a", NA_character_),
    b = c("b", "NA"),
  )
  attr(df$a, "width") <- 1
  attr(df$b, "width") <- 1

  path <- withr::local_tempfile()
  expect_snapshot(write_xpt(df, path))
})

# File metadata -----------------------------------------------------------

test_that("read_sas attaches file timestamps", {
  out <- read_sas(test_path("sas/hadley.sas7bdat"))

  expect_equal(
    meta(out)@created,
    as.POSIXct("2015-02-09 20:55:12", tz = "UTC")
  )
  expect_equal(
    meta(out)@modified,
    as.POSIXct("2015-02-09 20:55:12", tz = "UTC")
  )
})

test_that("read_sas captures metadata", {
  out <- read_sas(test_path("sas/hadley.sas7bdat"))

  expect_equal(meta(out)@table_name, "HADLEY")
  expect_null(meta(out)@xpt_version)
  expect_equal(
    meta(out$workshop),
    meta_var_sas(format = "WORKSHOP.", width = 8)
  )
  expect_null(attr(out$workshop, "format.sas"))
})

test_that("read_xpt captures table name and version", {
  path <- withr::local_tempfile(fileext = ".xpt")

  write_xpt(tibble(x = 1, y = "abc"), path, version = 5, name = "FOO")
  out <- read_xpt(path)
  expect_equal(meta(out)@table_name, "FOO")
  expect_equal(meta(out)@xpt_version, 5L)
  expect_equal(meta(out$y)@width, 3L)

  write_xpt(tibble(x = 1), path, version = 8)
  expect_equal(meta(read_xpt(path))@xpt_version, 8L)
})

test_that("read_xpt attaches file timestamps", {
  df <- tibble(x = 1:3)
  before <- Sys.time()

  path <- withr::local_tempfile(fileext = ".xpt")
  write_xpt(df, path)
  out <- read_xpt(path)

  created <- meta(out)@created
  modified <- meta(out)@modified
  expect_s3_class(created, "POSIXct")
  expect_s3_class(modified, "POSIXct")
  expect_true(created >= before - 60 && created <= Sys.time() + 60)
  expect_true(modified >= before - 60 && modified <= Sys.time() + 60)
})

test_that("read_sas checks its inputs", {
  path <- test_path("sas/hadley.sas7bdat")
  expect_snapshot(error = TRUE, {
    read_sas(path, encoding = 1)
    read_sas(path, skip = -1)
  })
})

test_that("write_sas checks its inputs", {
  path <- withr::local_tempfile(fileext = ".sas7bdat")
  expect_snapshot(error = TRUE, {
    write_sas(mtcars, path, compress = "zip")
    write_sas(1, path)
  })
})

test_that("write_xpt checks its inputs", {
  path <- tempfile(fileext = ".xpt")
  expect_snapshot(error = TRUE, {
    write_xpt(mtcars, path, version = 8.5)
    write_xpt(mtcars, path, name = 1)
    write_xpt(mtcars, path, label = 1)
    write_xpt(mtcars, path, adjust_tz = "yes")
    write_xpt(1, path)
  })
})
