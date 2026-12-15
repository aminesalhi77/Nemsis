#include "../src/king_royal_eclipse.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>

/* Timing mirrors the authored clip: release 18, impact 30, sustain 72, 120 frames at 24 fps. */
#define FPS 24.0
#define REL 18.0
#define IMP 30.0
#define SUS 72.0
#define END 120.0

static void check_phase_ranges(const NemsisKingPhase *p) {
    assert(p->charge >= 0.0f && p->charge <= 1.0f);
    assert(p->seal >= 0.0f && p->seal <= 1.0f);
    assert(p->reach >= 0.0f && p->reach <= 1.0f);
    assert(p->contact >= 0.0f && p->contact <= 1.0f);
    assert(p->body >= 0.0f && p->body <= 1.0f);
    assert(p->fade >= 0.0f && p->fade <= 1.0f);
    assert(p->pulse >= 0.0f && p->pulse <= 1.0f);
}

int main(void) {
    NemsisKingPhase p, q;
    NemsisKingPoint points[NEMSIS_KING_MAX_STREAM];
    NemsisKingShard shards[NEMSIS_KING_MAX_SHARDS];
    NemsisKingMote motes[NEMSIS_KING_MAX_MOTES];
    int step, i;

    /* Invalid input is rejected without writing usable samples. */
    assert(!nemsis_king_phase(NAN, FPS, REL, IMP, SUS, END, &p));
    assert(!nemsis_king_phase(0, 0.0, REL, IMP, SUS, END, &p));
    assert(!nemsis_king_phase(0, FPS, 0.0, IMP, SUS, END, &p));
    assert(!nemsis_king_phase(0, FPS, REL, REL, SUS, END, &p));
    assert(!nemsis_king_phase(0, FPS, REL, IMP, IMP - 1.0, END, &p));
    assert(!nemsis_king_phase(0, FPS, REL, IMP, SUS, SUS, &p));
    assert(!nemsis_king_phase(0, FPS, REL, IMP, SUS, END, 0));
    assert(!nemsis_king_stream(0, FPS, REL, IMP, SUS, END, 0.5, points, 36));
    assert(!nemsis_king_stream(0, FPS, REL, IMP, SUS, END, 400.0, points, 1));
    assert(!nemsis_king_stream(0, FPS, REL, IMP, SUS, END, 400.0, points, NEMSIS_KING_MAX_STREAM + 1));
    assert(!nemsis_king_shards(0, FPS, REL, IMP, SUS, END, INFINITY, shards, 8));
    assert(!nemsis_king_shards(0, FPS, REL, IMP, SUS, END, 400.0, shards, NEMSIS_KING_MAX_SHARDS + 1));
    assert(!nemsis_king_motes(0, FPS, REL, IMP, SUS, END, 400.0, motes, 0));

    /* Phase order: charge before release, travel before contact, hold then dissolve. */
    assert(nemsis_king_phase(10, FPS, REL, IMP, SUS, END, &p));
    assert(p.charge > 0.0f && p.charge < 1.0f && p.reach == 0.0f && p.contact == 0.0f && p.body == 0.0f);
    assert(nemsis_king_phase(24, FPS, REL, IMP, SUS, END, &p));
    assert(p.reach > 0.0f && p.reach < 1.0f && p.body > 0.0f && p.contact == 0.0f);
    assert(nemsis_king_phase(30, FPS, REL, IMP, SUS, END, &p));
    assert(p.reach == 1.0f && p.contact > 0.9f);
    assert(nemsis_king_phase(50, FPS, REL, IMP, SUS, END, &p));
    assert(p.contact == 0.0f && p.seal > 0.0f && p.body > 0.0f);
    assert(nemsis_king_phase(60, FPS, REL, IMP, SUS, END, &p));
    assert(p.fade == 0.0f && p.body > 0.0f);
    assert(nemsis_king_phase(100, FPS, REL, IMP, SUS, END, &p));
    assert(p.body == 0.0f && p.fade > 0.0f && p.fade < 1.0f);
    assert(nemsis_king_phase(120, FPS, REL, IMP, SUS, END, &p));
    assert(p.fade == 1.0f && p.body == 0.0f && p.seal == 0.0f);

    /* Seal opens after release and is gone by the dissolve. */
    assert(nemsis_king_phase(20, FPS, REL, IMP, SUS, END, &p) && p.seal > 0.0f);
    assert(nemsis_king_phase(60, FPS, REL, IMP, SUS, END, &p) && p.seal == 0.0f);

    /* Determinism and bounds over the whole clip in small steps. */
    for (step = 0; step <= 1200; ++step) {
        double frame = step / 10.0;
        assert(nemsis_king_phase(frame, FPS, REL, IMP, SUS, END, &p));
        assert(nemsis_king_phase(frame, FPS, REL, IMP, SUS, END, &q));
        assert(p.reach == q.reach && p.body == q.body && p.pulse == q.pulse && p.seal == q.seal);
        check_phase_ranges(&p);
        assert(nemsis_king_stream(frame, FPS, REL, IMP, SUS, END, 400.0, points, NEMSIS_KING_MAX_STREAM));
        for (i = 0; i < NEMSIS_KING_MAX_STREAM; ++i) {
            assert(isfinite(points[i].x) && isfinite(points[i].y) && isfinite(points[i].width) && isfinite(points[i].alpha));
            assert(points[i].width >= 0.0f && points[i].alpha >= 0.0f && points[i].alpha <= 1.0f);
            assert(points[i].x >= -0.001f && points[i].x <= 401.0f);
        }
        assert(nemsis_king_shards(frame, FPS, REL, IMP, SUS, END, 400.0, shards, NEMSIS_KING_MAX_SHARDS));
        for (i = 0; i < NEMSIS_KING_MAX_SHARDS; ++i) {
            assert(isfinite(shards[i].x) && isfinite(shards[i].y) && isfinite(shards[i].angle) && isfinite(shards[i].size));
            assert(shards[i].size >= 0.0f && shards[i].alpha >= 0.0f && shards[i].alpha <= 1.0f);
        }
        assert(nemsis_king_motes(frame, FPS, REL, IMP, SUS, END, 400.0, motes, NEMSIS_KING_MAX_MOTES));
        for (i = 0; i < NEMSIS_KING_MAX_MOTES; ++i) {
            assert(isfinite(motes[i].x) && isfinite(motes[i].y) && isfinite(motes[i].size));
            assert(motes[i].alpha >= 0.0f && motes[i].alpha <= 1.0f);
        }
    }

    /* The stream is anchored at the staff and reaches the target only at contact. */
    assert(nemsis_king_stream(30, FPS, REL, IMP, SUS, END, 400.0, points, NEMSIS_KING_MAX_STREAM));
    assert(fabsf(points[0].x) < 0.001f && fabsf(points[0].y) < 0.001f);
    assert(points[NEMSIS_KING_MAX_STREAM - 1].x > 399.0f);
    assert(nemsis_king_stream(18, FPS, REL, IMP, SUS, END, 400.0, points, NEMSIS_KING_MAX_STREAM));
    assert(points[NEMSIS_KING_MAX_STREAM - 1].alpha == 0.0f || points[NEMSIS_KING_MAX_STREAM - 1].x <= 0.001f);

    /* Shards and motes must be dormant before release. */
    assert(nemsis_king_shards(10, FPS, REL, IMP, SUS, END, 400.0, shards, NEMSIS_KING_MAX_SHARDS));
    for (i = 0; i < NEMSIS_KING_MAX_SHARDS; ++i) assert(shards[i].alpha == 0.0f);
    assert(nemsis_king_motes(0, FPS, REL, IMP, SUS, END, 400.0, motes, NEMSIS_KING_MAX_MOTES));
    for (i = 0; i < NEMSIS_KING_MAX_MOTES; ++i) assert(motes[i].alpha == 0.0f);

    printf("Royal Eclipse timing, stream, shard and mote bounds passed\n");
    return 0;
}
