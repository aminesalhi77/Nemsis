#include "../src/prism_spectrum_fracture.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>
#include <string.h>

/* Offline checks for the Prism Spectrum Fracture samplers. These cover bounds,
 * determinism, rejection of bad input and the stage timing (before release,
 * at contact, after contact, and at the clip end). They do not prove the
 * Godot rendering, the shader, or how the effect looks on screen. */

#define TIMING_FPS 24.0
#define TIMING_RELEASE 17.0
#define TIMING_IMPACT 28.0
#define TIMING_END 56.0
#define DISTANCE 300.0

static int failures = 0;

static void check(int value, const char *message) {
    if (!value) {
        ++failures;
        fprintf(stderr, "FAIL: %s\n", message);
    }
}

static NemsisPrismTiming timing(void) {
    NemsisPrismTiming t;
    t.fps = TIMING_FPS;
    t.release = TIMING_RELEASE;
    t.impact = TIMING_IMPACT;
    t.end = TIMING_END;
    return t;
}

static int finite_all(const float *v, int n) {
    int i;
    for (i = 0; i < n; ++i) {
        if (v[i] != v[i] || fabsf(v[i]) > 1.0e6f) return 0;
    }
    return 1;
}

static void test_rejects_bad_input(void) {
    NemsisPrismTiming t = timing();
    NemsisPrismPoint points[NEMSIS_PRISM_CORE_POINTS];
    NemsisPrismParticle particles[NEMSIS_PRISM_MOTES];
    NemsisPrismTiming bad;
    check(nemsis_prism_core(NULL, 10.0, DISTANCE, points, NEMSIS_PRISM_CORE_POINTS) == 0, "NULL timing rejected");
    check(nemsis_prism_core(&t, 10.0, DISTANCE, NULL, NEMSIS_PRISM_CORE_POINTS) == 0, "NULL output rejected");
    check(nemsis_prism_core(&t, 10.0, DISTANCE, points, NEMSIS_PRISM_CORE_POINTS - 1) == 0, "wrong count rejected");
    check(nemsis_prism_core(&t, 10.0, 0.5, points, NEMSIS_PRISM_CORE_POINTS) == 0, "distance below 1 rejected");
    check(nemsis_prism_core(&t, 10.0, 6000.0, points, NEMSIS_PRISM_CORE_POINTS) == 0, "distance above max rejected");
    check(nemsis_prism_core(&t, NAN, DISTANCE, points, NEMSIS_PRISM_CORE_POINTS) == 0, "NaN frame rejected");
    check(nemsis_prism_motes(&t, 10.0, DISTANCE, particles, NEMSIS_PRISM_MOTES - 1) == 0, "motes wrong count rejected");

    bad = t;
    bad.fps = 0.0;
    check(nemsis_prism_core(&bad, 10.0, DISTANCE, points, NEMSIS_PRISM_CORE_POINTS) == 0, "zero fps rejected");
    bad = t;
    bad.impact = bad.release;
    check(nemsis_prism_core(&bad, 10.0, DISTANCE, points, NEMSIS_PRISM_CORE_POINTS) == 0, "impact not after release rejected");
    bad = t;
    bad.end = bad.impact;
    check(nemsis_prism_core(&bad, 10.0, DISTANCE, points, NEMSIS_PRISM_CORE_POINTS) == 0, "end not after impact rejected");
    bad = t;
    bad.release = 0.0;
    check(nemsis_prism_core(&bad, 10.0, DISTANCE, points, NEMSIS_PRISM_CORE_POINTS) == 0, "release below 1 rejected");
}

static void test_bounds_and_determinism(void) {
    NemsisPrismTiming t = timing();
    NemsisPrismPoint bands[NEMSIS_PRISM_BANDS * NEMSIS_PRISM_BAND_POINTS];
    NemsisPrismPoint bands_again[NEMSIS_PRISM_BANDS * NEMSIS_PRISM_BAND_POINTS];
    NemsisPrismParticle motes[NEMSIS_PRISM_MOTES];
    NemsisPrismLight lights[NEMSIS_PRISM_LIGHTS];
    int frame;
    for (frame = 0; frame <= (int)TIMING_END; ++frame) {
        int i;
        check(nemsis_prism_bands(&t, frame, DISTANCE, bands, NEMSIS_PRISM_BANDS, NEMSIS_PRISM_BAND_POINTS), "bands sample");
        check(nemsis_prism_bands(&t, frame, DISTANCE, bands_again, NEMSIS_PRISM_BANDS, NEMSIS_PRISM_BAND_POINTS), "bands repeat");
        check(memcmp(bands, bands_again, sizeof(bands)) == 0, "bands deterministic for the same frame");
        for (i = 0; i < NEMSIS_PRISM_BANDS * NEMSIS_PRISM_BAND_POINTS; ++i) {
            check(bands[i].alpha >= 0.0f && bands[i].alpha <= 1.0f, "band alpha in 0..1");
            check(bands[i].width >= 0.0f && bands[i].width < 20.0f, "band width bounded");
            check(fabsf(bands[i].x) <= DISTANCE + 1.0f, "band x inside the beam");
            check(fabsf(bands[i].y) < 80.0f, "band y bounded");
        }
        check(nemsis_prism_motes(&t, frame, DISTANCE, motes, NEMSIS_PRISM_MOTES), "motes sample");
        check(finite_all(&motes[0].x, NEMSIS_PRISM_MOTES * 5), "motes finite");
        for (i = 0; i < NEMSIS_PRISM_MOTES; ++i) {
            check(motes[i].alpha >= 0.0f && motes[i].alpha <= 1.0f, "mote alpha in 0..1");
            check(motes[i].hue >= 0.0f && motes[i].hue <= 1.0f, "mote hue in 0..1");
        }
        check(nemsis_prism_lights(&t, frame, DISTANCE, lights, NEMSIS_PRISM_LIGHTS), "lights sample");
        for (i = 0; i < NEMSIS_PRISM_LIGHTS; ++i) {
            check(lights[i].strength >= 0.0f && lights[i].strength <= 1.0f, "light strength in 0..1");
            check(lights[i].diameter > 0.0f && lights[i].diameter < 400.0f, "light diameter bounded");
        }
    }
}

static void test_stage_timing(void) {
    NemsisPrismTiming t = timing();
    NemsisPrismPoint core[NEMSIS_PRISM_CORE_POINTS];
    NemsisPrismShard riders[NEMSIS_PRISM_RIDERS];
    NemsisPrismParticle burst[NEMSIS_PRISM_BURST];
    NemsisPrismShard flares[NEMSIS_PRISM_FLARES];
    NemsisPrismPoint rings[NEMSIS_PRISM_RINGS * NEMSIS_PRISM_RING_POINTS];
    NemsisPrismPoint caustic[NEMSIS_PRISM_CAUSTIC_LINES * NEMSIS_PRISM_CAUSTIC_POINTS];
    NemsisPrismLight lights[NEMSIS_PRISM_LIGHTS];
    int i;
    int any;

    /* Before release: no beam, no riders, no contact effects. */
    check(nemsis_prism_core(&t, 10.0, DISTANCE, core, NEMSIS_PRISM_CORE_POINTS), "core before release");
    any = 0;
    for (i = 0; i < NEMSIS_PRISM_CORE_POINTS; ++i) any = any || core[i].alpha > 0.0f;
    check(!any, "core is invisible before release");
    check(nemsis_prism_riders(&t, 10.0, DISTANCE, riders, NEMSIS_PRISM_RIDERS), "riders before release");
    any = 0;
    for (i = 0; i < NEMSIS_PRISM_RIDERS; ++i) any = any || riders[i].alpha > 0.0f;
    check(!any, "riders are invisible before release");

    /* At contact: the burst and flares start from zero. */
    check(nemsis_prism_burst(&t, TIMING_IMPACT, DISTANCE, burst, NEMSIS_PRISM_BURST), "burst at contact");
    any = 0;
    for (i = 0; i < NEMSIS_PRISM_BURST; ++i) any = any || burst[i].alpha > 0.0f;
    check(!any, "burst starts from zero at contact");
    check(nemsis_prism_flares(&t, TIMING_IMPACT, DISTANCE, flares, NEMSIS_PRISM_FLARES), "flares at contact");
    any = 0;
    for (i = 0; i < NEMSIS_PRISM_FLARES; ++i) any = any || flares[i].alpha > 0.0f;
    check(!any, "flares start from zero at contact");

    /* After contact: the burst and rings are visible. */
    check(nemsis_prism_burst(&t, TIMING_IMPACT + 6.0, DISTANCE, burst, NEMSIS_PRISM_BURST), "burst after contact");
    any = 0;
    for (i = 0; i < NEMSIS_PRISM_BURST; ++i) any = any || burst[i].alpha > 0.0f;
    check(any, "burst visible shortly after contact");
    check(nemsis_prism_rings(&t, TIMING_IMPACT + 6.0, DISTANCE, rings, NEMSIS_PRISM_RINGS, NEMSIS_PRISM_RING_POINTS), "rings after contact");
    check(rings[0].alpha > 0.0f, "rings visible shortly after contact");

    /* Lights: the contact flash is strongest right after contact. */
    check(nemsis_prism_lights(&t, TIMING_IMPACT + 1.0, DISTANCE, lights, NEMSIS_PRISM_LIGHTS), "lights after contact");
    check(lights[2].strength > 0.3f, "contact light is strong just after contact");

    /* At the clip end: every layer has dissolved. */
    check(nemsis_prism_core(&t, TIMING_END, DISTANCE, core, NEMSIS_PRISM_CORE_POINTS), "core at end");
    for (i = 0; i < NEMSIS_PRISM_CORE_POINTS; ++i) check(core[i].alpha <= 0.001f, "core gone at the clip end");
    check(nemsis_prism_burst(&t, TIMING_END, DISTANCE, burst, NEMSIS_PRISM_BURST), "burst at end");
    for (i = 0; i < NEMSIS_PRISM_BURST; ++i) check(burst[i].alpha <= 0.001f, "burst gone at the clip end");
    check(nemsis_prism_rings(&t, TIMING_END, DISTANCE, rings, NEMSIS_PRISM_RINGS, NEMSIS_PRISM_RING_POINTS), "rings at end");
    for (i = 0; i < NEMSIS_PRISM_RINGS * NEMSIS_PRISM_RING_POINTS; ++i) check(rings[i].alpha <= 0.001f, "rings gone at the clip end");
    check(nemsis_prism_caustic(&t, TIMING_END, DISTANCE, caustic, NEMSIS_PRISM_CAUSTIC_LINES, NEMSIS_PRISM_CAUSTIC_POINTS), "caustic at end");
    for (i = 0; i < NEMSIS_PRISM_CAUSTIC_LINES * NEMSIS_PRISM_CAUSTIC_POINTS; ++i) check(caustic[i].alpha <= 0.001f, "caustic gone at the clip end");
    check(nemsis_prism_lights(&t, TIMING_END, DISTANCE, lights, NEMSIS_PRISM_LIGHTS), "lights at end");
    for (i = 0; i < NEMSIS_PRISM_LIGHTS; ++i) check(lights[i].strength <= 0.001f, "light gone at the clip end");
}

int main(void) {
    test_rejects_bad_input();
    test_bounds_and_determinism();
    test_stage_timing();
    if (failures != 0) {
        fprintf(stderr, "%d failure(s)\n", failures);
        return 1;
    }
    printf("prism spectrum fracture: all checks passed\n");
    return 0;
}
