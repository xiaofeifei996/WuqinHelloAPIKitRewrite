#pragma once
#include <stdbool.h>
#include <stddef.h>
#include <string.h>

// Shared by the live adapters and the portable regression tests.
enum {
    WuqinHelloAPIKitRewriteCopySize,
    WuqinHelloAPIKitRewriteDescribe,
    WuqinHelloAPIKitRewriteOCR,
    WuqinHelloAPIKitRewriteTranslate,
    WuqinHelloAPIKitRewriteImageCount
};
enum {
    WuqinHelloAPIKitRewriteFull = 1,
    WuqinHelloAPIKitRewriteSelection = 2,
    WuqinHelloAPIKitRewriteBoth = 3
};

static inline unsigned wuqin_helloapikitrewrite_needed(unsigned registered, bool imageAPI) {
    const unsigned target = imageAPI ? (1u << WuqinHelloAPIKitRewriteImageCount) - 1u : 1u;
    return target & ~registered;
}

static inline bool wuqin_helloapikitrewrite_validImage(unsigned action, unsigned long location,
                                                      double w, double h, bool imageAPI) {
    if (action >= WuqinHelloAPIKitRewriteImageCount || !(w > 0 && h > 0) ||
        !__builtin_isfinite(w) || !__builtin_isfinite(h)) return false;
    if (location != WuqinHelloAPIKitRewriteFull && location != WuqinHelloAPIKitRewriteSelection)
        return false;
    return action == WuqinHelloAPIKitRewriteCopySize || imageAPI;
}

// One accepted tap = one post. Never use the return code as a UI signal.
static inline bool wuqin_helloapikitrewrite_acceptTap(double now, double *next) {
    if (!next || !__builtin_isfinite(now) || now < *next) return false;
    *next = now + 0.45;
    return true;
}

// B = iOS arm64 BOOL; ? = block (not an arbitrary object). q/Q are 64-bit integers.
static inline bool wuqin_helloapikitrewrite_type(const char *actual, char expected) {
    if (!actual || !*actual) return false;
    if (expected == '?') return strcmp(actual, "@?") == 0;
    return actual[0] == expected && actual[1] == '\0';
}

// A bad method encoding, unknown arity, missing final argument or JS-style
// forwarding object must not be invoked as a typed Objective-C entry point.
static inline bool wuqin_helloapikitrewrite_types(const char *sig, unsigned count,
                                                 const char *result, const char *const *arguments) {
    if (!sig || !*sig || strlen(sig + 1) != count ||
        !wuqin_helloapikitrewrite_type(result, sig[0])) return false;
    for (unsigned i = 0; i < count; ++i) {
        if (!arguments || !wuqin_helloapikitrewrite_type(arguments[i], sig[1 + i])) return false;
    }
    return true;
}
