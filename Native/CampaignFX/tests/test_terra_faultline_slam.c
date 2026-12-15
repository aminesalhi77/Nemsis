/* Offline checks for the Terra Faultline Slam samplers (PL4).
 * Build and run (ASan and UBSan):
 *   cc -std=c11 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined \
 *      -fno-sanitize-recover=all src/terra_faultline_slam.c \
 *      tests/test_terra_faultline_slam.c -o /tmp/terra_test -lm && /tmp/terra_test
 */
#include "../src/terra_faultline_slam.h"

#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static int failures = 0;

static void check(int condition, const char *message) {
    if (!condition) {
        fprintf(stderr, "FAIL: %s\n", message);
        failures++;
    }
}

static NemsisTerraTiming timing(void) {
    NemsisTerraTiming t;
    t.fps = 24.0;
    t.release = 15.0;
    t.impact = 24.0;
    t.end = 52.0;
    return t;
}

static int finite_point(const NemsisTerraPoint *p) {
    return isfinite(p->x) && isfinite(p->y) && isfinite(p->width) && isfinite(p->alpha) && p->alpha >= 0.0f && p->alpha <= 1.0f;
}

int main(void) {
    NemsisTerraTiming t = timing();
    NemsisTerraPoint points[NEMSIS_TERRA_FISSURE_LINES * NEMSIS_TERRA_FISSURE_POINTS];
    NemsisTerraPoint ridge[NEMSIS_TERRA_RIDGE_POINTS];
    NemsisTerraShard chunks[NEMSIS_TERRA_CHUNKS];
    NemsisTerraShard teeth[NEMSIS_TERRA_TEETH];
    NemsisTerraParticle dust[NEMSIS_TERRA_DUST];
    NemsisTerraPoint shock[NEMSIS_TERRA_SHOCK_RINGS * NEMSIS_TERRA_SHOCK_POINTS];
    NemsisTerraLight lights[NEMSIS_TERRA_LIGHTS];
    NemsisTerraPoint again[NEMSIS_TERRA_FISSURE_LINES * NEMSIS_TERRA_FISSURE_POINTS];
    int i;

    /* Rejected input: NULL pointers, bad counts, bad timing, bad distance, bad frame. */
    check(!nemsis_terra_fissures(NULL, 30.0, 300.0, points, 6, 14), "NULL timing must be rejected");
    check(!nemsis_terra_fissures(&t, 30.0, 300.0, NULL, 6, 14), "NULL output must be rejected");
    check(!nemsis_terra_fissures(&t, 30.0, 300.0, points, 0, 14), "zero lines must be rejected");
    check(!nemsis_terra_ridge(&t, 30.0, 300.0, ridge, 1), "a one-point ridge must be rejected");
    check(!nemsis_terra_chunks(&t, 30.0, 0.0, chunks, NEMSIS_TERRA_CHUNKS), "zero distance must be rejected");
    check(!nemsis_terra_teeth(&t, 30.0, 6000.0, teeth, NEMSIS_TERRA_TEETH), "distance above the cap must be rejected");
    check(!nemsis_terra_dust(&t, NAN, 300.0, dust, NEMSIS_TERRA_DUST), "a NaN frame must be rejected");
    check(!nemsis_terra_shock(&t, -1.0, 300.0, shock, NEMSIS_TERRA_SHOCK_RINGS, NEMSIS_TERRA_SHOCK_POINTS), "a negative frame must be rejected");
    check(!nemsis_terra_lights(&t, 30.0, 300.0, lights, 2), "a short light buffer must be rejected");
    {
        NemsisTerraTiming bad = t;
        bad.impact = bad.release;
        check(!nemsis_terra_teeth(&bad, 30.0, 300.0, teeth, NEMSIS_TERRA_TEETH), "impact not after release must be rejected");
        bad = t;
        bad.end = bad.impact;
        check(!nemsis_terra_dust(&bad, 30.0, 300.0, dust, NEMSIS_TERRA_DUST), "end not after impact must be rejected");
        bad = t;
        bad.fps = 0.0;
        check(!nemsis_terra_fissures(&bad, 30.0, 300.0, points, 6, 14), "zero fps must be rejected");
    }

    /* Before release: no wave, no ridge, no shock, no teeth, no chunks. */
    check(nemsis_terra_ridge(&t, 5.0, 300.0, ridge, NEMSIS_TERRA_RIDGE_POINTS), "ridge accepts a pre-release frame");
    for (i = 0; i < NEMSIS_TERRA_RIDGE_POINTS; ++i) check(ridge[i].alpha == 0.0f, "ridge is hidden before release");
    check(nemsis_terra_shock(&t, 5.0, 300.0, shock, NEMSIS_TERRA_SHOCK_RINGS, NEMSIS_TERRA_SHOCK_POINTS), "shock accepts a pre-release frame");
    for (i = 0; i < NEMSIS_TERRA_SHOCK_RINGS * NEMSIS_TERRA_SHOCK_POINTS; ++i) check(shock[i].alpha == 0.0f, "shock is hidden before contact");
    check(nemsis_terra_teeth(&t, 5.0, 300.0, teeth, NEMSIS_TERRA_TEETH), "teeth accept a pre-release frame");
    for (i = 0; i < NEMSIS_TERRA_TEETH; ++i) check(teeth[i].length == 0.0f && teeth[i].alpha == 0.0f, "teeth are hidden before the wave arrives");
    check(nemsis_terra_fissures(&t, 5.0, 300.0, points, 6, 14), "fissures accept a pre-release frame");
    for (i = 0; i < NEMSIS_TERRA_FISSURE_LINES * NEMSIS_TERRA_FISSURE_POINTS; ++i) check(points[i].alpha == 0.0f, "cracks are closed before release");

    /* Mid-travel: the ridge is visible, and cracks behind the front are open. */
    check(nemsis_terra_ridge(&t, 20.0, 300.0, ridge, NEMSIS_TERRA_RIDGE_POINTS), "ridge samples mid-travel");
    {
        int seen = 0;
        for (i = 0; i < NEMSIS_TERRA_RIDGE_POINTS; ++i) if (ridge[i].alpha > 0.0f) seen = 1;
        check(seen, "ridge is visible while the wave travels");
    }
    check(nemsis_terra_fissures(&t, 20.0, 300.0, points, 6, 14), "fissures sample mid-travel");
    {
        int open = 0, closed = 0;
        int j;
        for (j = 0; j < NEMSIS_TERRA_FISSURE_POINTS; ++j) {
            /* Line 0, point j: x grows with j, so the early points should be open. */
            if (points[j].alpha > 0.0f) open++;
            else closed++;
        }
        check(open > 0 && closed > 0, "cracks open from the origin toward the front");
    }

    /* At contact: the shock opens and the teeth are at full height. */
    check(nemsis_terra_shock(&t, 24.0, 300.0, shock, NEMSIS_TERRA_SHOCK_RINGS, NEMSIS_TERRA_SHOCK_POINTS), "shock samples at contact");
    {
        int seen = 0;
        for (i = 0; i < NEMSIS_TERRA_SHOCK_POINTS; ++i) if (shock[i].alpha > 0.0f) seen = 1;
        check(seen, "shock is visible at contact");
    }
    check(nemsis_terra_lights(&t, 24.0, 300.0, lights, NEMSIS_TERRA_LIGHTS), "lights sample at contact");
    check(lights[1].strength > 0.5f, "contact light is bright at impact");

    /* After contact: the ridge is gone and the shock has faded. */
    check(nemsis_terra_ridge(&t, 40.0, 300.0, ridge, NEMSIS_TERRA_RIDGE_POINTS), "ridge samples after contact");
    for (i = 0; i < NEMSIS_TERRA_RIDGE_POINTS; ++i) check(ridge[i].alpha == 0.0f, "ridge is gone after contact");
    check(nemsis_terra_shock(&t, 50.0, 300.0, shock, NEMSIS_TERRA_SHOCK_RINGS, NEMSIS_TERRA_SHOCK_POINTS), "shock samples late");
    for (i = 0; i < NEMSIS_TERRA_SHOCK_POINTS; ++i) check(shock[i].alpha < 0.05f, "shock has faded by clip end");

    /* Clip end: everything is quiet. */
    check(nemsis_terra_dust(&t, 52.0, 300.0, dust, NEMSIS_TERRA_DUST), "dust samples at clip end");
    for (i = 0; i < NEMSIS_TERRA_DUST; ++i) check(dust[i].alpha == 0.0f, "dust is gone at clip end");
    check(nemsis_terra_lights(&t, 52.0, 300.0, lights, NEMSIS_TERRA_LIGHTS), "lights sample at clip end");
    check(lights[1].strength == 0.0f, "contact light is out at clip end");

    /* Bounds: every value finite, alpha in 0..1, across the clip and a range of distances. */
    {
        double distances[3] = {12.0, 300.0, 4000.0};
        int d;
        for (d = 0; d < 3; ++d) {
            double frame;
            for (frame = 0.0; frame <= 52.0; frame += 0.5) {
                int j;
                check(nemsis_terra_fissures(&t, frame, distances[d], points, 6, 14), "fissures stay valid across the clip");
                for (j = 0; j < 6 * 14; ++j) check(finite_point(&points[j]), "fissure values stay finite and in range");
                check(nemsis_terra_shock(&t, frame, distances[d], shock, NEMSIS_TERRA_SHOCK_RINGS, NEMSIS_TERRA_SHOCK_POINTS), "shock stays valid across the clip");
                for (j = 0; j < NEMSIS_TERRA_SHOCK_RINGS * NEMSIS_TERRA_SHOCK_POINTS; ++j) check(finite_point(&shock[j]), "shock values stay finite and in range");
                check(nemsis_terra_chunks(&t, frame, distances[d], chunks, NEMSIS_TERRA_CHUNKS), "chunks stay valid across the clip");
                for (j = 0; j < NEMSIS_TERRA_CHUNKS; ++j) check(isfinite(chunks[j].y) && chunks[j].alpha >= 0.0f && chunks[j].alpha <= 1.0f, "chunk values stay finite and in range");
            }
        }
    }

    /* Determinism: the same frame gives the same output, every time. */
    check(nemsis_terra_fissures(&t, 21.5, 300.0, points, 6, 14), "fissures sample once");
    check(nemsis_terra_fissures(&t, 21.5, 300.0, again, 6, 14), "fissures sample twice");
    check(memcmp(points, again, sizeof(points)) == 0, "fissures are deterministic for the same frame");

    if (failures == 0) {
        printf("terra faultline slam: all checks passed\n");
        return 0;
    }
    fprintf(stderr, "terra faultline slam: %d check(s) failed\n", failures);
    return 1;
}
