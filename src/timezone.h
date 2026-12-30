#ifndef HAVEN_TIMEZONE_H
#define HAVEN_TIMEZONE_H

// Makes the C library pick up the current value of the TZ environment variable.
// ReadStat uses localtime_r(), which isn't required to do this itself.
void refreshTimezone();

#endif
