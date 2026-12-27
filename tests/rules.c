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

static void urls(void) {
    const char *good[] = {"prefs://root=shellx_hello", "prefs:root=shellx_hello"};
    const char *bad[] = {"prefs://root=shellx_area", "prefs://root=shellx_full",
        "prefs://root=shellx_freeze", "prefs://root=shellx_HELLO", "prefs://ROOT=shellx_hello",
        "prefs://root=shellx_hello?x", "prefs://root=shellx_hello#", "prefs:/root=shellx_hello",
        "prefs://root=shellx_hello&root=shellx_hello", "prefs://root=shellx%5Fhello",
        "prefs://root=shellx_hello/", "prefs://root=shellx_hello ", "https://root=shellx_hello"};
    CHECK(!strcmp(WuqinHelloAPIKitRewriteCommandURL, good[0]));
    CHECK(!wuqin_helloapikitrewrite_matchesURL(NULL, strlen(good[0])));
    for (size_t i = 0; i < sizeof(bad)/sizeof(*bad); ++i)
        CHECK(!wuqin_helloapikitrewrite_matchesURL(bad[i], strlen(bad[i])));
    CHECK(!strcmp(WuqinHelloAPIKitRewriteCJTURLString, "ntonia://cjt"));
    for (size_t i = 0; i < 2; ++i) {
        size_t n = strlen(good[i]);
        char sample[64];
        for (unsigned mask = 0; mask < 32; ++mask) {
            memcpy(sample, good[i], n);
            for (int j = 0; j < 5; ++j) if (mask & (1u << j)) sample[j] -= 'a' - 'A';
            CHECK(wuqin_helloapikitrewrite_matchesURL(sample, n));
        }
        for (size_t j = 0; j < n; ++j) {
            CHECK(!wuqin_helloapikitrewrite_matchesURL(good[i], j));
            memcpy(sample, good[i], n);
            sample[j] = '\0';
            CHECK(!wuqin_helloapikitrewrite_matchesURL(sample, n));
            sample[j] = '%';
            CHECK(!wuqin_helloapikitrewrite_matchesURL(sample, n));
        }
        CHECK(!wuqin_helloapikitrewrite_matchesURL(good[i], n + 1));
    }
}

int main(void) {
    registry(); images(); taps(); signatures(); urls();
    printf("PASS: %u C assertions (registration, image, tap, ABI, URLs)\n", tests);
    return 0;
}
