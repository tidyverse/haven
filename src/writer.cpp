#include "writer.h"

#include <Rversion.h>

#include "cpp11/list.hpp"
#include "cpp11/sexp.hpp"
#include "cpp11/strings.hpp"

[[cpp11::register]]
void write_sav_(
    cpp11::list data,
    cpp11::strings path,
    std::string compress,
    cpp11::sexp label,
    cpp11::list meta) {
  Writer writer(HAVEN_SAV, data, path, meta);
  writer.setFileLabel(label);
  if (compress == "zsav")
    writer.setCompression(READSTAT_COMPRESS_BINARY);
  else if (compress == "none")
    writer.setCompression(READSTAT_COMPRESS_NONE);
  else
    writer.setCompression(READSTAT_COMPRESS_ROWS);
  writer.write();
}

[[cpp11::register]]
void write_dta_(
    cpp11::list data,
    cpp11::strings path,
    int version,
    cpp11::sexp label,
    int strl_threshold,
    cpp11::list meta) {
  Writer writer(HAVEN_DTA, data, path, meta);
  writer.setVersion(version);
  writer.setFileLabel(label);
  writer.setStrLThreshold(strl_threshold);
  writer.write();
}

[[cpp11::register]]
void write_sas_(
    cpp11::list data,
    cpp11::strings path,
    std::string compress,
    cpp11::list meta) {
  Writer writer(HAVEN_SAS7BDAT, data, path, meta);
  if (compress == "char")
    writer.setCompression(READSTAT_COMPRESS_ROWS);
  else if (compress == "binary")
    writer.setCompression(READSTAT_COMPRESS_BINARY);
  else
    writer.setCompression(READSTAT_COMPRESS_NONE);
  writer.write();
}

[[cpp11::register]]
void write_xpt_(
    cpp11::list data,
    cpp11::strings path,
    int version,
    std::string name,
    cpp11::sexp label,
    cpp11::list meta) {
  Writer writer(HAVEN_XPT, data, path, meta);
  writer.setVersion(version);
  writer.setName(name);
  writer.setFileLabel(label);
  writer.write();
}

static bool is_ascii(SEXP x) {
  // Rf_charIsASCII() is false for NA
  if (x == NA_STRING)
    return true;
#if R_VERSION >= R_Version(4, 5, 0)
  return Rf_charIsASCII(x);
#else
  for (const char* p = CHAR(x); *p; ++p) {
    if (static_cast<unsigned char>(*p) > 127)
      return false;
  }
  return true;
#endif
}

[[cpp11::register]]
bool has_non_ascii_(cpp11::strings x) {
  R_xlen_t n = x.size();
  for (R_xlen_t i = 0; i < n; ++i) {
    if (!is_ascii(STRING_ELT(x, i)))
      return true;
  }
  return false;
}
