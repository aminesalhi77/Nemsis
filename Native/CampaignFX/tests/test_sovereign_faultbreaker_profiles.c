#include "../src/sovereign_faultbreaker_profiles.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>

int main(void) {
    NemsisFaultProfile p, q;
    assert(!nemsis_fault_profile_get(-1, &p));
    assert(!nemsis_fault_profile_get(NEMSIS_FAULT_PROFILE_COUNT, &p));
    assert(!nemsis_fault_profile_get(0, NULL));
    assert(!nemsis_fault_profile_for_fragment(-1, 100.0, &p));
    assert(!nemsis_fault_profile_for_fragment(46, 100.0, &p));
    assert(!nemsis_fault_profile_for_fragment(0, NAN, &p));
    assert(!nemsis_fault_profile_for_fragment(0, 0, &p));
    for (int i = 0; i < NEMSIS_FAULT_PROFILE_COUNT; ++i) {
        assert(nemsis_fault_profile_get(i, &p));
        assert(isfinite(p.tip_lean) && p.tip_lean >= -0.30f && p.tip_lean <= 0.30f);
        assert(p.left_shoulder >= 0.10f && p.left_shoulder <= 0.35f);
        assert(p.right_shoulder >= 0.08f && p.right_shoulder <= 0.33f);
        assert(p.facet_x >= -0.12f && p.facet_x <= 0.12f);
        assert(p.facet_y >= 0.32f && p.facet_y <= 0.57f);
        assert(p.facet_light >= 0.65f && p.facet_light <= 1.0f);
    }
    for (int i = 0; i < 46; ++i) {
        assert(nemsis_fault_profile_for_fragment(i, 400.0, &p));
        assert(nemsis_fault_profile_for_fragment(i, 400.0, &q));
        assert(p.tip_lean == q.tip_lean && p.facet_y == q.facet_y);
    }
    assert(nemsis_fault_profile_get(0, &p));
    assert(nemsis_fault_profile_get(1, &q));
    assert(p.tip_lean != q.tip_lean && p.facet_y != q.facet_y);
    puts("Faultbreaker authored profile bounds and deterministic selection passed");
    return 0;
}
