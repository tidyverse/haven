# anotherSAS7bdat (0.0.9)

* GitHub: <https://github.com/Fred-Wu/anotherSAS7bdat>
* Email: <mailto:jianyun.fred.wu@hotmail.com>
* GitHub mirror: <https://github.com/cran/anotherSAS7bdat>

Run `revdepcheck::cloud_details(, "anotherSAS7bdat")` for more info

## Newly broken

*   checking tests ... ERROR
     ```
       Running ‘testthat.R’
     Running the tests in ‘tests/testthat.R’ failed.
     Complete output:
       > library(testthat)
       > library(anotherSAS7bdat)
       > test_check("anotherSAS7bdat")
       Saving _problems/test-read-ahead-177.R
       [ FAIL 1 | WARN 0 | SKIP 0 | PASS 636 ]
       
       ══ Failed tests ════════════════════════════════════════════════════════════════
       ── Error ('test-read-ahead.R:177:3'): native arenas preserve long UTF-8 text and every SAS missing tag ──
       Error in `writeBin(expected$value, raw())`: can only write vector objects
       Backtrace:
           ▆
        1. ├─testthat::expect_identical(...) at test-read-ahead.R:177:3
        2. │ └─testthat::quasi_label(enquo(expected), expected.label)
        3. │   └─rlang::eval_bare(expr, quo_get_env(quo))
        4. └─base::writeBin(expected$value, raw())
       
       [ FAIL 1 | WARN 0 | SKIP 0 | PASS 636 ]
       Error:
       ! Test failures.
       Execution halted
     ```

# coreval (0.4.0)

* GitHub: <https://github.com/hrach-gevorgyan/coreval>
* Email: <mailto:hrach.gevorgyan@yandex.com>
* GitHub mirror: <https://github.com/cran/coreval>

Run `revdepcheck::cloud_details(, "coreval")` for more info

## Newly broken

*   checking tests ... ERROR
     ```
     ...
       
       ══ Failed tests ════════════════════════════════════════════════════════════════
       ── Failure ('test-op-core1.R:598:3'): CORE 1.0 pairs blank text join keys, as `l.key = r.key` does ──
       Expected `joined$data$RFSTDTC` to equal `c("2024-01-01", "2024-02-01")`.
       Differences:
       `attr(actual, 'haven_meta')` is an S7 object of class <haven::meta_var_sas>
       `attr(expected, 'haven_meta')` is absent
       
       ── Failure ('test-read.R:193:3'): read_study reads a directory of XPT files with the same semantics ──
       Expected `dm$data$SEX` to equal `c("M", "", "F")`.
       Differences:
       `attr(actual, 'haven_meta')` is an S7 object of class <haven::meta_var_sas>
       `attr(expected, 'haven_meta')` is absent
       
       ── Failure ('test-study-wide.R:167:3'): trailing tabs and line breaks are dropped from transport text ──
       Expected `read_sas_file(path)$LBDTC` to equal `c("2018-02-20T06:00:00", "x", "ok")`.
       Differences:
       `attr(actual, 'haven_meta')` is an S7 object of class <haven::meta_var_sas>
       `attr(expected, 'haven_meta')` is absent
       
       
       [ FAIL 3 | WARN 0 | SKIP 0 | PASS 2277 ]
       Error:
       ! Test failures.
       Execution halted
     ```

# eatGADS (1.2.0)

* GitHub: <https://github.com/beckerbenj/eatGADS>
* Email: <mailto:b.becker@iqb.hu-berlin.de>
* GitHub mirror: <https://github.com/cran/eatGADS>

Run `revdepcheck::cloud_details(, "eatGADS")` for more info

## Newly broken

*   checking examples ... ERROR
     ```
     Running examples in ‘eatGADS-Ex.R’ failed
     The error most likely occurred in:
     
     > ### Name: import_spss
     > ### Title: Import SPSS data
     > ### Aliases: import_spss
     > 
     > ### ** Examples
     > 
     > # Use spss data from within package
     > spss_path <- system.file("extdata", "pisa.zsav", package = "eatGADS")
     > pisa_gads <- import_spss(spss_path)
     Error in extract_variable_level.savDat(rawDat = rawDat) : 
       Unknown attributes exported from haven:haven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metahaven_metaha
     Calls: import_spss ... extract_variable_level -> extract_variable_level.savDat
     Execution halted
     ```

*   checking tests ... ERROR
     ```
     ...
       Error in `extract_variable_level.savDat(rawDat = rawDat)`: Unknown attributes exported from haven:haven_metahaven_metahaven_meta. Please contact package author.
       Backtrace:
           ▆
        1. └─eatGADS::import_stata(sav_path) at test_write_stata.R:31:3
        2.   └─eatGADS:::prepare_labels(...)
        3.     └─eatGADS:::extract_labels(rawDat = rawDat)
        4.       ├─eatGADS:::extract_variable_level(rawDat = rawDat)
        5.       └─eatGADS:::extract_variable_level.savDat(rawDat = rawDat)
       ── Error ('test_write_stata.R:44:3'): Write strings longer than 255 ────────────
       Error in `extract_variable_level.savDat(rawDat = rawDat)`: Unknown attributes exported from haven:haven_metahaven_meta. Please contact package author.
       Backtrace:
           ▆
        1. ├─base::suppressWarnings(g <- import_spss("helper_longstring.sav")) at test_write_stata.R:44:3
        2. │ └─base::withCallingHandlers(...)
        3. └─eatGADS::import_spss("helper_longstring.sav")
        4.   └─eatGADS:::prepare_labels(...)
        5.     └─eatGADS:::extract_labels(rawDat = rawDat)
        6.       ├─eatGADS:::extract_variable_level(rawDat = rawDat)
        7.       └─eatGADS:::extract_variable_level.savDat(rawDat = rawDat)
       
       [ FAIL 64 | WARN 0 | SKIP 0 | PASS 568 ]
       Error:
       ! Test failures.
       Execution halted
       File /tmp/RtmpxAOH2d/helper_dataBase.db was removed.
     ```

*   checking re-building of vignette outputs ... ERROR
     ```
     ...
     Quitting from recoding_multipleChoice.rmd:36-43 [setup]
     ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
     <error/rlang_error>
     Error in `extract_variable_level.savDat()`:
     ! Unknown attributes exported from haven:haven_metahaven_metahaven_metahaven_meta. Please contact package author.
     ---
     Backtrace:
         ▆
      1. └─eatGADS::import_spss(data_path)
      2.   └─eatGADS:::prepare_labels(...)
      3.     └─eatGADS:::extract_labels(rawDat = rawDat)
      4.       ├─eatGADS:::extract_variable_level(rawDat = rawDat)
      5.       └─eatGADS:::extract_variable_level.savDat(rawDat = rawDat)
     ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
     
     Error: processing vignette 'recoding_multipleChoice.rmd' failed with diagnostics:
     Unknown attributes exported from haven:haven_metahaven_metahaven_metahaven_meta. Please contact package author.
     --- failed re-building ‘recoding_multipleChoice.rmd’
     
     SUMMARY: processing the following files failed:
       ‘createGADS.Rmd’ ‘import_spss.Rmd’ ‘recoding_forcedChoice.rmd’
       ‘recoding_multipleChoice.rmd’
     
     Error: Vignette re-building failed.
     Execution halted
     ```

# fastreg (0.14.1)

* GitHub: <https://github.com/dp-next/fastreg>
* Email: <mailto:signekb@clin.au.dk>
* GitHub mirror: <https://github.com/cran/fastreg>

Run `revdepcheck::cloud_details(, "fastreg")` for more info

## Newly broken

*   checking tests ... ERROR
     ```
     ...
       
       `attr(actual$pnr, 'haven_meta')` is absent
       `attr(expected$pnr, 'haven_meta')` is an S7 object of class <haven::meta_var_sas>
       
       `attr(actual$foed_dato, 'haven_meta')` is absent
       `attr(expected$foed_dato, 'haven_meta')` is an S7 object of class <haven::meta_var_sas>
       
       ── Error ('test-convert.R:196:3'): read_sas_chunk() returns first chunk when skip is NA and empty tibble when skip exceeds the 32-bit limit ──
       Error in `haven::read_sas(path, skip = skip, n_max = chunk_size)`: `skip` must be a whole number, not `NA`.
       Backtrace:
           ▆
        1. └─fastreg:::read_sas_chunk(path, skip = NA, chunk_size = 100L) at test-convert.R:196:3
        2.   ├─dplyr::mutate(...)
        3.   ├─fastreg:::column_names_to_lower(...)
        4.   │ └─dplyr::rename_with(data, tolower)
        5.   └─haven::read_sas(skip = skip)
        6.     └─rlang::check_number_whole(skip, min = 0)
        7.       └─rlang:::.stop_not_number(...)
        8.         └─rlang::stop_input_type(...)
        9.           └─rlang::abort(message, ..., call = call, arg = arg)
       
       [ FAIL 2 | WARN 0 | SKIP 1 | PASS 76 ]
       Error:
       ! Test failures.
       Execution halted
     ```

# opendataformat (2.2.2)

* GitHub: <https://github.com/opendataformat/r-package-opendataformat>
* Email: <mailto:tom.hartl96@gmail.com>
* GitHub mirror: <https://github.com/cran/opendataformat>

Run `revdepcheck::cloud_details(, "opendataformat")` for more info

## Newly broken

*   checking tests ... ERROR
     ```
     ...
       [1] "Dataset successfully written to '/tmp/RtmpmVnBNC/MY_XML2.odf.zip'"
       [1] "Dataset successfully written to '/tmp/RtmpmVnBNC/MY_XML.odf.zip'"
       [1] "Dataset successfully written to '/tmp/RtmpmVnBNC/MY_XML.zip'"
       [1] "Dataset successfully written to '/tmp/RtmpmVnBNC/MY_XML.odf.zip'"
       [1] "Dataset successfully written to '/tmp/RtmpmVnBNC/MY_XML.odf.zip'"
       [1] "Dataset successfully written to '/tmp/RtmpmVnBNC/MY_XML.odf.zip'"
       [1] "Dataset successfully written to '/tmp/RtmpmVnBNC/MY_XML.odf.zip'"
       [ FAIL 2 | WARN 2 | SKIP 0 | PASS 695 ]
       
       ══ Failed tests ════════════════════════════════════════════════════════════════
       ── Failure ('test-read-and-write-odf.R:121:3'): read_write_odf_with_extreme values ──
       Expected `sum(df1$large_vals)` to equal `-216868392221803`.
       Differences:
       1/1 mismatches
       [1] NaN - -2.17e+14 == NaN
       ── Failure ('test-read-and-write-odf.R:122:3'): read_write_odf_with_extreme values ──
       Expected `sum(df2$large_vals)` to equal `-216868392221803`.
       Differences:
       1/1 mismatches
       [1] NaN - -2.17e+14 == NaN
       
       [ FAIL 2 | WARN 2 | SKIP 0 | PASS 695 ]
       Error:
       ! Test failures.
       Execution halted
     ```

# parquetize (0.5.8)

* GitHub: <https://github.com/ddotta/parquetize>
* Email: <mailto:damien.dotta@live.fr>
* GitHub mirror: <https://github.com/cran/parquetize>

Run `revdepcheck::cloud_details(, "parquetize")` for more info

## Newly broken

*   checking tests ... ERROR
     ```
     ...
       Writing file16557bf47724-87-129.parquet...
       Reading data...
       Writing file16557bf47724-130-150.parquet...
       v Data are available in parquet dataset under /tmp/RtmpfToMc2/file16557bf47724/
       Writing file16557bf47724-130-150.parquet...
       [ FAIL 1 | WARN 1 | SKIP 3 | PASS 203 ]
       
       ══ Skipped tests (3) ═══════════════════════════════════════════════════════════
       • On CRAN (3): 'test-csv_to_parquet.R:54:3', 'test-download_extract.R:16:3',
         'test-download_extract.R:43:3'
       
       ══ Failed tests ════════════════════════════════════════════════════════════════
       ── Failure ('test-utilities.R:33:3'): test get_lines_for_memory return the good number of lines ──
       Expected `get_lines_for_memory(data, max_memory = 1/1024)` to equal 16.
       Differences:
         `actual`:  9.0
       `expected`: 16.0
       
       
       [ FAIL 1 | WARN 1 | SKIP 3 | PASS 203 ]
       Error:
       ! Test failures.
       Warning message:
       call dbDisconnect() when finished working with a connection 
       Execution halted
     ```

# RCPA4 (1.0.0)

* Email: <mailto:bce@uga.edu>
* GitHub mirror: <https://github.com/cran/RCPA4>

Run `revdepcheck::cloud_details(, "RCPA4")` for more info

## Newly broken

*   checking tests ... ERROR
     ```
     ...
       `attr(expected$value, 'haven_meta')` is absent
       
       ── Failure ('test-getC.R:42:3'): getC imports SAS transport extensions ─────────
       Expected `quiet_run(getC(xport_file, confirm = FALSE))` to equal `source_data`.
       Differences:
       `attr(actual$id, 'haven_meta')` is an S7 object of class <haven::meta_var_sas>
       `attr(expected$id, 'haven_meta')` is absent
       
       `attr(actual$value, 'haven_meta')` is an S7 object of class <haven::meta_var_sas>
       `attr(expected$value, 'haven_meta')` is absent
       
       ── Failure ('test-getC.R:51:3'): getC imports SAS data files ───────────────────
       Expected `quiet_run(getC(sas_file, confirm = FALSE))` to equal `source_data`.
       Differences:
       `attr(actual$id, 'haven_meta')` is an S7 object of class <haven::meta_var_sas>
       `attr(expected$id, 'haven_meta')` is absent
       
       `attr(actual$value, 'haven_meta')` is an S7 object of class <haven::meta_var_sas>
       `attr(expected$value, 'haven_meta')` is absent
       
       
       [ FAIL 3 | WARN 0 | SKIP 0 | PASS 404 ]
       Error:
       ! Test failures.
       Execution halted
     ```

# sdtmval (0.4.1)

* GitHub: <https://github.com/skgithub14/sdtmval>
* Email: <mailto:stephen@knappconsultingllc.com>
* GitHub mirror: <https://github.com/cran/sdtmval>

Run `revdepcheck::cloud_details(, "sdtmval")` for more info

## Newly broken

*   checking tests ... ERROR
     ```
     ...
       `attr(expected$dm$RFSTDTC, 'haven_meta')` is absent
       
       `attr(actual$dm$RFXSTDTC, 'haven_meta')` is an S7 object of class <haven::meta_var_sas>
       `attr(expected$dm$RFXSTDTC, 'haven_meta')` is absent
       
       `attr(actual$dm$RFXENDTC, 'haven_meta')` is an S7 object of class <haven::meta_var_sas>
       `attr(expected$dm$RFXENDTC, 'haven_meta')` is absent
       
       ── Failure ('test-write.R:7:3'): write_tbl_to_xpt ──────────────────────────────
       Expected `tbl` to be identical to `check`.
       Differences:
       `attr(actual, 'haven_meta')` is absent
       `attr(expected, 'haven_meta')` is an S7 object of class <haven::meta_df_sas>
       
       `attr(actual$one, 'haven_meta')` is absent
       `attr(expected$one, 'haven_meta')` is an S7 object of class <haven::meta_var_sas>
       
       `attr(actual$two, 'haven_meta')` is absent
       `attr(expected$two, 'haven_meta')` is an S7 object of class <haven::meta_var_sas>
       
       
       [ FAIL 2 | WARN 1 | SKIP 0 | PASS 24 ]
       Error:
       ! Test failures.
       Execution halted
     ```

## In both

*   checking DESCRIPTION meta-information ... NOTE
     ```
       Missing dependency on R >= 4.1.0 because package code uses the pipe
       |> or function shorthand \(...) syntax added in R 4.1.0.
       File(s) using such syntax:
         ‘assign_meta_data.Rd’
     ```

# spada (0.1.9)

* GitHub: <https://github.com/lgschuck/spada>
* Email: <mailto:luisgustavoschuck@yahoo.com.br>
* GitHub mirror: <https://github.com/cran/spada>

Run `revdepcheck::cloud_details(, "spada")` for more info

## Newly broken

*   checking tests ... ERROR
     ```
     ...
         9. │ │ │   │ └─promises::with_promise_domain(...)
        10. │ │ │   │   └─domain$wrapSync(expr)
        11. │ │ │   │     └─base::force(expr)
        12. │ │ │   ├─shiny:::with_otel_span_context(...)
        13. │ │ │   │ └─base::force(expr)
        14. │ │ │   ├─shiny::captureStackTraces(...)
        15. │ │ │   │ └─promises::with_promise_domain(...)
        16. │ │ │   │   └─domain$wrapSync(expr)
        17. │ │ │   │     └─base::withCallingHandlers(expr, error = doCaptureStack)
        18. │ │ │   └─env$runWith(self, func)
        19. │ │ │     └─shiny (local) contextFunc()
        20. │ │ │       └─shiny::..stacktraceon..(expr)
        21. │ │ ├─shiny::withReactiveDomain(...)
        22. │ │ │ └─promises::with_promise_domain(...)
        23. │ │ │   └─domain$wrapSync(expr)
        24. │ │ │     └─base::force(expr)
        25. │ │ └─withr::with_options(...)
        26. │ │   └─base::force(code)
        27. │ └─rlang::eval_tidy(quosure, mask, rlang::caller_env())
        28. └─testthat::expect_equal(...) at test-import_file_module.R:80:5
       
       [ FAIL 2 | WARN 0 | SKIP 0 | PASS 982 ]
       Error:
       ! Test failures.
       Execution halted
     ```

