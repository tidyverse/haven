#ifndef HAVEN_TIMEZONE_H
#define HAVEN_TIMEZONE_H

// Makes the C library pick up the current value of the TZ environment variable.
// ReadStat uses localtime_r(), which isn't required to do this itself.
//
// Does nothing on Windows, where no C time function notices changes to TZ, so
// readers and writers already agree. The C library also misinterprets names
// that R supports, like America/New_York, so picking them up would do more
// harm.
void refreshTimezone();

#endif
