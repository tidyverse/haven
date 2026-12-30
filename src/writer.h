#ifndef HAVEN_WRITER_H
#define HAVEN_WRITER_H

#include "datetime.h"
#include "haven_types.h"
#include "readstat.h"
#include "timezone.h"
#include "writer_value.h"
#include "writer_variable.h"

#include "cpp11/doubles.hpp"
#include "cpp11/integers.hpp"
#include "cpp11/list.hpp"
#include "cpp11/sexp.hpp"
#include "cpp11/strings.hpp"
#include <unordered_map>
#include <vector>

inline ssize_t data_writer(const void* data, size_t len, void* ctx);

// Logicals are written as integers; coercion preserves attributes
inline cpp11::sexp normaliseColumn(SEXP col) {
  if (TYPEOF(col) == LGLSXP) {
    return cpp11::safe[Rf_coerceVector](col, INTSXP);
  }
  return col;
}

// Owns the output file and readstat writer, and orchestrates writing:
// beginning the file, defining variables (via VariableDefiner), then writing
// data row by row.
class Writer {
  FileExt ext_;
  FileVendor vendor_;

  cpp11::list x_;
  cpp11::list var_meta_;
  readstat_writer_t* writer_;
  FILE* pOut_;

  std::unordered_map<std::string, readstat_string_ref_t*> string_ref_;
  VariableDefiner definer_;

public:
  Writer(FileExt ext, cpp11::list x, cpp11::strings pathEnc, cpp11::list meta)
      : ext_(ext),
        vendor_(extVendor(ext)),
        x_(x),
        var_meta_(meta["vars"]),
        writer_(readstat_writer_init()),
        pOut_(NULL),
        definer_(writer_, ext, &string_ref_) {
    refreshTimezone();

    std::string path(Rf_translateChar(pathEnc[0]));

    pOut_ = fopen(path.c_str(), "wb");
    if (pOut_ == NULL) {
      // The destructor doesn't run if the constructor throws
      readstat_writer_free(writer_);
      cpp11::stop("Failed to open '%s' for writing", path.c_str());
    }

    checkStatus(readstat_set_data_writer(writer_, data_writer));

    SEXP df_meta = meta["df"];
    SEXP created = list_get(df_meta, "created");
    SEXP source_date_epoch = meta["source_date_epoch"];
    if (TYPEOF(created) == REALSXP && R_finite(REAL(created)[0])) {
      checkStatus(readstat_writer_set_file_timestamp(
          writer_, (time_t)REAL(created)[0]));
    } else if (source_date_epoch != R_NilValue) {
      checkStatus(readstat_writer_set_file_timestamp(
          writer_, (time_t)REAL(source_date_epoch)[0]));
    }

    SEXP notes = list_get(df_meta, "notes");
    if (TYPEOF(notes) == STRSXP) {
      for (int i = 0; i < Rf_length(notes); ++i) {
        readstat_add_note(writer_, string_utf8(notes, i));
      }
    }
  }

  ~Writer() {
    fclose(pOut_);
    readstat_writer_free(writer_);
  }

  void setCompression(readstat_compress_t version) {
    readstat_writer_set_compression(writer_, version);
  }

  void setVersion(int version) {
    readstat_writer_set_file_format_version(writer_, version);
    definer_.setVersion(version);
  }

  void setName(const std::string& name) {
    readstat_writer_set_table_name(writer_, name.c_str());
  }

  void setFileLabel(cpp11::sexp label) {
    if (label == R_NilValue)
      return;

    readstat_writer_set_file_label(writer_, string_utf8(label, 0));
  }

  void setStrLThreshold(int strl_threshold) {
    definer_.setStrLThreshold(strl_threshold);
  }

  void write() {
    int p = x_.size();
    if (p == 0)
      return;

    int n = Rf_length(x_[0]);

    readstat_error_t status;
    switch (ext_) {
    case HAVEN_SAV:
      status = readstat_begin_writing_sav(writer_, this, n);
      break;
    case HAVEN_DTA:
      status = readstat_begin_writing_dta(writer_, this, n);
      break;
    case HAVEN_SAS7BDAT:
      status = readstat_begin_writing_sas7bdat(writer_, this, n);
      break;
    case HAVEN_XPT:
      status = readstat_begin_writing_xport(writer_, this, n);
      break;
    case HAVEN_POR:
    case HAVEN_SAS7BCAT:
      status = READSTAT_OK;
      // not used
      break;
    }
    if (status) {
      cpp11::stop("Failed to create file: %s.", readstat_error_message(status));
    }

    status = readstat_validate_metadata(writer_);
    if (status) {
      cpp11::stop(
          "Failed to write metadata: %s.", readstat_error_message(status));
    }

    cpp11::strings names(x_.attr("names"));
    std::vector<cpp11::sexp> cols;
    std::vector<VarType> types;
    cols.reserve(p);
    types.reserve(p);

    // Define variables
    for (int j = 0; j < p; ++j) {
      cols.push_back(normaliseColumn(x_[j]));
      types.push_back(varTypeFromR(cols[j]));
      const char* name = string_utf8(names, j);

      status = definer_.defineVariable(cols[j], types[j], name, var_meta_[j]);
      if (status) {
        cpp11::stop(
            "Failed to create column `%s`: %s.",
            name,
            readstat_error_message(status));
      }
    }

    // Write data
    for (int i = 0; i < n; ++i) {
      checkStatus(readstat_begin_row(writer_));
      for (int j = 0; j < p; ++j) {
        SEXP col = cols[j];
        readstat_variable_t* var = readstat_get_variable(writer_, j);

        switch (TYPEOF(col)) {
        case INTSXP: {
          int val = INTEGER(col)[i];
          status = insertValue(
              writer_,
              vendor_,
              var,
              adjustDatetimeFromR(vendor_, types[j], val),
              val == NA_INTEGER);
          break;
        }
        case REALSXP: {
          double val = REAL(col)[i];
          status = insertValue(
              writer_,
              vendor_,
              var,
              adjustDatetimeFromR(vendor_, types[j], val),
              !R_finite(val));
          break;
        }
        case STRSXP: {
          status = insertValue(
              writer_,
              string_ref_,
              var,
              string_utf8(col, i),
              string_is_missing(col, i));
          break;
        }
        default:
          // Unreachable: defineVariable() rejects other types
          status = READSTAT_OK;
          break;
        }

        if (status) {
          cpp11::stop(
              "Failed to insert value [%i, %i]: %s.",
              i + 1,
              j + 1,
              readstat_error_message(status));
        }
      }

      checkStatus(readstat_end_row(writer_));
    }

    checkStatus(readstat_end_writing(writer_));
  }

  void checkStatus(readstat_error_t err) {
    if (err == 0)
      return;

    cpp11::stop("Writing failure: %s.", readstat_error_message(err));
  }

  ssize_t write(const void* data, size_t len) {
    return fwrite(data, sizeof(char), len, pOut_);
  }
};

inline ssize_t data_writer(const void* data, size_t len, void* ctx) {
  return ((Writer*)ctx)->write(data, len);
}

#endif
