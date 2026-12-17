#ifndef HAVEN_WRITER_VALUE_H
#define HAVEN_WRITER_VALUE_H

#include "haven_types.h"
#include "readstat.h"
#include "tagged_na.h"

#include <cmath>
#include <cstring>
#include <string>
#include <unordered_map>

inline const char* string_utf8(SEXP x, int i) {
  return Rf_translateCharUTF8(STRING_ELT(x, i));
}

inline bool string_is_missing(SEXP x, int i) {
  return STRING_ELT(x, i) == NA_STRING;
}

inline int string_len_missing(SEXP x, int i) {
  if (string_is_missing(x, i)) {
    return 0;
  } else {
    return strlen(string_utf8(x, i));
  }
}

// SAS formats use uppercase tagged NAs
inline char write_tag(char tag, FileVendor vendor) {
  if (vendor == HAVEN_SAS && tag >= 'a' && tag <= 'z') {
    return static_cast<char>(tag - ('a' - 'A'));
  }
  return tag;
}

inline readstat_error_t insertValue(
    readstat_writer_t* writer,
    FileVendor vendor,
    readstat_variable_t* var,
    double val,
    bool is_missing) {
  if (is_missing) {
    char tag = tagged_na_value(val);
    if (tag == '\0') {
      return readstat_insert_missing_value(writer, var);
    } else {
      return readstat_insert_tagged_missing_value(
          writer, var, write_tag(tag, vendor));
    }
  }

  switch (var->type) {
  case READSTAT_TYPE_INT8:
    return readstat_insert_int8_value(writer, var, val);
  case READSTAT_TYPE_INT16:
    return readstat_insert_int16_value(writer, var, val);
  case READSTAT_TYPE_INT32:
    return readstat_insert_int32_value(writer, var, val);
  case READSTAT_TYPE_FLOAT:
    return readstat_insert_float_value(writer, var, val);
  default:
    return readstat_insert_double_value(writer, var, val);
  }
}

inline readstat_error_t insertValue(
    readstat_writer_t* writer,
    std::unordered_map<std::string, readstat_string_ref_t*>& string_ref,
    readstat_variable_t* var,
    const char* val,
    bool is_missing) {
  if (var->type == READSTAT_TYPE_STRING_REF) {
    std::string val_s(is_missing ? "" : val);
    return readstat_insert_string_ref(writer, var, string_ref[val_s]);
  } else if (is_missing) {
    return readstat_insert_missing_value(writer, var);
  } else {
    return readstat_insert_string_value(writer, var, val);
  }
}

#endif
