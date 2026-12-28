#pragma once
#include <stdbool.h>
#include <stddef.h>

static inline bool WBValid(const char *s, size_t length) {
    if (!s || !length) return false;
    size_t i = s[0] == '-' || s[0] == '+';
    if (length <= i || length - i > 12) return false;
    for (; i < length; ++i)
        if (s[i] < '0' || s[i] > '9') return false;
    return true;
}

static inline double WBWidth(double native, double text, double screen) {
    double limit = screen >= 420 ? 60 : (screen >= 390 ? 50 : 42);
    double target = text + 9;
    if (target > limit) target = limit;
    return target > native ? target : native;
}
