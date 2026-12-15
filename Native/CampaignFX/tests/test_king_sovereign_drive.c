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

static int any_point_alpha(const NemsisDrivePoint *p, int count) {
    int i;
    for (i = 0; i < count; ++i) {
        if (p[i].alpha > 0.0f) return 1;
    }
    return 0;
}

static int any_shard_alpha(const NemsisDriveShard *p, int count) {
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
    NemsisDrivePoint lance_ring[NEMSIS_DRIVE_RING_POINTS];
    NemsisDrivePoint strands[NEMSIS_DRIVE_STRANDS * NEMSIS_DRIVE_STRAND_POINTS];
    NemsisDrivePoint rays[NEMSIS_DRIVE_RAYS];
    NemsisDrivePoint arcs[NEMSIS_DRIVE_ARCS * NEMSIS_DRIVE_ARC_SEGMENTS];
    NemsisDrivePoint scorch[NEMSIS_DRIVE_SCORCH_POINTS];
    NemsisDrivePoint flares[NEMSIS_DRIVE_FLARES];
    NemsisDrivePoint streaks[NEMSIS_DRIVE_SPARKS];
    NemsisDrivePoint crack_buf[NEMSIS_DRIVE_CRACKS * NEMSIS_DRIVE_CRACK_SEGMENTS];
    NemsisDrivePoint heat[NEMSIS_DRIVE_HEAT_STRANDS * NEMSIS_DRIVE_HEAT_POINTS];
    NemsisDrivePoint echoes[NEMSIS_DRIVE_ECHOES];
    NemsisDrivePoint pulses[NEMSIS_DRIVE_PULSE_RINGS * NEMSIS_DRIVE_PULSE_POINTS];
    NemsisDrivePoint shock[NEMSIS_DRIVE_SHOCK_POINTS];
    NemsisDriveParticle trails[NEMSIS_DRIVE_EMBERS * NEMSIS_DRIVE_EMBER_TRAIL];
    NemsisDriveShard shards[NEMSIS_DRIVE_SHARDS];
    NemsisDriveParticle pa[NEMSIS_DRIVE_MOTES];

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
    /* The head stays on the target through the withdrawal instead of shrinking into the staff. */
    assert(nemsis_drive_lance(&t, 39, 300.0, lance, NEMSIS_DRIVE_LANCE_POINTS));
    assert(fabsf(lance[NEMSIS_DRIVE_LANCE_POINTS - 1].x - 300.0f) < 0.01f);
    /* As the staff returns, the distance grows; the lance stretches back to match it. */
    assert(nemsis_drive_lance(&t, 50, 420.0, lance, NEMSIS_DRIVE_LANCE_POINTS));
    assert(fabsf(lance[NEMSIS_DRIVE_LANCE_POINTS - 1].x - 420.0f) < 0.01f);
    assert(lance[NEMSIS_DRIVE_LANCE_POINTS / 2].alpha > 0.0f);
    /* It lets go just before the king is home. */
    assert(nemsis_drive_lance(&t, 62, 420.0, lance, NEMSIS_DRIVE_LANCE_POINTS));
    assert(lance[NEMSIS_DRIVE_LANCE_POINTS / 2].alpha == 0.0f);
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

    /* Eased reach: zero before the advance, monotone during it, settled at contact. */
    {
        double r0 = -1.0, r10 = -1.0, r20 = -1.0, r30 = -1.0, r39 = -1.0;
        assert(nemsis_drive_reach(&t, 0, &r0) && r0 == 0.0);
        assert(nemsis_drive_reach(&t, 10, &r10) && r10 == 0.0);
        assert(nemsis_drive_reach(&t, 20, &r20) && r20 > 0.0 && r20 < 1.0);
        assert(nemsis_drive_reach(&t, 30, &r30) && r30 == 1.0);
        assert(nemsis_drive_reach(&t, 39, &r39) && r39 == 1.0);
        assert(r20 > r10);
        assert(!nemsis_drive_reach(&t, NAN, &r0));
    }

    /* Invalid inputs are rejected by every new sampler. */
    {
        NemsisDrivePoint pt[NEMSIS_DRIVE_RING_POINTS];
        NemsisDriveShard sh[NEMSIS_DRIVE_SHARDS];
        assert(!nemsis_drive_motes(&t, 0, 0.0, pa, NEMSIS_DRIVE_MOTES));
        assert(!nemsis_drive_motes(&t, 0, 300.0, pa, NEMSIS_DRIVE_MOTES + 1));
        assert(!nemsis_drive_ring(&t, 0, 300.0, pt, 4));
        assert(!nemsis_drive_filaments(&t, 0, 300.0, pt, NEMSIS_DRIVE_STRANDS + 1, 8));
        assert(!nemsis_drive_filaments(&t, 0, 300.0, pt, 1, 1));
        assert(!nemsis_drive_whip(&t, 0, 300.0, pt, 1));
        assert(!nemsis_drive_afterglow(&t, 0, INFINITY, pa, NEMSIS_DRIVE_AFTERGLOW));
        assert(!nemsis_drive_shards(&t, 0, 300.0, sh, NEMSIS_DRIVE_SHARDS + 1));
        assert(!nemsis_drive_rays(&t, NAN, 300.0, pt, NEMSIS_DRIVE_RAYS));
    }

    /* Motes gather at the staff and vanish at contact. */
    assert(nemsis_drive_motes(&t, 6, 300.0, pa, NEMSIS_DRIVE_MOTES));
    assert(any_alpha(pa, NEMSIS_DRIVE_MOTES));
    assert(nemsis_drive_motes(&t, 40, 300.0, pa, NEMSIS_DRIVE_MOTES));
    assert(!any_alpha(pa, NEMSIS_DRIVE_MOTES));

    /* Charge ring is visible while gathering and gone once the lance is out. */
    assert(nemsis_drive_ring(&t, 4, 300.0, lance_ring, NEMSIS_DRIVE_RING_POINTS));
    assert(any_point_alpha(lance_ring, NEMSIS_DRIVE_RING_POINTS));
    assert(nemsis_drive_ring(&t, 30, 300.0, lance_ring, NEMSIS_DRIVE_RING_POINTS));
    assert(!any_point_alpha(lance_ring, NEMSIS_DRIVE_RING_POINTS));

    /* Filaments: all strands are written and they fade after the return. */
    assert(nemsis_drive_filaments(&t, 25, 300.0, strands, NEMSIS_DRIVE_STRANDS, NEMSIS_DRIVE_STRAND_POINTS) == NEMSIS_DRIVE_STRANDS * NEMSIS_DRIVE_STRAND_POINTS);
    assert(any_point_alpha(strands, NEMSIS_DRIVE_STRANDS * NEMSIS_DRIVE_STRAND_POINTS));
    assert(nemsis_drive_filaments(&t, 100, 300.0, strands, NEMSIS_DRIVE_STRANDS, NEMSIS_DRIVE_STRAND_POINTS));
    assert(!any_point_alpha(strands, NEMSIS_DRIVE_STRANDS * NEMSIS_DRIVE_STRAND_POINTS));

    /* Whip: only after withdrawal begins, and it decays. */
    assert(nemsis_drive_whip(&t, 20, 300.0, lance_ring, NEMSIS_DRIVE_WHIP_POINTS));
    assert(!any_point_alpha(lance_ring, NEMSIS_DRIVE_WHIP_POINTS));
    assert(nemsis_drive_whip(&t, 45, 300.0, lance_ring, NEMSIS_DRIVE_WHIP_POINTS));
    assert(any_point_alpha(lance_ring, NEMSIS_DRIVE_WHIP_POINTS));

    /* Afterglow: a comet trail during the advance only. */
    assert(nemsis_drive_afterglow(&t, 5, 300.0, pa, NEMSIS_DRIVE_AFTERGLOW));
    assert(!any_alpha(pa, NEMSIS_DRIVE_AFTERGLOW));
    assert(nemsis_drive_afterglow(&t, 25, 300.0, pa, NEMSIS_DRIVE_AFTERGLOW));
    assert(any_alpha(pa, NEMSIS_DRIVE_AFTERGLOW));
    assert(nemsis_drive_afterglow(&t, 45, 300.0, pa, NEMSIS_DRIVE_AFTERGLOW));
    assert(!any_alpha(pa, NEMSIS_DRIVE_AFTERGLOW));

    /* Shards and rays are born at contact and die away. */
    assert(nemsis_drive_shards(&t, 29, 300.0, shards, NEMSIS_DRIVE_SHARDS));
    assert(!any_shard_alpha(shards, NEMSIS_DRIVE_SHARDS));
    assert(nemsis_drive_shards(&t, 33, 300.0, shards, NEMSIS_DRIVE_SHARDS));
    assert(any_shard_alpha(shards, NEMSIS_DRIVE_SHARDS));
    assert(nemsis_drive_rays(&t, 29, 300.0, rays, NEMSIS_DRIVE_RAYS));
    assert(!any_point_alpha(rays, NEMSIS_DRIVE_RAYS));
    assert(nemsis_drive_rays(&t, 32, 300.0, rays, NEMSIS_DRIVE_RAYS));
    assert(any_point_alpha(rays, NEMSIS_DRIVE_RAYS));
    assert(nemsis_drive_rays(&t, 60, 300.0, rays, NEMSIS_DRIVE_RAYS));
    assert(!any_point_alpha(rays, NEMSIS_DRIVE_RAYS));

    /* Embers follow the return curve and disappear by the end of the return. */
    assert(nemsis_drive_embers(&t, 120, 300.0, embers, NEMSIS_DRIVE_EMBERS));
    assert(!any_alpha(embers, NEMSIS_DRIVE_EMBERS));

    /* Gather arcs crackle only while the staff is charging. */
    assert(nemsis_drive_arcs(&t, 6, 300.0, arcs, NEMSIS_DRIVE_ARCS, NEMSIS_DRIVE_ARC_SEGMENTS) == NEMSIS_DRIVE_ARCS * NEMSIS_DRIVE_ARC_SEGMENTS);
    assert(any_point_alpha(arcs, NEMSIS_DRIVE_ARCS * NEMSIS_DRIVE_ARC_SEGMENTS));
    assert(nemsis_drive_arcs(&t, 30, 300.0, arcs, NEMSIS_DRIVE_ARCS, NEMSIS_DRIVE_ARC_SEGMENTS));
    assert(!any_point_alpha(arcs, NEMSIS_DRIVE_ARCS * NEMSIS_DRIVE_ARC_SEGMENTS));
    assert(!nemsis_drive_arcs(&t, 6, 300.0, arcs, NEMSIS_DRIVE_ARCS + 1, NEMSIS_DRIVE_ARC_SEGMENTS));
    assert(!nemsis_drive_arcs(&t, 6, 300.0, arcs, NEMSIS_DRIVE_ARCS, NEMSIS_DRIVE_ARC_SEGMENTS + 1));

    /* Energy beads ride the lance while it is out, and leave with it. */
    assert(nemsis_drive_beads(&t, 25, 300.0, pa, NEMSIS_DRIVE_BEADS));
    assert(any_alpha(pa, NEMSIS_DRIVE_BEADS));
    assert(nemsis_drive_beads(&t, 60, 300.0, pa, NEMSIS_DRIVE_BEADS));
    assert(!any_alpha(pa, NEMSIS_DRIVE_BEADS));

    /* Scorch burns in after contact and is gone by the end of the return. */
    assert(nemsis_drive_scorch(&t, 29, 300.0, scorch, NEMSIS_DRIVE_SCORCH_POINTS));
    assert(!any_point_alpha(scorch, NEMSIS_DRIVE_SCORCH_POINTS));
    assert(nemsis_drive_scorch(&t, 40, 300.0, scorch, NEMSIS_DRIVE_SCORCH_POINTS));
    assert(any_point_alpha(scorch, NEMSIS_DRIVE_SCORCH_POINTS));
    assert(nemsis_drive_scorch(&t, 100, 300.0, scorch, NEMSIS_DRIVE_SCORCH_POINTS));
    assert(!any_point_alpha(scorch, NEMSIS_DRIVE_SCORCH_POINTS));

    /* Lance flares flicker only while the lance is out. */
    assert(nemsis_drive_flares(&t, 20, 300.0, flares, NEMSIS_DRIVE_FLARES));
    assert(any_point_alpha(flares, NEMSIS_DRIVE_FLARES));
    assert(nemsis_drive_flares(&t, 5, 300.0, flares, NEMSIS_DRIVE_FLARES));
    assert(!any_point_alpha(flares, NEMSIS_DRIVE_FLARES));

    /* The second shock ring starts after the first contact frame and fades. */
    assert(nemsis_drive_shockwave(&t, 31, 300.0, shock, NEMSIS_DRIVE_SHOCK_POINTS));
    assert(!any_point_alpha(shock, NEMSIS_DRIVE_SHOCK_POINTS));
    assert(nemsis_drive_shockwave(&t, 36, 300.0, shock, NEMSIS_DRIVE_SHOCK_POINTS));
    assert(any_point_alpha(shock, NEMSIS_DRIVE_SHOCK_POINTS));
    assert(nemsis_drive_shockwave(&t, 60, 300.0, shock, NEMSIS_DRIVE_SHOCK_POINTS));
    assert(!any_point_alpha(shock, NEMSIS_DRIVE_SHOCK_POINTS));

    /* Spark streaks mirror the sparks: none before contact, present after. */
    assert(nemsis_drive_spark_streaks(&t, 25, 300.0, streaks, NEMSIS_DRIVE_SPARKS));
    assert(!any_point_alpha(streaks, NEMSIS_DRIVE_SPARKS));
    assert(nemsis_drive_spark_streaks(&t, 34, 300.0, streaks, NEMSIS_DRIVE_SPARKS));
    assert(any_point_alpha(streaks, NEMSIS_DRIVE_SPARKS));

    /* Ember trails: exact count, present while embers are in flight. */
    assert(!nemsis_drive_ember_trails(&t, 50, 300.0, trails, NEMSIS_DRIVE_EMBERS));
    assert(nemsis_drive_ember_trails(&t, 50, 300.0, trails, NEMSIS_DRIVE_EMBERS * NEMSIS_DRIVE_EMBER_TRAIL));
    assert(any_alpha(trails, NEMSIS_DRIVE_EMBERS * NEMSIS_DRIVE_EMBER_TRAIL));
    assert(nemsis_drive_ember_trails(&t, 118, 300.0, trails, NEMSIS_DRIVE_EMBERS * NEMSIS_DRIVE_EMBER_TRAIL));
    assert(!any_alpha(trails, NEMSIS_DRIVE_EMBERS * NEMSIS_DRIVE_EMBER_TRAIL));

    /* Kickup lifts from the feet during the advance only. */
    assert(nemsis_drive_kickup(&t, 8, 300.0, pa, NEMSIS_DRIVE_KICKUP));
    assert(!any_alpha(pa, NEMSIS_DRIVE_KICKUP));
    assert(nemsis_drive_kickup(&t, 24, 300.0, pa, NEMSIS_DRIVE_KICKUP));
    assert(any_alpha(pa, NEMSIS_DRIVE_KICKUP));

    /* Residue appears after contact and cools before the return ends. */
    assert(nemsis_drive_residue(&t, 25, 300.0, pa, NEMSIS_DRIVE_RESIDUE));
    assert(!any_alpha(pa, NEMSIS_DRIVE_RESIDUE));
    assert(nemsis_drive_residue(&t, 45, 300.0, pa, NEMSIS_DRIVE_RESIDUE));
    assert(any_alpha(pa, NEMSIS_DRIVE_RESIDUE));
    assert(nemsis_drive_residue(&t, 118, 300.0, pa, NEMSIS_DRIVE_RESIDUE));
    assert(!any_alpha(pa, NEMSIS_DRIVE_RESIDUE));

    /* Glints shimmer only while the lance is extended. */
    assert(nemsis_drive_glints(&t, 25, 300.0, pa, NEMSIS_DRIVE_GLINTS));
    assert(nemsis_drive_glints(&t, 45, 300.0, pa, NEMSIS_DRIVE_GLINTS));
    assert(!any_alpha(pa, NEMSIS_DRIVE_GLINTS));

    /* Wind streaks appear while the tip withdraws. */
    assert(nemsis_drive_wind(&t, 25, 300.0, flares, NEMSIS_DRIVE_WIND));
    assert(!any_point_alpha(flares, NEMSIS_DRIVE_WIND));
    assert(nemsis_drive_wind(&t, 36, 300.0, flares, NEMSIS_DRIVE_WIND));
    assert(any_point_alpha(flares, NEMSIS_DRIVE_WIND));

    /* Contact dust spreads after impact and is gone at the end of the return. */
    assert(nemsis_drive_contact_dust(&t, 29, 300.0, pa, NEMSIS_DRIVE_CONTACT_DUST));
    assert(!any_alpha(pa, NEMSIS_DRIVE_CONTACT_DUST));
    assert(nemsis_drive_contact_dust(&t, 38, 300.0, pa, NEMSIS_DRIVE_CONTACT_DUST));
    assert(any_alpha(pa, NEMSIS_DRIVE_CONTACT_DUST));

    /* Cracks grow after contact and fade out. */
    assert(nemsis_drive_cracks(&t, 30, 300.0, crack_buf, NEMSIS_DRIVE_CRACKS, NEMSIS_DRIVE_CRACK_SEGMENTS));
    assert(!any_point_alpha(crack_buf, NEMSIS_DRIVE_CRACKS * NEMSIS_DRIVE_CRACK_SEGMENTS));
    assert(nemsis_drive_cracks(&t, 40, 300.0, crack_buf, NEMSIS_DRIVE_CRACKS, NEMSIS_DRIVE_CRACK_SEGMENTS));
    assert(any_point_alpha(crack_buf, NEMSIS_DRIVE_CRACKS * NEMSIS_DRIVE_CRACK_SEGMENTS));
    assert(!nemsis_drive_cracks(&t, 40, 300.0, crack_buf, NEMSIS_DRIVE_CRACKS + 1, NEMSIS_DRIVE_CRACK_SEGMENTS));

    /* Heat shimmer hugs the lance only while it is extended. */
    assert(nemsis_drive_heat(&t, 25, 300.0, heat, NEMSIS_DRIVE_HEAT_STRANDS, NEMSIS_DRIVE_HEAT_POINTS) == NEMSIS_DRIVE_HEAT_STRANDS * NEMSIS_DRIVE_HEAT_POINTS);
    assert(any_point_alpha(heat, NEMSIS_DRIVE_HEAT_STRANDS * NEMSIS_DRIVE_HEAT_POINTS));
    assert(nemsis_drive_heat(&t, 5, 300.0, heat, NEMSIS_DRIVE_HEAT_STRANDS, NEMSIS_DRIVE_HEAT_POINTS));
    assert(!any_point_alpha(heat, NEMSIS_DRIVE_HEAT_STRANDS * NEMSIS_DRIVE_HEAT_POINTS));
    assert(!nemsis_drive_heat(&t, 25, 300.0, heat, NEMSIS_DRIVE_HEAT_STRANDS + 1, NEMSIS_DRIVE_HEAT_POINTS));

    /* Pre-charge pulses swell during the gather and vanish once the lance is out. */
    assert(nemsis_drive_pulses(&t, 6, 300.0, pulses, NEMSIS_DRIVE_PULSE_RINGS, NEMSIS_DRIVE_PULSE_POINTS));
    assert(any_point_alpha(pulses, NEMSIS_DRIVE_PULSE_RINGS * NEMSIS_DRIVE_PULSE_POINTS));
    assert(nemsis_drive_pulses(&t, 31, 300.0, pulses, NEMSIS_DRIVE_PULSE_RINGS, NEMSIS_DRIVE_PULSE_POINTS));
    assert(!any_point_alpha(pulses, NEMSIS_DRIVE_PULSE_RINGS * NEMSIS_DRIVE_PULSE_POINTS));

    /* Shed sparks leave the withdrawing tip, and they are gone before the return ends. */
    assert(nemsis_drive_shed(&t, 33, 300.0, pa, NEMSIS_DRIVE_SHED));
    assert(any_alpha(pa, NEMSIS_DRIVE_SHED));
    assert(nemsis_drive_shed(&t, 60, 300.0, pa, NEMSIS_DRIVE_SHED));
    assert(!any_alpha(pa, NEMSIS_DRIVE_SHED));

    /* Dust streaks kick back from the feet during the advance only. */
    assert(nemsis_drive_dust_streaks(&t, 20, 300.0, flares, NEMSIS_DRIVE_DUST_STREAKS));
    assert(any_point_alpha(flares, NEMSIS_DRIVE_DUST_STREAKS));
    assert(nemsis_drive_dust_streaks(&t, 45, 300.0, flares, NEMSIS_DRIVE_DUST_STREAKS));
    assert(!any_point_alpha(flares, NEMSIS_DRIVE_DUST_STREAKS));

    /* Debris is thrown only after contact, flies forward of the target and then fades. */
    assert(nemsis_drive_debris(&t, 29, 300.0, pa, NEMSIS_DRIVE_DEBRIS));
    assert(!any_alpha(pa, NEMSIS_DRIVE_DEBRIS));
    assert(nemsis_drive_debris(&t, 37, 300.0, pa, NEMSIS_DRIVE_DEBRIS));
    assert(any_alpha(pa, NEMSIS_DRIVE_DEBRIS));
    for (i = 0; i < NEMSIS_DRIVE_DEBRIS; ++i) {
        if (pa[i].alpha > 0.0f) assert(pa[i].x >= 300.0f - 0.01f);
    }
    assert(nemsis_drive_debris(&t, 60, 300.0, pa, NEMSIS_DRIVE_DEBRIS));
    assert(!any_alpha(pa, NEMSIS_DRIVE_DEBRIS));

    /* Afterimages trail the advance, follow the reach, and are gone once the lance withdraws. */
    assert(nemsis_drive_echoes(&t, 8, 300.0, echoes, NEMSIS_DRIVE_ECHOES));
    assert(!any_point_alpha(echoes, NEMSIS_DRIVE_ECHOES));
    assert(nemsis_drive_echoes(&t, 20, 300.0, echoes, NEMSIS_DRIVE_ECHOES));
    assert(any_point_alpha(echoes, NEMSIS_DRIVE_ECHOES));
    assert(echoes[0].x >= echoes[NEMSIS_DRIVE_ECHOES - 1].x && echoes[0].x <= 300.0f);
    assert(nemsis_drive_echoes(&t, 40, 300.0, echoes, NEMSIS_DRIVE_ECHOES));
    assert(!any_point_alpha(echoes, NEMSIS_DRIVE_ECHOES));
    assert(!nemsis_drive_echoes(&t, 20, 300.0, echoes, NEMSIS_DRIVE_ECHOES + 1));

    /* The sigil charges on the ground during the gather and is gone once the lance is out. */
    assert(nemsis_drive_sigil(&t, 16, 300.0, heat, NEMSIS_DRIVE_SIGIL_POINTS));
    assert(any_point_alpha(heat, NEMSIS_DRIVE_SIGIL_POINTS));
    assert(nemsis_drive_sigil(&t, 40, 300.0, heat, NEMSIS_DRIVE_SIGIL_POINTS));
    assert(!any_point_alpha(heat, NEMSIS_DRIVE_SIGIL_POINTS));
    assert(!nemsis_drive_sigil(&t, 16, 300.0, heat, NEMSIS_DRIVE_SIGIL_POINTS - 1));

    /* Judder is silent before contact, strongest just after it, and settled well before the return. */
    {
        double offset[2] = {9.0, 9.0};
        assert(nemsis_drive_judder(&t, 29, 300.0, offset));
        assert(offset[0] == 0.0 && offset[1] == 0.0);
        assert(nemsis_drive_judder(&t, 31, 300.0, offset));
        assert(fabs(offset[0]) > 0.0 && fabs(offset[0]) < 300.0 * 0.02);
        assert(nemsis_drive_judder(&t, 60, 300.0, offset));
        assert(offset[0] == 0.0 && offset[1] == 0.0);
        assert(!nemsis_drive_judder(&t, 31, 0.0, offset));
    }

    /* Whole-clip bounds for every new layer. */
    for (step = 0; step <= 1200; ++step) {
        double frame = step / 10.0;
        double r = -1.0;
        assert(nemsis_drive_reach(&t, frame, &r) && r >= 0.0 && r <= 1.0);
        assert(nemsis_drive_motes(&t, frame, 300.0, pa, NEMSIS_DRIVE_MOTES));
        for (i = 0; i < NEMSIS_DRIVE_MOTES; ++i) {
            assert(isfinite(pa[i].x) && isfinite(pa[i].y) && pa[i].alpha >= 0.0f && pa[i].alpha <= 1.0f && pa[i].size >= 0.0f);
        }
        assert(nemsis_drive_ring(&t, frame, 300.0, lance_ring, NEMSIS_DRIVE_RING_POINTS));
        for (i = 0; i < NEMSIS_DRIVE_RING_POINTS; ++i) {
            assert(isfinite(lance_ring[i].x) && isfinite(lance_ring[i].y) && lance_ring[i].alpha >= 0.0f && lance_ring[i].alpha <= 1.0f);
        }
        assert(nemsis_drive_filaments(&t, frame, 300.0, strands, NEMSIS_DRIVE_STRANDS, NEMSIS_DRIVE_STRAND_POINTS));
        for (i = 0; i < NEMSIS_DRIVE_STRANDS * NEMSIS_DRIVE_STRAND_POINTS; ++i) {
            assert(isfinite(strands[i].x) && isfinite(strands[i].y) && strands[i].width >= 0.0f);
            assert(strands[i].alpha >= 0.0f && strands[i].alpha <= 1.0f);
        }
        assert(nemsis_drive_whip(&t, frame, 300.0, lance_ring, NEMSIS_DRIVE_WHIP_POINTS));
        assert(nemsis_drive_afterglow(&t, frame, 300.0, pa, NEMSIS_DRIVE_AFTERGLOW));
        for (i = 0; i < NEMSIS_DRIVE_AFTERGLOW; ++i) {
            assert(isfinite(pa[i].x) && isfinite(pa[i].y) && pa[i].alpha >= 0.0f && pa[i].alpha <= 1.0f);
        }
        assert(nemsis_drive_shards(&t, frame, 300.0, shards, NEMSIS_DRIVE_SHARDS));
        for (i = 0; i < NEMSIS_DRIVE_SHARDS; ++i) {
            assert(isfinite(shards[i].x) && isfinite(shards[i].y) && isfinite(shards[i].angle) && shards[i].length >= 0.0f);
            assert(shards[i].alpha >= 0.0f && shards[i].alpha <= 1.0f);
        }
        assert(nemsis_drive_rays(&t, frame, 300.0, rays, NEMSIS_DRIVE_RAYS));
        for (i = 0; i < NEMSIS_DRIVE_RAYS; ++i) {
            assert(isfinite(rays[i].x) && isfinite(rays[i].y) && rays[i].width >= 0.0f);
            assert(rays[i].alpha >= 0.0f && rays[i].alpha <= 1.0f);
        }
        assert(nemsis_drive_heat(&t, frame, 300.0, heat, NEMSIS_DRIVE_HEAT_STRANDS, NEMSIS_DRIVE_HEAT_POINTS));
        assert(nemsis_drive_pulses(&t, frame, 300.0, pulses, NEMSIS_DRIVE_PULSE_RINGS, NEMSIS_DRIVE_PULSE_POINTS));
        assert(nemsis_drive_shed(&t, frame, 300.0, pa, NEMSIS_DRIVE_SHED));
        assert(nemsis_drive_dust_streaks(&t, frame, 300.0, flares, NEMSIS_DRIVE_DUST_STREAKS));
        assert(nemsis_drive_debris(&t, frame, 300.0, pa, NEMSIS_DRIVE_DEBRIS));
        assert(nemsis_drive_echoes(&t, frame, 300.0, echoes, NEMSIS_DRIVE_ECHOES));
        assert(nemsis_drive_sigil(&t, frame, 300.0, heat, NEMSIS_DRIVE_SIGIL_POINTS));
        {
            double offset[2];
            assert(nemsis_drive_judder(&t, frame, 300.0, offset) && isfinite(offset[0]) && isfinite(offset[1]));
        }
        for (i = 0; i < NEMSIS_DRIVE_HEAT_STRANDS * NEMSIS_DRIVE_HEAT_POINTS; ++i) {
            assert(isfinite(heat[i].x) && isfinite(heat[i].y) && heat[i].alpha >= 0.0f && heat[i].alpha <= 1.0f);
        }
        assert(nemsis_drive_flares(&t, frame, 300.0, flares, NEMSIS_DRIVE_FLARES));
        assert(nemsis_drive_shockwave(&t, frame, 300.0, shock, NEMSIS_DRIVE_SHOCK_POINTS));
        assert(nemsis_drive_spark_streaks(&t, frame, 300.0, streaks, NEMSIS_DRIVE_SPARKS));
        assert(nemsis_drive_ember_trails(&t, frame, 300.0, trails, NEMSIS_DRIVE_EMBERS * NEMSIS_DRIVE_EMBER_TRAIL));
        assert(nemsis_drive_kickup(&t, frame, 300.0, pa, NEMSIS_DRIVE_KICKUP));
        assert(nemsis_drive_residue(&t, frame, 300.0, pa, NEMSIS_DRIVE_RESIDUE));
        assert(nemsis_drive_glints(&t, frame, 300.0, pa, NEMSIS_DRIVE_GLINTS));
        assert(nemsis_drive_wind(&t, frame, 300.0, flares, NEMSIS_DRIVE_WIND));
        assert(nemsis_drive_contact_dust(&t, frame, 300.0, pa, NEMSIS_DRIVE_CONTACT_DUST));
        assert(nemsis_drive_cracks(&t, frame, 300.0, crack_buf, NEMSIS_DRIVE_CRACKS, NEMSIS_DRIVE_CRACK_SEGMENTS));
        for (i = 0; i < NEMSIS_DRIVE_EMBERS * NEMSIS_DRIVE_EMBER_TRAIL; ++i) {
            assert(isfinite(trails[i].x) && isfinite(trails[i].y) && trails[i].alpha >= 0.0f && trails[i].alpha <= 1.0f);
        }
        for (i = 0; i < NEMSIS_DRIVE_SHOCK_POINTS; ++i) {
            assert(isfinite(shock[i].x) && isfinite(shock[i].y) && shock[i].alpha >= 0.0f && shock[i].alpha <= 1.0f);
        }
        assert(nemsis_drive_arcs(&t, frame, 300.0, arcs, NEMSIS_DRIVE_ARCS, NEMSIS_DRIVE_ARC_SEGMENTS));
        for (i = 0; i < NEMSIS_DRIVE_ARCS * NEMSIS_DRIVE_ARC_SEGMENTS; ++i) {
            assert(isfinite(arcs[i].x) && isfinite(arcs[i].y) && arcs[i].alpha >= 0.0f && arcs[i].alpha <= 1.0f);
        }
        assert(nemsis_drive_beads(&t, frame, 300.0, pa, NEMSIS_DRIVE_BEADS));
        for (i = 0; i < NEMSIS_DRIVE_BEADS; ++i) {
            assert(isfinite(pa[i].x) && isfinite(pa[i].y) && pa[i].alpha >= 0.0f && pa[i].alpha <= 1.0f);
        }
        assert(nemsis_drive_scorch(&t, frame, 300.0, scorch, NEMSIS_DRIVE_SCORCH_POINTS));
        for (i = 0; i < NEMSIS_DRIVE_SCORCH_POINTS; ++i) {
            assert(isfinite(scorch[i].x) && isfinite(scorch[i].y) && scorch[i].width >= 0.0f);
            assert(scorch[i].alpha >= 0.0f && scorch[i].alpha <= 1.0f);
        }
    }

    printf("Sovereign Drive phase, lance, spark, ember and dust bounds passed\n");
    return 0;
}
