#include "../src/king_sovereign_drive.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>

/* Authored Sovereign Drive clip after PL2: 120 frames at 24 fps. */
static NemsisDriveTiming clip(void) {
    NemsisDriveTiming t;
    t.fps = 24.0;
    t.travel_start = 11.0;
    t.impact = 30.0;
    t.recover = 39.0;
    t.trail_end = 34.0;
    t.return_end = 60.0;
    t.end = 120.0;
    return t;
}

static int any_alpha(const NemsisDriveParticle *p, int count) {
    int i;
    for (i = 0; i < count; ++i) {
        if (p[i].alpha > 0.0f) return 1;
    }
    return 0;
}

int main(void) {
    NemsisDriveTiming t = clip(), bad;
    NemsisDrivePhase p, q;
    NemsisDrivePoint lance[NEMSIS_DRIVE_LANCE_POINTS];
    NemsisDriveParticle sparks[NEMSIS_DRIVE_SPARKS];
    NemsisDriveParticle embers[NEMSIS_DRIVE_EMBERS];
    NemsisDriveParticle dust[NEMSIS_DRIVE_DUST];
    int step, i;

    /* Invalid timing and input is rejected. */
    assert(!nemsis_drive_phase(NULL, 0, &p));
    bad = t; bad.fps = 0.0; assert(!nemsis_drive_phase(&bad, 0, &p));
    bad = t; bad.travel_start = 30.0; assert(!nemsis_drive_phase(&bad, 0, &p));
    bad = t; bad.recover = 30.0; assert(!nemsis_drive_phase(&bad, 0, &p));
    bad = t; bad.return_end = 39.0; assert(!nemsis_drive_phase(&bad, 0, &p));
    bad = t; bad.end = 60.0; assert(!nemsis_drive_phase(&bad, 0, &p));
    assert(!nemsis_drive_phase(&t, NAN, &p));
    assert(!nemsis_drive_phase(&t, 0, NULL));
    assert(!nemsis_drive_lance(&t, 0, 0.0, lance, NEMSIS_DRIVE_LANCE_POINTS));
    assert(!nemsis_drive_lance(&t, 0, 300.0, lance, 1));
    assert(!nemsis_drive_lance(&t, 0, 300.0, lance, NEMSIS_DRIVE_LANCE_POINTS + 1));
    assert(!nemsis_drive_sparks(&t, 0, 300.0, sparks, 0));
    assert(!nemsis_drive_embers(&t, 0, INFINITY, embers, 4));
    assert(!nemsis_drive_dust(&t, 0, 300.0, dust, NEMSIS_DRIVE_DUST + 1));

    /* Phase order: gather, advance, contact, withdraw, return, dissolve. */
    assert(nemsis_drive_phase(&t, 5, &p) && p.gather > 0.0f && p.drive == 0.0f && p.contact == 0.0f);
    assert(nemsis_drive_phase(&t, 20, &p) && p.drive > 0.0f && p.drive < 1.0f && p.contact == 0.0f && p.flash == 0.0f);
    assert(nemsis_drive_phase(&t, 30, &p) && p.drive == 1.0f && p.contact > 0.9f && p.flash > 0.9f);
    assert(nemsis_drive_phase(&t, 39, &p) && p.retract == 1.0f && p.contact == 0.0f);
    assert(nemsis_drive_phase(&t, 45, &p) && p.ember > 0.0f);
    assert(nemsis_drive_phase(&t, 60, &p) && p.fade == 0.0f);
    assert(nemsis_drive_phase(&t, 90, &p) && p.fade > 0.0f && p.fade < 1.0f);
    assert(nemsis_drive_phase(&t, 120, &p) && p.fade == 1.0f);

    /* Lance: staff at the origin, head reaches the contact and then withdraws. */
    assert(nemsis_drive_lance(&t, 0, 300.0, lance, NEMSIS_DRIVE_LANCE_POINTS));
    assert(lance[NEMSIS_DRIVE_LANCE_POINTS - 1].x == 0.0f);
    assert(nemsis_drive_lance(&t, 30, 300.0, lance, NEMSIS_DRIVE_LANCE_POINTS));
    assert(fabsf(lance[NEMSIS_DRIVE_LANCE_POINTS - 1].x - 300.0f) < 0.01f);
    assert(nemsis_drive_lance(&t, 39, 300.0, lance, NEMSIS_DRIVE_LANCE_POINTS));
    assert(lance[NEMSIS_DRIVE_LANCE_POINTS - 1].x < 60.0f);
    assert(nemsis_drive_lance(&t, 90, 300.0, lance, NEMSIS_DRIVE_LANCE_POINTS));
    assert(lance[NEMSIS_DRIVE_LANCE_POINTS / 2].alpha == 0.0f);

    /* Sparks only appear at or after contact. */
    assert(nemsis_drive_sparks(&t, 25, 300.0, sparks, NEMSIS_DRIVE_SPARKS));
    assert(!any_alpha(sparks, NEMSIS_DRIVE_SPARKS));
    assert(nemsis_drive_sparks(&t, 33, 300.0, sparks, NEMSIS_DRIVE_SPARKS));
    assert(any_alpha(sparks, NEMSIS_DRIVE_SPARKS));

    /* Embers wait for contact, then drift along the return. */
    assert(nemsis_drive_embers(&t, 25, 300.0, embers, NEMSIS_DRIVE_EMBERS));
    assert(!any_alpha(embers, NEMSIS_DRIVE_EMBERS));
    assert(nemsis_drive_embers(&t, 50, 300.0, embers, NEMSIS_DRIVE_EMBERS));
    assert(any_alpha(embers, NEMSIS_DRIVE_EMBERS));

    /* Dust is absent before the advance and appears behind the feet afterwards. */
    assert(nemsis_drive_dust(&t, 5, 300.0, dust, NEMSIS_DRIVE_DUST));
    assert(!any_alpha(dust, NEMSIS_DRIVE_DUST));
    assert(nemsis_drive_dust(&t, 22, 300.0, dust, NEMSIS_DRIVE_DUST));
    assert(any_alpha(dust, NEMSIS_DRIVE_DUST));
    for (i = 0; i < NEMSIS_DRIVE_DUST; ++i) assert(dust[i].x <= 0.0f);

    /* Determinism and bounds over the whole clip in small steps. */
    for (step = 0; step <= 1200; ++step) {
        double frame = step / 10.0;
        assert(nemsis_drive_phase(&t, frame, &p));
        assert(nemsis_drive_phase(&t, frame, &q));
        assert(p.drive == q.drive && p.retract == q.retract && p.fade == q.fade && p.flash == q.flash);
        assert(p.gather >= 0.0f && p.gather <= 1.0f && p.drive >= 0.0f && p.drive <= 1.0f);
        assert(p.contact >= 0.0f && p.contact <= 1.0f && p.retract >= 0.0f && p.retract <= 1.0f);
        assert(p.ember >= 0.0f && p.ember <= 1.0f && p.fade >= 0.0f && p.fade <= 1.0f);
        assert(nemsis_drive_lance(&t, frame, 300.0, lance, NEMSIS_DRIVE_LANCE_POINTS));
        for (i = 0; i < NEMSIS_DRIVE_LANCE_POINTS; ++i) {
            assert(isfinite(lance[i].x) && isfinite(lance[i].y) && isfinite(lance[i].width));
            assert(lance[i].width >= 0.0f && lance[i].alpha >= 0.0f && lance[i].alpha <= 1.0f);
        }
        assert(nemsis_drive_sparks(&t, frame, 300.0, sparks, NEMSIS_DRIVE_SPARKS));
        for (i = 0; i < NEMSIS_DRIVE_SPARKS; ++i) {
            assert(isfinite(sparks[i].x) && isfinite(sparks[i].y) && isfinite(sparks[i].size));
            assert(sparks[i].alpha >= 0.0f && sparks[i].alpha <= 1.0f && sparks[i].size >= 0.0f);
        }
        assert(nemsis_drive_embers(&t, frame, 300.0, embers, NEMSIS_DRIVE_EMBERS));
        for (i = 0; i < NEMSIS_DRIVE_EMBERS; ++i) {
            assert(isfinite(embers[i].x) && isfinite(embers[i].y));
            assert(embers[i].alpha >= 0.0f && embers[i].alpha <= 1.0f);
        }
        assert(nemsis_drive_dust(&t, frame, 300.0, dust, NEMSIS_DRIVE_DUST));
        for (i = 0; i < NEMSIS_DRIVE_DUST; ++i) {
            assert(isfinite(dust[i].x) && isfinite(dust[i].y) && isfinite(dust[i].size));
            assert(dust[i].alpha >= 0.0f && dust[i].alpha <= 1.0f);
        }
    }

    printf("Sovereign Drive phase, lance, spark, ember and dust bounds passed\n");
    return 0;
}
