# read_stata --------------------------------------------------------------

test_that("stata data types read into expected types (#45)", {
  df <- read_stata(test_path("stata/types.dta"))
  types <- vapply(df, typeof, character(1))

  expect_equal(
    types,
    c(
      vfloat = "double",
      vdouble = "double",
      vlong = "double",
      vint = "double",
      vbyte = "double",
      vstr = "character",
      vdate = "double",
      vdatetime = "double"
    )
  )
})

test_that("Stata %td (date) and %tc (datetime) read into expected classes", {
  df <- read_stata(test_path("stata/types.dta"))

  expect_s3_class(df$vdate, "Date")
  expect_s3_class(df$vdatetime, "POSIXct")
})


test_that("Old %d format read into Date class", {
  df <- zap_meta(read_stata(test_path("stata/datetime-d.dta")))
  expect_equal(df$date, as.Date("2015-11-02"))
})


test_that("tagged double missings are read correctly", {
  x <- read_dta(test_path("stata/tagged-na-double.dta"))$x
  expect_equal(na_tag(x), c(rep(NA, 5), "a", "h", "z"))

  labels <- attr(x, "labels")
  expect_equal(na_tag(labels), c("a", "z"))
})

test_that("tagged integer missings are read correctly", {
  x <- read_dta(test_path("stata/tagged-na-int.dta"))$x
  expect_equal(na_tag(x), c(rep(NA, 5), "a", "h", "z"))

  labels <- attr(x, "labels")
  expect_equal(na_tag(labels), c("a", "z"))
})

test_that("file label and notes stored as attributes", {
  df <- read_dta(test_path("stata/notes.dta"))

  expect_equal(attr(df, "label"), "This is a test dataset.")
  expect_length(meta(df)@notes, 1)
})

test_that("only selected columns are read", {
  out <- read_dta(test_path("stata/notes.dta"), col_select = "id")
  expect_named(out, "id")
})

test_that("using skip returns correct number of rows", {
  rows_after_skipping <- function(n) {
    nrow(read_dta(test_path("stata/notes.dta"), skip = n))
  }

  n <- rows_after_skipping(0)

  expect_equal(rows_after_skipping(1), n - 1)
  expect_equal(rows_after_skipping(n - 1), 1)
  expect_equal(rows_after_skipping(n + 0), 0)
  expect_equal(rows_after_skipping(n + 1), 0)
})

test_that("can limit the number of rows to read", {
  rows_with_limit <- function(n) {
    nrow(read_dta(test_path("stata/notes.dta"), n_max = n))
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

test_that("n_max = 0 returns correctly typed empty columns with metadata", {
  full <- read_dta(test_path("stata/notes.dta"))
  empty <- read_dta(test_path("stata/notes.dta"), n_max = 0)

  expect_equal(nrow(empty), 0)
  expect_equal(lapply(empty, class), lapply(full, class))
  expect_equal(lapply(empty, attr, "label"), lapply(full, attr, "label"))
  expect_equal(attr(empty, "haven_meta"), attr(full, "haven_meta"))
})

# write_dta ---------------------------------------------------------------

test_that("can roundtrip basic types", {
  x <- runif(10)
  expect_equal(roundtrip_var(x, "dta"), x)
  expect_equal(roundtrip_var(1:10, "dta"), 1:10)
  expect_equal(roundtrip_var(c(TRUE, FALSE), "dta"), c(1, 0))
  expect_equal(roundtrip_var(letters, "dta"), letters)
})

test_that("can roundtrip missing values (as much as possible)", {
  expect_equal(roundtrip_var(NA, "dta"), NA_integer_)
  expect_equal(roundtrip_var(NA_real_, "dta"), NA_real_)
  expect_equal(roundtrip_var(NA_integer_, "dta"), NA_integer_)
  expect_equal(roundtrip_var(NA_character_, "dta"), "")
})

test_that("can roundtrip date times", {
  x1 <- c(as.Date("2010-01-01"), NA)
  expect_equal(roundtrip_var(x1, "dta"), x1)

  # converted to same time in UTC
  x2 <- as.POSIXct("2010-01-01 09:00", tz = "Pacific/Auckland")
  expect_equal(
    roundtrip_var(x2, "dta"),
    as.POSIXct("2010-01-01 09:00", tz = "UTC")
  )

  x2_utc <- x2
  attr(x2_utc, "tzone") <- "UTC"
  expect_equal(
    roundtrip_var(x2, "sav", adjust_tz = FALSE),
    x2_utc
  )

  attr(x2, "label") <- "abc"
  expect_equal(attr(roundtrip_var(x2, "dta"), "label"), "abc")
})

test_that("can roundtrip tagged NAs", {
  x <- c(1, 2, tagged_na("a", "b"), NA)
  expect_equal(roundtrip_var(x, "dta"), x)

  tags <- tagged_na("a", "b")
  y <- labelled(
    c(1, 2, 1, tags[1], tags[2]),
    c("ABC" = tags[1], "DEF" = tags[2])
  )
  expect_equal(roundtrip_var(y, "dta"), y)
})

test_that("numeric columns use smallest storage type (#651)", {
  expect_equal(dta_width(c(-127, 100, NA)), 1)
  expect_equal(dta_width(c(TRUE, NA)), 1)
  expect_equal(dta_width(101L), 2)
  expect_equal(dta_width(-32767), 2)
  expect_equal(dta_width(32741), 4)
  expect_equal(dta_width(2147483621), 8)
  expect_equal(dta_width(1.5), 8)

  # uses Stata's date offset
  expect_equal(dta_width(as.Date("1960-01-02")), 1)
  expect_equal(dta_width(as.Date("1970-01-01")), 2)
  expect_equal(dta_width(as.POSIXct("1960-01-01", tz = "UTC")), 8)
})

test_that("can roundtrip values at storage type boundaries", {
  x <- c(-127, 100, 101, -32767, 32740, 32741, 2147483620, 2147483621)
  expect_equal(roundtrip_var(x, "dta"), x)
  expect_equal(roundtrip_var(.Machine$integer.max, "dta"), .Machine$integer.max)
})

test_that("infinity gets converted to NA", {
  expect_equal(roundtrip_var(c(Inf, 0, -Inf), "dta"), c(NA, 0, NA))
})

test_that("factors become labelleds", {
  f <- factor(c("a", "b"), levels = letters[1:3])
  rt <- roundtrip_var(f, "dta")

  expect_s3_class(rt, "haven_labelled")
  expect_equal(as.vector(rt), 1:2)
  expect_equal(attr(rt, "labels"), c(a = 1, b = 2, c = 3))
})

test_that("labels are preserved", {
  x <- 1:10
  attr(x, "label") <- "abc"

  expect_equal(attr(roundtrip_var(x, "dta"), "label"), "abc")
})

test_that("labelleds are round tripped", {
  int <- labelled(c(1L, 2L), c(a = 1L, b = 3L))
  num <- labelled(c(1, 2), c(a = 1, b = 3))
  chr <- labelled(c("a", "b"), c(a = "b", b = "a"))

  expect_equal(roundtrip_var(num, "dta"), num)
  # FIXME!
  # expect_equal(roundtrip_var(chr, "dta"), chr)
})

test_that("can write labelled with NULL labels", {
  int <- labelled(c(1L, 2L), NULL)
  num <- labelled(c(1, 2), NULL)
  chr <- labelled(c("a", "b"), NULL)

  expect_equal(roundtrip_var(int, "dta"), c(1L, 2L))
  expect_equal(roundtrip_var(num, "dta"), c(1L, 2L))
  expect_equal(roundtrip_var(chr, "dta"), c("a", "b"))
})

test_that("factors become labelleds", {
  f <- factor(c("a", "b"), levels = letters[1:3])
  rt <- roundtrip_var(f, "dta")

  expect_s3_class(rt, "haven_labelled")
  expect_equal(as.vector(rt), 1:2)
  expect_equal(attr(rt, "labels"), c(a = 1, b = 2, c = 3))
})

test_that("labels are converted to utf-8", {
  labels_utf8 <- c("\u00e9\u00e8", "\u00e0", "\u00ef")
  labels_latin1 <- iconv(labels_utf8, "utf-8", "latin1")

  v_utf8 <- labelled(3:1, setNames(1:3, labels_utf8))
  v_latin1 <- labelled(3:1, setNames(1:3, labels_latin1))

  expect_equal(names(attr(roundtrip_var(v_utf8, "dta"), "labels")), labels_utf8)
  expect_equal(
    names(attr(roundtrip_var(v_latin1, "dta"), "labels")),
    labels_utf8
  )
})

test_that("supports stata version 15", {
  df <- tibble(x = factor(letters), y = runif(26))

  path <- withr::local_tempfile()
  write_dta(df, path, version = 15)
  df2 <- zap_meta(read_dta(path))

  df2$x <- as_factor(df2$x)
  df2$y <- zap_meta(df2$y)
  expect_equal(df2, df)
})

test_that("write_dta() roundtrips metadata", {
  created <- as.POSIXct("2020-01-01 10:00:00", tz = "UTC")
  df <- tibble(aa = c(1, 2), bb = c(1, 2), cc = c(1.5, 2), dd = "x")
  meta(df$aa) <- meta_var_stata(format = "%8.0g", type = "byte")
  meta(df$bb) <- meta_var_stata(type = "int")
  meta(df$cc) <- meta_var_stata(type = "float")
  meta(df$dd) <- meta_var_stata(type = "strL")
  meta(df) <- meta_df_stata(
    created = created,
    notes = c("note 1", "note 2"),
    version = 13
  )

  out <- roundtrip_file(df, "dta")
  expect_equal(meta(out$aa)@format, "%8.0g")
  expect_equal(
    vapply(out, \(x) meta(x)@type, character(1)),
    c(aa = "byte", bb = "int", cc = "float", dd = "strL")
  )
  expect_equal(meta(out)@created, created)
  expect_equal(meta(out)@notes, c("note 1", "note 2"))
  expect_equal(meta(out)@version, 13L)

  out <- roundtrip_file(df, "dta", version = 14)
  expect_equal(meta(out)@version, 14L)
})

test_that("write_dta() roundtrips storage types from file", {
  df <- read_dta(test_path("stata/types.dta"))
  out <- roundtrip_file(df, "dta")

  expect_equal(lapply(out, meta), lapply(df, meta))
})

test_that("write_dta() ignores storage types that values don't fit", {
  df <- tibble(a = c(1, 1000), b = 1.5, c = 1 / 3, d = NA)
  meta(df$a) <- meta_var_stata(type = "byte")
  meta(df$b) <- meta_var_stata(type = "int")
  meta(df$c) <- meta_var_stata(type = "float")
  meta(df$d) <- meta_var_stata(type = "byte")

  out <- roundtrip_file(df, "dta")
  expect_equal(
    vapply(out, \(x) meta(x)@type, character(1)),
    c(a = "int", b = "double", c = "double", d = "byte")
  )
})

test_that("writers ignore column metadata from other vendors", {
  created <- as.POSIXct("2020-01-01 10:00:00", tz = "UTC")
  df <- tibble(x = 1)
  meta(df$x) <- meta_var_sas(format = "DATE9")
  meta(df) <- meta_df_sas(created = created, table_name = "FOO")

  out <- roundtrip_file(df, "dta")
  expect_equal(meta(out$x)@format, "%8.0g")
  expect_equal(meta(out)@created, created)
})

test_that("can roundtrip file labels", {
  df <- tibble(x = 1)
  expect_null(attr(roundtrip_dta(df), "label"))
  expect_equal(attr(roundtrip_dta(df, label = "abcd"), "label"), "abcd")

  attr(df, "label") <- "abc"
  expect_equal(attr(roundtrip_dta(df), "label"), "abc")
  expect_equal(attr(roundtrip_dta(df, label = "abcd"), "label"), "abcd")
  expect_null(attr(roundtrip_dta(df, label = NULL), "label"))
})

test_that("invalid files generate informative errors", {
  expect_snapshot(error = TRUE, {
    long <- paste(rep("a", 100), collapse = "")
    write_dta(data.frame(x = 1), tempfile(), label = long)

    df <- data.frame(1)
    names(df) <- "x y"
    write_dta(df, tempfile(), version = 13)

    names(df) <- long
    write_dta(df, tempfile(), version = 13)
    write_dta(df, tempfile(), version = 14)
  })
})

test_that("can only write non-ASCII text in version 14 and later", {
  vec <- tibble(
    string = "h\u00e9llo",
    level = factor("na\u00efve"),
    var_label = structure(1, label = "Prix (\u20ac)"),
    value_label = labelled(1, c("\u00e9t\u00e9" = 1)),
    format = 1,
    ignored = structure(1, labels = c("\u00e9t\u00e9" = 1))
  )
  meta(vec$format) <- meta_var_stata(format = "%tdDD\u00e9MM")
  notes <- tibble(x = 1)
  meta(notes) <- meta_df_stata(notes = "caf\u00e9")

  path <- withr::local_tempfile(lines = "untouched")
  expect_snapshot(error = TRUE, {
    write_dta(vec, path, version = 13)
    write_dta(data.frame(x = 1), path, version = 13, label = "caf\u00e9")
    write_dta(notes, path, version = 13)
  })
  expect_equal(readLines(path), "untouched")

  out <- roundtrip_file(vec, "dta", version = 14)
  expect_equal(zap_meta(out$string), vec$string)

  ascii <- tibble(x = c("a", NA))
  out <- roundtrip_file(ascii, "dta", version = 13)
  expect_equal(zap_meta(out$x), c("a", ""))

  unmarked <- rawToChar(as.raw(c(0xc3, 0xa9)))
  expect_equal(Encoding(unmarked), "unknown")
  expect_equal(has_non_ascii_(unmarked), TRUE)
  expect_equal(has_non_ascii_(c("a", "", NA)), FALSE)
})

test_that("can write single character variable names in older versions", {
  path <- withr::local_tempfile()
  write_dta(data.frame(x = 1), path, version = 13)
  expect_named(read_dta(path), "x")
})

test_that("progress bar is closed when parsing fails", {
  skip_on_cran()
  local_options(
    cli.progress_show_after = 0,
    cli.progress_handlers_only = "logger"
  )
  path <- withr::local_tempfile(fileext = ".dta")
  write_dta(mtcars, path)
  bytes <- readBin(path, "raw", file.size(path))
  writeBin(bytes[seq_len(length(bytes) - 100)], path)

  out <- capture.output(
    . <- try(read_dta(path, progress = TRUE), silent = TRUE)
  )
  expect_match(out, "terminated", fixed = TRUE, all = FALSE)
})

test_that("can't write non-integer labels (#401)", {
  expect_snapshot(error = TRUE, {
    df <- data.frame(x = labelled(c(1, 2.5, 3), c("b" = 1.5)))
    write_dta(df, tempfile())
  })
})

test_that("can't write labels outside Stata's integer range (#739)", {
  df <- data.frame(x = labelled(c(1, 2), c(a = 9999999999)))
  expect_snapshot(write_dta(df, tempfile()), error = TRUE)

  df <- data.frame(x = labelled(c(1, 2), c(a = 2147483621)))
  expect_snapshot(write_dta(df, tempfile()), error = TRUE)
})

test_that("can write labels at the limits of Stata's integer range", {
  labels <- c(a = -2147483647, b = 2147483620, c = tagged_na("a"))
  df <- data.frame(x = labelled(c(1, 2), labels))
  path <- withr::local_tempfile()
  write_dta(df, path)
  expect_equal(attr(read_dta(path)$x, "labels"), labels)
})

test_that("can roundtrip long strings (strL)", {
  long_string <- function(n, m) {
    do.call("paste0", replicate(m, sample(LETTERS, n, TRUE), simplify = FALSE))
  }

  x <- long_string(10, 400)
  expect_equal(roundtrip_var(x, "dta"), x)
  x <- long_string(10, 1000)
  expect_equal(roundtrip_var(x, "dta"), x)
  x <- long_string(10, 3000)
  expect_equal(roundtrip_var(x, "dta"), x)
})

test_that("missing values in strL are written as empty strings (#760)", {
  x <- c("a", NA, strrep("a", 2046))
  expect_equal(roundtrip_var(x, "dta"), c("a", "", strrep("a", 2046)))
})


test_that("invisibly returns original data unaltered", {
  df <- tibble(
    x = 1:5,
    dt = seq(
      as.POSIXct("2022-01-01 12:00:00", tz = "America/Chicago"),
      by = "days",
      length.out = 5
    )
  )

  path <- withr::local_tempfile()
  df_returned <- write_dta(df, path)

  expect_identical(df, df_returned)
})

# File metadata -----------------------------------------------------------

test_that("read_dta captures storage types", {
  out <- read_dta(test_path("stata/types.dta"))
  types <- vapply(out, \(x) meta(x)@type %||% NA_character_, character(1))

  expect_equal(
    unname(types),
    c("float", "double", "long", "int", "byte", NA, "long", "double")
  )
  expect_null(attr(out$vfloat, "format.stata"))

  path <- withr::local_tempfile(fileext = ".dta")
  write_dta(tibble(x = c("a", strrep("a", 3000))), path)
  expect_equal(meta(read_dta(path)$x)@type, "strL")
})

test_that("read_dta captures file version", {
  expect_equal(meta(read_dta(test_path("stata/types.dta")))@version, 13L)

  path <- withr::local_tempfile(fileext = ".dta")
  write_dta(tibble(xx = 1), path, version = 8)
  expect_equal(meta(read_dta(path))@version, 8L)
})

test_that("read_dta attaches file timestamps", {
  df <- tibble(x = 1:3)
  before <- Sys.time()

  path <- withr::local_tempfile(fileext = ".dta")
  write_dta(df, path)
  out <- read_dta(path)

  created <- meta(out)@created
  modified <- meta(out)@modified
  expect_s3_class(created, "POSIXct")
  expect_s3_class(modified, "POSIXct")
  # dta files only store timestamps with minute resolution
  expect_true(created >= before - 60 && created <= Sys.time() + 60)
  expect_true(modified >= before - 60 && modified <= Sys.time() + 60)
})

test_that("read_dta checks its inputs", {
  path <- test_path("stata/notes.dta")
  expect_snapshot(error = TRUE, {
    read_dta(path, encoding = 1)
    read_dta(path, skip = -1)
  })
})

test_that("write_dta checks its inputs", {
  path <- tempfile(fileext = ".dta")
  expect_snapshot(error = TRUE, {
    write_dta(1, path)
    write_dta(mtcars, path, version = 14.5)
    write_dta(mtcars, path, label = 1)
    write_dta(mtcars, path, strl_threshold = -1)
    write_dta(mtcars, path, strl_threshold = 2046)
    write_dta(mtcars, path, adjust_tz = "yes")
  })
})
