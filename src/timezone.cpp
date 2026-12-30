#include "timezone.h"

#include "cpp11/strings.hpp"
#include <stdlib.h>
#include <time.h>

void refreshTimezone() {
#ifdef _WIN32
  _tzset();
#else
  tzset();
#endif
}

// Sets the TZ environment variable, or unsets it if `tz` is NA
[[cpp11::register]]
void set_timezone_(cpp11::strings tz) {
  bool unset = tz[0] == NA_STRING;
  const char* value = CHAR(tz[0]);

#ifdef _WIN32
  // An empty value removes the variable
  _putenv_s("TZ", unset ? "" : value);
#else
  if (unset) {
    unsetenv("TZ");
  } else {
    setenv("TZ", value, 1);
  }
#endif
  refreshTimezone();
}
