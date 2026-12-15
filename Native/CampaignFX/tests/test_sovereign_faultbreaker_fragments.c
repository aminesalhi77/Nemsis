#include "../src/sovereign_faultbreaker_fragments.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>

static void check_bounds(const NemsisFaultFragment *p) {
    assert(isfinite(p->x) && isfinite(p->y));
    assert(isfinite(p->width) && isfinite(p->height));
    assert(isfinite(p->rotation) && isfinite(p->opacity) && isfinite(p->heat));
    assert(p->width >= 0.0f && p->width <= 100.0f);
    assert(p->height >= 0.0f && p->height <= 120.0f);
    assert(p->opacity >= 0.0f && p->opacity <= 1.0f);
    assert(p->heat >= 0.0f && p->heat <= 1.0f);
    assert(p->kind >= 0 && p->kind <= 2);
}

int main(void) {
    NemsisFaultFragment a, b;
    assert(!nemsis_fault_fragment_sample(-1, 20, 28, 38, 68, 400, &a));
    assert(!nemsis_fault_fragment_sample(NEMSIS_FAULT_FRAGMENT_COUNT, 20, 28, 38, 68, 400, &a));
    assert(!nemsis_fault_fragment_sample(0, NAN, 28, 38, 68, 400, &a));
    assert(!nemsis_fault_fragment_sample(0, 20, 28, 38, 68, INFINITY, &a));
    assert(!nemsis_fault_fragment_sample(0, 20, 28, 28, 68, 400, &a));
    assert(!nemsis_fault_fragment_sample(0, 20, 28, 38, 68, 0, &a));
    assert(!nemsis_fault_fragment_sample(0, 20, 28, 38, 68, 400, 0));

    for (int index = 0; index < NEMSIS_FAULT_FRAGMENT_COUNT; ++index) {
        for (int step = 0; step <= 680; ++step) {
            const double frame = step / 10.0;
            assert(nemsis_fault_fragment_sample(index, frame, 28, 38, 68, 400, &a));
            assert(nemsis_fault_fragment_sample(index, frame, 28, 38, 68, 400, &b));
            check_bounds(&a);
            assert(a.x == b.x && a.y == b.y && a.rotation == b.rotation);
            assert(a.opacity == b.opacity && a.heat == b.heat && a.kind == b.kind);
            if (index >= NEMSIS_FAULT_WAVE_ROCKS &&
                index < NEMSIS_FAULT_WAVE_ROCKS + NEMSIS_FAULT_TARGET_SHARDS && frame < 38.0) {
                assert(a.opacity == 0.0f);
            }
            if (frame < 28.0) assert(a.opacity == 0.0f);
        }
    }
    assert(nemsis_fault_fragment_sample(0, 34, 28, 38, 68, 400, &a));
    assert(a.opacity > 0.0f);
    assert(nemsis_fault_fragment_sample(16, 34, 28, 38, 68, 400, &b));
    assert(b.opacity == 0.0f);
    puts("Faultbreaker fragment bounds, deterministic seeking, and timing passed");
    return 0;
}
