#include <math.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include "WuqinHelloAPIKitRewriteRules.h"

static unsigned tests;
#define CHECK(x) do { ++tests; if (!(x)) { fprintf(stderr, "FAIL %s:%d: %s\n", __FILE__, __LINE__, #x); exit(1); } } while (0)

static void registry(void) {
    CHECK(WuqinHelloAPIKitRewriteImageCount == 4);
    CHECK(WuqinHelloAPIKitRewriteBoth == 3);
    for (unsigned registered = 0; registered < 16; ++registered) {
        for (int api = 0; api < 2; ++api) {
            unsigned missing = wuqin_helloapikitrewrite_needed(registered, api);
            CHECK((registered & missing) == 0);
            CHECK(missing < 16);
            CHECK((missing | registered) == (registered | (api ? 15u : 1u)));
            CHECK(wuqin_helloapikitrewrite_needed(registered | missing, api) == 0);
        }
    }
    // Local only -> late load -> partial acceptance -> complete -> no duplicate.
    CHECK(wuqin_helloapikitrewrite_needed(0, false) == 1);
    CHECK(wuqin_helloapikitrewrite_needed(1, true) == 14);
    CHECK(wuqin_helloapikitrewrite_needed(5, true) == 10);
    CHECK(wuqin_helloapikitrewrite_needed(15, true) == 0);
    CHECK(wuqin_helloapikitrewrite_needed(15, false) == 0);
    CHECK(wuqin_helloapikitrewrite_needed(UINT_MAX, true) == 0);
}

static void images(void) {
    const unsigned actions[] = {0, 1, 2, 3, 4, UINT_MAX};
    const unsigned long locations[] = {0, 1, 2, 3, 4, ULONG_MAX};
    const double bad[] = {0, -1, NAN, INFINITY, -INFINITY};
    for (size_t i = 0; i < sizeof(actions)/sizeof(*actions); ++i) {
        unsigned a = actions[i];
        for (size_t j = 0; j < sizeof(locations)/sizeof(*locations); ++j) {
            unsigned long at = locations[j];
            for (int api = 0; api <= 1; ++api) {
                bool expected = (at == 1 || at == 2) && (a == 0 || (a < 4 && api));
                CHECK(wuqin_helloapikitrewrite_validImage(a, at, 1170, 2532, api) == expected);
            }
        }
        for (size_t j = 0; j < sizeof(bad)/sizeof(*bad); ++j) {
            CHECK(!wuqin_helloapikitrewrite_validImage(a, 1, 270, bad[j], true));
            CHECK(!wuqin_helloapikitrewrite_validImage(a, 2, bad[j], 360, true));
        }
    }
}

static void taps(void) {
    double next = 0;
    CHECK(!wuqin_helloapikitrewrite_acceptTap(1, NULL));
    CHECK(!wuqin_helloapikitrewrite_acceptTap(NAN, &next));
    CHECK(!wuqin_helloapikitrewrite_acceptTap(INFINITY, &next));
    CHECK(!wuqin_helloapikitrewrite_acceptTap(-1, &next));
    CHECK(next == 0);
    CHECK(wuqin_helloapikitrewrite_acceptTap(20, &next));
    double edge = next;
    CHECK(edge == 20.45);
    for (unsigned i = 0; i < 45; ++i) {
        CHECK(!wuqin_helloapikitrewrite_acceptTap(20.0 + 0.01 * i, &next));
    }
    CHECK(next == edge);
    CHECK(wuqin_helloapikitrewrite_acceptTap(edge, &next));
    CHECK(!wuqin_helloapikitrewrite_acceptTap(edge, &next));
    CHECK(wuqin_helloapikitrewrite_acceptTap(1000, &next));
}

static void signatures(void) {
    const char *args[] = {"@", "@", "@", "Q", "@?"};
    const char *preset[] = {"@", "q"};
    CHECK(wuqin_helloapikitrewrite_types("B@@@Q?", 5, "B", args));
    CHECK(!wuqin_helloapikitrewrite_types("B@@@Q?", 5, "c", args));
    CHECK(!wuqin_helloapikitrewrite_types("B@@@Q?", 4, "B", args));
    CHECK(!wuqin_helloapikitrewrite_types("B@@@Q?", 6, "B", args));
    CHECK(!wuqin_helloapikitrewrite_types("B@@@Q?", 5, "B", NULL));
    args[4] = "@";
    CHECK(!wuqin_helloapikitrewrite_types("B@@@Q?", 5, "B", args));
    args[4] = "@?"; args[3] = "q";
    CHECK(!wuqin_helloapikitrewrite_types("B@@@Q?", 5, "B", args));
    CHECK(wuqin_helloapikitrewrite_types("v@q", 2, "v", preset));
    CHECK(!wuqin_helloapikitrewrite_types("v@Q", 2, "v", preset));
    CHECK(wuqin_helloapikitrewrite_types("@", 0, "@", NULL));
    CHECK(!wuqin_helloapikitrewrite_types("@", 0, "@?", NULL));
    CHECK(wuqin_helloapikitrewrite_types("v@@", 2, "v", args));
    CHECK(wuqin_helloapikitrewrite_types("v@", 1, "v", args));
    CHECK(!wuqin_helloapikitrewrite_types("v@@", 2, NULL, args));
    CHECK(!wuqin_helloapikitrewrite_types(NULL, 0, "v", NULL));
    CHECK(!wuqin_helloapikitrewrite_types("", 0, "v", NULL));
    args[1] = "";
    CHECK(!wuqin_helloapikitrewrite_types("v@@", 2, "v", args));
    args[1] = NULL;
    CHECK(!wuqin_helloapikitrewrite_types("v@@", 2, "v", args));
}

int main(void) {
    registry(); images(); taps(); signatures();
    printf("PASS: %u C assertions (registration, image, tap, ABI)\n", tests);
    return 0;
}
