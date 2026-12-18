# read_spss ---------------------------------------------------------------

test_that("variable label stored as attributes", {
  df <- read_spss(test_path("spss/variable-label.sav"))
  expect_equal(attr(df$sex, "label"), "Gender")
})

test_that("value labels stored as labelled class", {
  num <- zap_meta(read_spss(test_path("spss/labelled-num.sav")))
  str <- zap_meta(read_spss(test_path("spss/labelled-str.sav")))

  expect_equal(num[[1]], labelled(1, c("This is one" = 1)))
  expect_equal(str[[1]], labelled(c("M", "F"), c(Female = "F", Male = "M")))
})

test_that("value labels read in as same type as vector", {
  df <- read_spss(test_path("spss/variable-label.sav"))
  num <- read_spss(test_path("spss/labelled-num.sav"))
  str <- read_spss(test_path("spss/labelled-str.sav"))

  expect_equal(typeof(df$sex), typeof(attr(df$sex, "labels")))
  expect_equal(typeof(num[[1]]), typeof(attr(num[[1]], "labels")))
  expect_equal(typeof(str[[1]]), typeof(attr(str[[1]], "labels")))
})

test_that("non-ASCII labels converted to utf-8", {
  x <- read_spss(test_path("spss/umlauts.sav"))[[1]]

  expect_equal(attr(x, "label"), "This is an \u00e4-umlaut")
  expect_equal(names(attr(x, "labels"))[1], "the \u00e4 umlaut")
})

test_that("meta records the encoding used to read the file (#796)", {
  path <- test_path("spss/umlauts.sav")
  expect_equal(meta(read_sav(path))@encoding, "UTF-8")
  expect_equal(meta(read_sav(path, encoding = "latin1"))@encoding, "latin1")
})

test_that("datetime variables converted to the correct class", {
  df <- read_spss(test_path("spss/datetime.sav"))
  expect_true(inherits(df$date, "Date"))
  expect_true(inherits(df$date.posix, "POSIXct"))
  expect_true(inherits(df$time, "hms"))
})

test_that("datetime values correctly imported (offset)", {
  df <- read_spss(test_path("spss/datetime.sav"))
  expect_equal(df$date[1], as.Date("2014-09-22d"))
  expect_equal(df$date.posix[2], as.POSIXct("2014-09-23 15:59:20", tz = "UTC"))
  expect_equal(as.integer(df$time[1]), 43870)
})

test_that("formats roundtrip", {
  df <- tibble::tibble(
    a = structure(c(1, 1, 2), format.spss = "F1.0"),
    b = structure(4:6, format.spss = "F2.1"),
    c = structure(7:9, format.spss = "N2"),
    d = structure(c("Text", "Text", ""), format.spss = "A100")
  )

  tmp <- withr::local_tempfile()

  write_sav(df, tmp)
  df2 <- read_sav(tmp)

  expect_equal(
    lapply(df2, \(x) meta(x)@format),
    # ReadStat now sets the string format width to match the stored width
    list(a = "F1.0", b = "F2.1", c = "N2", d = "A4")
  )
})

test_that("widths roundtrip", {
  df <- tibble::tibble(
    a = structure(c(1, 1, 2), display_width = 10),
    b = structure(4:6, display_width = 11),
    c = structure(7:9, display_width = 12),
    d = structure(c("Text", "Text", ""), display_width = 10)
  )

  tmp <- withr::local_tempfile()

  write_sav(df, tmp)
  df2 <- read_sav(tmp)

  expect_equal(
    lapply(df2, \(x) meta(x)@display_width),
    list(a = 10L, b = 11L, c = 12L, d = 10L)
  )
})

test_that("write_sav() roundtrips metadata", {
  created <- as.POSIXct("2020-01-01 10:00:00", tz = "UTC")
  df <- tibble::tibble(x = c(1, 2), y = c("a", "b"))
  meta(df$x) <- meta_var_spss(
    format = "F8.2",
    display_width = 12,
    measure = "ordinal",
    alignment = "center"
  )
  meta(df$y) <- meta_var_spss(
    format = "A20",
    width = 20,
    display_width = 15,
    measure = "nominal",
    alignment = "left"
  )
  meta(df) <- meta_df_spss(created = created, notes = c("note 1", "note 2"))

  out <- roundtrip_file(df, "sav")
  expect_equal(meta(out$x), meta(df$x))
  expect_equal(meta(out$y), meta(df$y))
  expect_equal(meta(out)@created, created)
  expect_equal(meta(out)@notes, c("note 1", "note 2"))
})

test_that("long string ghost names don't collide with real variables", {
  df <- tibble::tibble(
    Q2 = paste(rep("a", 800), collapse = ""),
    Q23 = paste(rep("b", 300), collapse = "")
  )

  df2 <- roundtrip_sav(df)

  expect_named(df2, c("Q2", "Q23"))
  expect_equal(df2$Q2, df$Q2)
  expect_equal(df2$Q23, df$Q23)
})

test_that("only selected columns are read", {
  out <- read_spss(test_path("spss/datetime.sav"), col_select = "date")
  expect_named(out, "date")
})

# Row skipping/limiting --------------------------------------------------------

test_that("using skip returns correct number of rows", {
  rows_after_skipping <- function(n) {
    nrow(read_spss(test_path("spss/datetime.sav"), skip = n))
  }

  n <- rows_after_skipping(0)

  expect_equal(rows_after_skipping(1), n - 1)
  expect_equal(rows_after_skipping(n - 1), 1)
  expect_equal(rows_after_skipping(n + 0), 0)
  expect_equal(rows_after_skipping(n + 1), 0)
})

test_that("can limit the number of rows to read", {
  rows_with_limit <- function(n) {
    nrow(read_spss(test_path("spss/datetime.sav"), n_max = n))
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
  full <- read_spss(test_path("spss/datetime.sav"))
  empty <- read_spss(test_path("spss/datetime.sav"), n_max = 0)

  expect_equal(nrow(empty), 0)
  expect_equal(lapply(empty, class), lapply(full, class))
  expect_equal(lapply(empty, attr, "label"), lapply(full, attr, "label"))
  expect_equal(attr(empty, "haven_meta"), attr(full, "haven_meta"))
})

test_that("n_max = 0 returns correctly typed empty columns with metadata (por)", {
  full <- read_por(test_path("spss/sample.por"))
  empty <- read_por(test_path("spss/sample.por"), n_max = 0)

  expect_equal(nrow(empty), 0)
  expect_equal(lapply(empty, class), lapply(full, class))
  expect_equal(lapply(empty, attr, "label"), lapply(full, attr, "label"))
  expect_equal(attr(empty, "haven_meta"), attr(full, "haven_meta"))
})

# User-defined missings ---------------------------------------------------

test_that("user-defined missing values read as missing by default", {
  num <- read_spss(test_path("spss/labelled-num-na.sav"))[[1]]
  expect_equal(vec_data(num)[[2]], NA_real_)
})

test_that("user-defined missing values can be preserved", {
  num <- read_spss(test_path("spss/labelled-num-na.sav"), user_na = TRUE)[[1]]

  expect_s3_class(num, "haven_labelled_spss")
  expect_equal(vec_data(num)[[2]], 9)

  expect_equal(attr(num, "na_values"), 9)
  expect_equal(attr(num, "na_range"), NULL)

  num
})

test_that("system missings read as NA", {
  df <- tibble::tibble(x = c(1, NA))
  out <- roundtrip_sav(df)

  expect_identical(df$x, c(1, NA))
})


# read_por ----------------------------------------------------------------

# sample.por from https://github.com/Roche/pyreadstat/blob/master/test_data/basic/sample.por

test_that("read_por reads data and labels", {
  df <- read_por(test_path("spss/sample.por"))

  expect_equal(dim(df), c(5, 7))
  expect_equal(attr(df$MYCHAR, "label"), "character")
  expect_equal(attr(df$MYLABL, "labels"), c(Male = 1, Female = 2))
  expect_s3_class(df$MYDATE, "Date")
  expect_s3_class(df$DTIME, "POSIXct")
  expect_s3_class(df$MYTIME, "hms")
})

test_that("read_por captures variable metadata", {
  df <- read_por(test_path("spss/sample.por"))

  expect_equal(
    meta(df$MYCHAR),
    meta_var_spss(format = "A1", display_width = 1, width = 1)
  )
  expect_equal(
    meta(df$MYNUM),
    meta_var_spss(format = "F8.2", display_width = 8)
  )
})

test_that("read_por captures file metadata", {
  df <- read_por(test_path("spss/sample.por"))

  meta <- meta(df)
  expect_s3_class(meta, "haven::meta_df_spss")
  # File timestamps are wall-clock times that readstat interprets in the
  # local time zone
  expect_equal(
    meta@created,
    as.POSIXct("2018-12-16 17:28:21", tz = Sys.timezone()),
    ignore_attr = "tzone"
  )
  expect_equal(
    meta@notes[1],
    "some test text as notes"
  )
})

test_that("read_spss dispatches to read_por for .por files", {
  expect_equal(
    read_spss(test_path("spss/sample.por")),
    read_por(test_path("spss/sample.por"))
  )
})

# Multiple response sets ----------------------------------------------------

# multiple-response-sets.sav from
# https://github.com/Roche/pyreadstat/blob/master/test_data/multiple_response/simple_alltypes.sav

test_that("read_sav captures multiple response sets", {
  df <- read_sav(test_path("spss/multiple-response-sets.sav"))

  mr_sets <- meta(df)@mr_sets
  expect_equal(
    mr_sets,
    list(
      # SPSS prefixes multiple response set names with "$"
      `$categorical_array` = list(
        label = "",
        type = "category",
        counted_value = NULL,
        variables = c("ca_subvar_1", "ca_subvar_2", "ca_subvar_3")
      ),
      `$mymrset` = list(
        label = "My multiple response set",
        type = "dichotomy",
        counted_value = "1",
        variables = c("bool1", "bool2", "bool3")
      )
    )
  )
})

test_that("files without mr sets have NULL mr_sets", {
  df <- read_sav(test_path("spss/datetime.sav"))
  expect_null(meta(df)@mr_sets)
})

# write_sav ---------------------------------------------------------------

test_that("write_sav() writes file label", {
  df <- structure(tibble(x = 1), label = "abc")
  expect_equal(attr(roundtrip_sav(df), "label"), "abc")
  expect_equal(attr(roundtrip_sav(df, label = "def"), "label"), "def")
  expect_null(attr(roundtrip_sav(df, label = NULL), "label"))

  expect_snapshot(
    write_sav(df, tempfile(), label = strrep("a", 65)),
    error = TRUE
  )
})

test_that("can roundtrip basic types", {
  x <- runif(10)
  expect_equal(roundtrip_var(x, "sav"), x)
  expect_equal(roundtrip_var(1:10, "sav"), 1:10)
  expect_equal(roundtrip_var(c(TRUE, FALSE), "sav"), c(1, 0))
  expect_equal(roundtrip_var(letters, "sav"), letters)
})

test_that("can roundtrip missing values (as much as possible)", {
  expect_equal(roundtrip_var(NA, "sav"), NA_integer_)
  expect_equal(roundtrip_var(NA_real_, "sav"), NA_real_)
  expect_equal(roundtrip_var(NA_integer_, "sav"), NA_integer_)
  expect_equal(roundtrip_var(NA_character_, "sav"), "")
})

test_that("can roundtrip date times", {
  x1 <- c(as.Date("2010-01-01"), NA)
  expect_equal(roundtrip_var(x1, "sav"), x1)

  # converted to same time in UTC
  x2 <- as.POSIXct("2010-01-01 09:00", tz = "Pacific/Auckland")
  expect_equal(
    roundtrip_var(x2, "sav"),
    as.POSIXct("2010-01-01 09:00", tz = "UTC")
  )

  x2_utc <- x2
  attr(x2_utc, "tzone") <- "UTC"
  expect_equal(
    roundtrip_var(x2, "sav", adjust_tz = FALSE),
    x2_utc
  )

  attr(x2, "label") <- "abc"
  expect_equal(attr(roundtrip_var(x2, "sav"), "label"), "abc")
})

test_that("can roundtrip times", {
  x <- hms::hms(c(1, NA, 86400))
  expect_equal(roundtrip_var(x, "sav"), x)
})

test_that("infinity gets converted to NA", {
  expect_equal(roundtrip_var(c(Inf, 0, -Inf), "sav"), c(NA, 0, NA))
})

test_that("factors become labelleds", {
  f <- factor(c("a", "b"), levels = letters[1:3])
  rt <- roundtrip_var(f, "sav")

  expect_s3_class(rt, "haven_labelled")
  expect_equal(as.vector(rt), 1:2)
  expect_equal(attr(rt, "labels"), c(a = 1, b = 2, c = 3))
})

test_that("labels are preserved", {
  x <- 1:10
  attr(x, "label") <- "abc"

  expect_equal(attr(roundtrip_var(x, "sav"), "label"), "abc")
})

test_that("labelleds are round tripped", {
  int <- labelled(c(1L, 2L), c(a = 1L, b = 3L))
  num <- labelled(c(1, 2), c(a = 1, b = 3))
  chr <- labelled(c("a", "b"), c(a = "b", b = "a"))

  expect_equal(roundtrip_var(num, "sav"), num)
  expect_equal(roundtrip_var(chr, "sav"), chr)
})

test_that("spss labelleds are round tripped", {
  df <- tibble(
    x = labelled_spss(
      c(1, 2, 1, 9, 80, 85, 90),
      labels = c(no = 1, yes = 2, unknown = 9),
      na_values = 9,
      na_range = c(80, 90)
    )
  )

  path <- withr::local_tempfile()
  write_sav(df, path)

  df2 <- read_sav(path)
  expect_s3_class(df2$x, "haven_labelled")
  expect_equal(as.double(df2$x), c(1, 2, 1, NA, NA, NA, NA))

  df3 <- read_sav(path, user_na = TRUE)
  expect_s3_class(df3$x, "haven_labelled_spss")
  expect_equal(attr(df3$x, "na_values"), attr(df$x, "na_values"))
  expect_equal(attr(df3$x, "na_range"), attr(df$x, "na_range"))
})

test_that("spss integer labelleds are round tripped", {
  df <- tibble(
    x = labelled_spss(
      c(1L, 2L, 1L, 9L, 80L, 85L, 90L),
      labels = c(no = 1, yes = 2, unknown = 9),
      na_values = 9,
      na_range = c(80, 90)
    )
  )

  path <- withr::local_tempfile()
  write_sav(df, path)

  df2 <- read_sav(path)
  expect_s3_class(df2$x, "haven_labelled")
  expect_equal(as.integer(df2$x), c(1, 2, 1, NA, NA, NA, NA))

  df3 <- read_sav(path, user_na = TRUE)
  expect_s3_class(df3$x, "haven_labelled_spss")
  expect_equal(attr(df3$x, "na_values"), attr(df$x, "na_values"))
  expect_equal(attr(df3$x, "na_range"), attr(df$x, "na_range"))
})


test_that("na_range roundtrips successfully with mismatched type", {
  x_vec <- 1:10
  x_na <- c(1, 10)
  df <- tibble(
    x_int_int = labelled_spss(as.integer(x_vec), na_range = as.integer(x_na)),
    x_int_real = labelled_spss(as.integer(x_vec), na_range = as.numeric(x_na)),
    x_real_real = labelled_spss(as.numeric(x_vec), na_range = as.numeric(x_na)),
    x_real_int = labelled_spss(as.numeric(x_vec), na_range = as.integer(x_na))
  )

  path <- withr::local_tempfile()
  write_sav(df, path)
  df2 <- read_sav(path, user_na = TRUE)

  expect_equal(attr(df2$x_int_int, "na_range"), attr(df$x_int_int, "na_range"))
  expect_equal(
    attr(df2$x_int_real, "na_range"),
    attr(df$x_int_real, "na_range")
  )
  expect_equal(
    attr(df2$x_real_real, "na_range"),
    attr(df$x_real_real, "na_range")
  )
  expect_equal(
    attr(df2$x_real_int, "na_range"),
    attr(df$x_real_int, "na_range")
  )
})


test_that("spss string labelleds are round tripped", {
  df <- tibble(
    x = labelled_spss(
      c("1", "2", "3", "99"),
      labels = c(one = "1"),
      na_values = "99"
    )
  )

  path <- withr::local_tempfile()
  write_sav(df, path)

  df2 <- read_sav(path)
  expect_s3_class(df2$x, "haven_labelled")
  expect_equal(as.character(df2$x), c("1", "2", "3", NA))

  df3 <- read_sav(path, user_na = TRUE)
  expect_s3_class(df3$x, "haven_labelled_spss")
  expect_equal(attr(df3$x, "na_values"), attr(df$x, "na_values"))
})

test_that("string variables can't have missing value ranges", {
  df <- tibble(
    x = labelled_spss("a", na_range = c("a", "b"))
  )

  expect_snapshot(error = TRUE, {
    write_sav(df, withr::local_tempfile())
  })
})


# PSPP Docs - https://www.gnu.org/software/pspp/pspp-dev/pspp-dev.html#Long-String-Value-Labels-Record
# Identified in #587
test_that("spss long string value labels are round tripped", {
  x <- labelled("24_week_arm_1", labels = c(`8 week` = "client_status_arm_1"))
  expect_equal(roundtrip_var(x, "sav"), x)

  x <- labelled("24_week_arm_1", labels = c(`8 week` = "client_status"))
  expect_equal(roundtrip_var(x, "sav"), x)
})


test_that("factors become labelleds", {
  f <- factor(c("a", "b"), levels = letters[1:3])
  rt <- roundtrip_var(f, "sav")

  expect_s3_class(rt, "haven_labelled")
  expect_equal(as.vector(rt), 1:2)
  expect_equal(attr(rt, "labels"), c(a = 1, b = 2, c = 3))
})

test_that("labels are converted to utf-8", {
  labels_utf8 <- c("\u00e9\u00e8", "\u00e0", "\u00ef")
  labels_latin1 <- iconv(labels_utf8, "utf-8", "latin1")

  v_utf8 <- labelled(3:1, setNames(1:3, labels_utf8))
  v_latin1 <- labelled(3:1, setNames(1:3, labels_latin1))

  expect_equal(names(attr(roundtrip_var(v_utf8, "sav"), "labels")), labels_utf8)
  expect_equal(
    names(attr(roundtrip_var(v_latin1, "sav"), "labels")),
    labels_utf8
  )
})


test_that("complain about long factor labels", {
  expect_snapshot(error = TRUE, {
    x <- paste(rep("a", 200), collapse = "")
    df <- data.frame(x = factor(x))
    write_sav(df, tempfile())
  })
})

test_that("complain about invalid variable names", {
  expect_snapshot(error = TRUE, {
    df <- data.frame(a = 1, A = 1, b = 1)
    write_sav(df, tempfile())

    names(df) <- c("$var", "A._$@#1", "a.")
    write_sav(df, tempfile())

    names(df) <- c("ALL", "eq", "b")
    write_sav(df, tempfile())

    names(df) <- c(
      paste(rep("a", 65), collapse = ""),
      paste(rep("b", 65), collapse = ""),
      "c"
    )
    write_sav(df, tempfile())
  })

  # Windows fails if this is a snapshot because of issues with unicode support
  expect_error(
    {
      df <- data.frame(a = 1, A = 1, b = 1)
      names(df) <- c("流水号", "$性别", "年龄.")
      write_sav(df, tempfile())

      names(df) <- c(
        paste(rep("\U044D", 33), collapse = ""),
        paste(rep("\U767E", 22), collapse = ""),
        c
      )
      write_sav(df, tempfile())
    },
    regexp = "Variables in `data` must have valid SPSS variable names"
  )

  # Check that non-latin characters are written successfully
  df <- tibble::tibble("流水号" = 1:2)
  out <- roundtrip_sav(df)

  expect_identical(names(df), names(out))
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
  df_returned <- write_sav(df, path)

  expect_identical(df, df_returned)
})

# max_level_lengths -------------------------------------------------------

test_that("works with NA levels", {
  x <- factor(c("a", "abc", NA), exclude = NULL)
  expect_equal(max_level_length(x), 3)
})

test_that("works with empty factors", {
  x <- factor(character(), levels = character())
  expect_equal(max_level_length(x), 0)

  x <- factor(character(), levels = c(NA_character_))
  expect_equal(max_level_length(x), 0)
})

# compression roundtrips --------------------------------------------------

test_that("all compression types roundtrip successfully", {
  df <- tibble::tibble(x = 1:10)
  expect_equal(roundtrip_sav(df, compress = "byte"), df)
  expect_equal(roundtrip_sav(df, compress = "none"), df)
  expect_equal(roundtrip_sav(df, compress = "zsav"), df)
})

# File metadata -----------------------------------------------------------

test_that("read_sav captures variable metadata", {
  out <- read_sav(test_path("spss/labelled-str.sav"))

  expect_equal(
    meta(out[[1]]),
    meta_var_spss(
      format = "A1",
      display_width = 8,
      width = 1,
      measure = "nominal",
      alignment = "left"
    )
  )
  expect_null(attr(out[[1]], "format.spss"))
})

test_that("read_sav attaches file timestamps", {
  df <- tibble(x = 1:3)
  before <- Sys.time()

  path <- withr::local_tempfile(fileext = ".sav")
  write_sav(df, path)
  out <- read_sav(path)

  created <- meta(out)@created
  modified <- meta(out)@modified
  expect_s3_class(created, "POSIXct")
  expect_s3_class(modified, "POSIXct")
  expect_true(created >= before - 60 && created <= Sys.time() + 60)
  expect_true(modified >= before - 60 && modified <= Sys.time() + 60)
})

test_that("read_sav checks its inputs", {
  path <- test_path("spss/datetime.sav")
  expect_snapshot(error = TRUE, {
    read_sav(path, encoding = 1)
    read_sav(path, user_na = "yes")
    read_sav(path, skip = -1)
  })
})

test_that("write_sav checks its inputs", {
  path <- tempfile(fileext = ".sav")
  expect_snapshot(error = TRUE, {
    write_sav(1, path)
    write_sav(mtcars, path, adjust_tz = "yes")
  })
})

test_that("progress bar is closed when parsing fails", {
  skip_on_cran()
  local_options(
    cli.progress_show_after = 0,
    cli.progress_handlers_only = "logger"
  )
  # .sav ticks the progress bar as it reads, then fails on the short read
  # (other formats fail before any progress ticks)
  df <- do.call(rbind, replicate(100, mtcars, simplify = FALSE))
  path <- withr::local_tempfile(fileext = ".sav")
  write_sav(df, path)
  bytes <- readBin(path, "raw", file.size(path))
  writeBin(bytes[seq_len(length(bytes) - 100)], path)

  out <- capture.output(
    . <- try(read_sav(path, progress = TRUE), silent = TRUE)
  )
  expect_match(out, "terminated", fixed = TRUE, all = FALSE)
})
