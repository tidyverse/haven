#ifndef HAVEN_TAGGED_NA_H
#define HAVEN_TAGGED_NA_H

#ifdef __cplusplus
extern "C" {
#endif

// Creates a tagged NA, normalizing ASCII tags to lower case.
double make_tagged_na(char x);
char tagged_na_value(double x);

#ifdef __cplusplus
}
#endif

#endif
