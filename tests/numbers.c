#include "../Number.h"
#include <assert.h>
#include <string.h>

int main(void) {
    const char *valid[] = {"0", "+0", "-00", "00001", "-12488420", "-7284936274", "+123456789012"};
    const char *invalid[] = {"", "-", "+", " 20", "2 ", "--1", "3%", "4.5", "1\n", "1234567890123", "-1234567890123", "１"};
    char decoded[14];
    for (size_t i=0; i<sizeof(valid)/sizeof(*valid); i++) {
        assert(WBValid(valid[i], strlen(valid[i])));
        assert(WBUnpack(WBPack(valid[i], strlen(valid[i]), true), decoded));
        assert(strcmp(decoded, valid[i]) == 0);
    }
    assert(WBUnpack(WBPack(NULL, 0, false), decoded) && !decoded[0]);
    assert(!WBUnpack(0, decoded));
    assert(!WBUnpack(0x2F, decoded));
    assert(!WBUnpack(0x500, decoded));
    assert(!WBUnpack(0x20000000000000ULL, decoded));
    for (size_t i=0; i<sizeof(invalid)/sizeof(*invalid); i++)
        assert(!WBValid(invalid[i], strlen(invalid[i])));
    assert(!WBValid(NULL, 1));
    assert(!WBValid("1\0a", 3));
    assert(WBWidth(27, 8, 13) == 27);
    assert(WBWidth(27, 36, 13) > 45);
    assert(WBWidth(27, 65, 13) > 65);
    assert(WBWidth(27, 95, 13) > WBWidth(27, 65, 13));
    for (int h = 10; h <= 16; ++h) {
        for (int w = 20; w < 105; ++w) {
            assert(WBWidth(27, w, h) >= 27);
            assert(WBWidth(27, w+1, h) > WBWidth(27, w, h));
        }
    }
    return 0;
}
