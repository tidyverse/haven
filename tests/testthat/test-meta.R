test_that("properties default to NULL", {
  x <- meta_var_spss()
  expect_null(x@format)
  expect_null(x@display_width)
  expect_null(x@measure)

  expect_null(meta_df_stata()@created)
})

test_that("abstract classes can't be constructed", {
  expect_error(meta_var(), "abstract")
  expect_error(meta_df(), "abstract")
})

test_that("integer properties accept whole doubles", {
  expect_identical(meta_var_sas(width = 8)@width, 8L)
  expect_identical(meta_df_sas(xpt_version = 5)@xpt_version, 5L)
})

test_that("metadata prints nicely", {
  df <- read_sas(system.file("examples", "iris.sas7bdat", package = "haven"))
  expect_snapshot(meta(df))
  expect_snapshot(meta(df$Species))
})

test_that("properties are validated", {
  expect_snapshot(error = TRUE, {
    meta_var_sas(format = c("a", "b"))
    meta_var_sas(width = 0)
    meta_var_sas(width = 1.5)
    meta_var_spss(measure = "interval")
    meta_var_spss(alignment = "middle")
    meta_var_stata(type = "str10")
    meta_df_sas(xpt_version = 6)
    meta_df_stata(version = 16)
    meta_df_spss(notes = NA_character_)
    meta_df_spss(created = Sys.time() + 1:2)
  })
})

test_that("meta() returns NULL when there's no metadata", {
  expect_null(meta(1:3))
  expect_null(meta(data.frame(x = 1)))
})

test_that("meta() with vendor returns empty object when absent", {
  expect_equal(meta(1:3, "sas"), meta_var_sas())
  expect_equal(meta(data.frame(x = 1), "stata"), meta_df_stata())
})

test_that("meta<- sets and removes metadata", {
  x <- 1:3
  meta(x) <- meta_var_sas(format = "DATE9.")
  expect_equal(meta(x), meta_var_sas(format = "DATE9."))

  meta(x) <- NULL
  expect_null(attr(x, "haven_meta"))
})

test_that("can modify a single property", {
  x <- 1:3
  meta(x, "sas")@informat <- "DATE9."
  expect_equal(meta(x), meta_var_sas(informat = "DATE9."))

  df <- data.frame(x = 1)
  meta(df, "spss")@notes <- "a note"
  expect_equal(meta(df), meta_df_spss(notes = "a note"))
})

test_that("meta() and meta<- check vendor and type", {
  x <- 1:3
  meta(x) <- meta_var_sas()
  df <- data.frame(x = 1)

  expect_snapshot(error = TRUE, {
    meta(x, "spss")
    meta(x, "spps")
    meta(x, "stata") <- meta_var_sas()
    meta(x) <- meta_df_sas()
    meta(df) <- meta_var_sas()
    meta(x) <- list()
  })
})

test_that("readers create objects identical to validated objects", {
  reconstruct <- function(x) inject(S7::S7_class(x)(!!!S7::props(x)))
  df <- read_sav(test_path("spss/labelled-str.sav"))

  expect_identical(meta(df), reconstruct(meta(df)))
  expect_identical(meta(df[[1]]), reconstruct(meta(df[[1]])))
})

test_that("legacy column attributes are used as fallback", {
  x <- structure(1, format.sas = "DATE9.", width = 8)
  expect_equal(meta(x), meta_var_sas(format = "DATE9.", width = 8))

  x <- structure(1, format.spss = "F8.2", display_width = 10)
  expect_equal(meta(x), meta_var_spss(format = "F8.2", display_width = 10))

  x <- structure(1, display_width = 10)
  expect_equal(meta(x), meta_var_spss(display_width = 10))

  x <- structure(1, format.stata = "%9.0g")
  expect_equal(meta(x), meta_var_stata(format = "%9.0g"))
})

test_that("legacy width needs vendor from argument", {
  x <- structure(1, width = 8)
  expect_null(meta(x))
  expect_equal(meta(x, "sas"), meta_var_sas(width = 8))
})

test_that("legacy data frame attributes use vendor from columns", {
  time <- as.POSIXct("2020-01-01", tz = "UTC")
  df <- structure(
    data.frame(x = structure(1, format.stata = "%9.0g")),
    notes = "a note",
    creation_timestamp = time
  )
  expect_equal(meta(df), meta_df_stata(created = time, notes = "a note"))

  df <- data.frame(x = structure(1, format.sas = "DATE9."))
  expect_equal(meta(df), meta_df_sas())

  df <- structure(data.frame(x = 1), creation_timestamp = time)
  expect_null(meta(df))
  expect_equal(meta(df, "sas"), meta_df_sas(created = time))
})

test_that("legacy vendor mismatch is an error", {
  x <- structure(1, format.sas = "DATE9.")
  expect_snapshot(meta(x, "stata"), error = TRUE)
})

test_that("meta<- strips stale legacy attributes", {
  x <- structure(1, format.sas = "DATE9.", width = 8)
  meta(x) <- meta_var_sas(format = "DATE10.")
  expect_null(attr(x, "format.sas"))
  expect_null(attr(x, "width"))
  expect_equal(meta(x), meta_var_sas(format = "DATE10."))
})

test_that("meta(x) <- NULL removes all metadata", {
  time <- as.POSIXct("2020-01-01", tz = "UTC")
  df <- structure(
    data.frame(x = 1),
    notes = "a note",
    creation_timestamp = time
  )
  meta(df) <- NULL
  expect_null(meta(df))

  x <- structure(1, format.stata = "%9.0g")
  meta(x) <- NULL
  expect_null(meta(x))
})

test_that("meta<- strips legacy attributes for all vendors", {
  x <- structure(1, format.sas = "DATE9.", format.stata = "%9.0g")
  meta(x) <- meta_var_stata()
  expect_null(attr(x, "format.stata"))
  expect_null(attr(x, "format.sas"))

  df <- structure(
    data.frame(x = 1),
    notes = "a note",
    creation_timestamp = as.POSIXct("2020-01-01", tz = "UTC")
  )
  meta(df) <- meta_df_sas()
  expect_null(attr(df, "notes"))
  expect_null(attr(df, "creation_timestamp"))
})

test_that("haven_meta takes precedence over legacy attributes", {
  x <- structure(1, format.sas = "DATE9.")
  meta(x) <- meta_var_sas(format = "DATE10.")
  expect_equal(meta(x)@format, "DATE10.")
})

# SOURCE_DATE_EPOCH --------------------------------------------------------

test_that("SOURCE_DATE_EPOCH sets the file timestamp, in UTC", {
  withr::local_envvar(
    SOURCE_DATE_EPOCH = "1600000020",
    TZ = "America/New_York"
  )
  df <- data.frame(x = 1)
  path <- withr::local_tempfile()

  # Check the file directly because these formats are read as local time
  expect_written <- function(timestamp) {
    contents <- readBin(path, "raw", file.size(path))
    expect_length(grepRaw(timestamp, contents, fixed = TRUE), 1)
  }
  write_sav(df, path)
  expect_written("13 Sep 2012:27:00")
  write_dta(df, path)
  expect_written("13 Sep 2020 12:27")
  write_xpt(df, path, name = "x")
  expect_written("13SEP20:12:27:00")

  expect_equal(
    meta(roundtrip_file(df, "sas"))@created,
    as.POSIXct("2020-09-13 12:27:00", tz = "UTC")
  )
})

test_that("SOURCE_DATE_EPOCH makes output reproducible", {
  withr::local_envvar(SOURCE_DATE_EPOCH = "1600000020")
  df <- data.frame(x = c(1.5, NA), y = c("a", "b"))

  written <- function(write) {
    path <- withr::local_tempfile()
    write(df, path)
    readBin(path, "raw", file.size(path))
  }
  write_xpt_x <- function(x, path) write_xpt(x, path, name = "x")

  expect_identical(written(write_sav), written(write_sav))
  expect_identical(written(write_dta), written(write_dta))
  expect_identical(written(write_sas), written(write_sas))
  expect_identical(written(write_xpt_x), written(write_xpt_x))
})

test_that("SOURCE_DATE_EPOCH doesn't change the session time zone", {
  withr::local_envvar(SOURCE_DATE_EPOCH = "1600000020")
  path <- withr::local_tempfile()

  withr::local_envvar(TZ = "America/New_York")
  write_sav(data.frame(x = 1), path)
  expect_equal(Sys.getenv("TZ"), "America/New_York")

  # An R error, rather than a C++ exception
  bytes <- "\xff"
  Encoding(bytes) <- "bytes"
  expect_s3_class(
    try(write_sav(data.frame(x = bytes), path), silent = TRUE),
    "try-error"
  )
  expect_equal(Sys.getenv("TZ"), "America/New_York")

  withr::local_envvar(TZ = NA)
  write_sav(data.frame(x = 1), path)
  expect_equal(Sys.getenv("TZ", NA), NA_character_)
})

test_that("created metadata takes precedence over SOURCE_DATE_EPOCH", {
  # Not UTC, to check that existing metadata is still written in local time
  withr::local_envvar(
    SOURCE_DATE_EPOCH = "1600000020",
    TZ = "America/New_York"
  )
  created <- as.POSIXct("2020-01-01 10:00:00", tz = "UTC")
  df <- data.frame(x = 1)

  meta(df) <- meta_df_spss(created = created)
  expect_equal(meta(roundtrip_file(df, "sav"))@created, created)

  created_int <- created
  storage.mode(created_int) <- "integer"
  meta(df) <- meta_df_spss(created = created_int)
  expect_equal(meta(roundtrip_file(df, "sav"))@created, created)
})

test_that("invalid legacy creation timestamps are ignored", {
  withr::local_envvar(SOURCE_DATE_EPOCH = "1600000020", TZ = "UTC")
  expected <- as.POSIXct("2020-09-13 12:27:00", tz = "UTC")

  df <- structure(data.frame(x = 1), creation_timestamp = integer())
  expect_equal(meta(roundtrip_file(df, "sav"))@created, expected)
  df <- structure(data.frame(x = 1), creation_timestamp = double())
  expect_equal(meta(roundtrip_file(df, "sav"))@created, expected)
  df <- structure(data.frame(x = 1), creation_timestamp = list(1))
  expect_equal(meta(roundtrip_file(df, "sav"))@created, expected)
})

test_that("empty SOURCE_DATE_EPOCH is ignored", {
  withr::local_envvar(SOURCE_DATE_EPOCH = "")
  expect_null(source_date_epoch())
})

test_that("invalid SOURCE_DATE_EPOCH errors without creating a file", {
  path <- withr::local_tempfile()

  withr::local_envvar(SOURCE_DATE_EPOCH = "-1")
  expect_snapshot(write_sav(data.frame(x = 1), path), error = TRUE)
  withr::local_envvar(SOURCE_DATE_EPOCH = "253402300800")
  expect_snapshot(write_sav(data.frame(x = 1), path), error = TRUE)

  expect_equal(file.exists(path), FALSE)
})
