#include "../Number.h"
#include <assert.h>
#include <string.h>

int main(void) {
    const char *valid[] = {"0", "+0", "-00", "00001", "-12488420", "-7284936274", "+123456789012"};
    const char *invalid[] = {"", "-", "+", " 20", "2 ", "--1", "3%", "4.5", "1\n", "1234567890123", "-1234567890123", "１"};
    for (size_t i=0; i<sizeof(valid)/sizeof(*valid); i++)
        assert(WBValid(valid[i], strlen(valid[i])));
    for (size_t i=0; i<sizeof(invalid)/sizeof(*invalid); i++)
        assert(!WBValid(invalid[i], strlen(invalid[i])));
    assert(!WBValid(NULL, 1));
    assert(!WBValid("1\0a", 3));
    assert(WBWidth(27, 8, 430) == 27);
    assert(WBWidth(27, 36, 430) == 45);
    assert(WBWidth(27, 95, 430) == 60);
    assert(WBWidth(27, 95, 390) == 50);
    assert(WBWidth(27, 95, 375) == 42);
    return 0;
}
