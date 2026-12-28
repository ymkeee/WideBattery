#pragma once
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

static inline bool WBValid(const char *s, size_t length) {
    if (!s || !length) return false;
    size_t i = s[0] == '-' || s[0] == '+';
    if (length <= i || length - i > 12) return false;
    for (; i < length; ++i)
        if (s[i] < '0' || s[i] > '9') return false;
    return true;
}

// Width includes the terminal and two equal text insets. Height always
// comes from the original icon, independent of the number's length.
static inline double WBWidth(double native, double text, double height) {
    double target = text + height * 0.72;
    return target > native ? target : native;
}

// Public display state for notify(3). A leading nibble marks the sign,
// followed by one nibble per digit, preserving zeros. 0 means uninitialized.
static inline uint64_t WBPack(const char *s, size_t length, bool enabled) {
    if (!enabled) return 1;
    if (!WBValid(s, length)) return 0;
    uint64_t state = s[0] == '-' ? 4 : s[0] == '+' ? 3 : 2;
    for (size_t i = state == 2 ? 0 : 1; i < length; ++i)
        state = (state << 4) | (unsigned)(s[i] - '0');
    return state;
}

static inline bool WBUnpack(uint64_t state, char out[14]) {
    if (state == 1) {
        out[0] = 0;
        return true;
    }
    char reversed[12];
    size_t count = 0;
    while (state > 15) {
        if (count == 12 || (state & 15) > 9) return false;
        reversed[count++] = '0' + (state & 15);
        state >>= 4;
    }
    if (!count || state < 2 || state > 4) return false;
    if (state != 2) *out++ = state == 4 ? '-' : '+';
    while (count) *out++ = reversed[--count];
    *out = 0;
    return true;
}
