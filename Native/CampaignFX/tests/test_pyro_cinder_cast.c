/* Offline checks for the Pyro Cinder Cast samplers (PL6).
 * Build and run (ASan and UBSan):
 *   cc -std=c11 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined \
 *      -fno-sanitize-recover=all src/pyro_cinder_cast.c \
 *      tests/test_pyro_cinder_cast.c -o /tmp/pyro_test -lm && /tmp/pyro_test
 */
#include "../src/pyro_cinder_cast.h"

#include <math.h>
#include <stdio.h>
#include <string.h>

static int failures = 0;

static void check(int condition, const char *message) {
    if (!condition) {
        fprintf(stderr, "FAIL: %s\n", message);
        failures++;
    }
}

static NemsisPyroTiming timing(void) {
    NemsisPyroTiming t;
    t.fps = 24.0;
    t.release = 17.0;
    t.impact = 28.0;
    t.end = 52.0;
    return t;
}

static int any_point(const NemsisPyroPoint *p, int n) {
    int i;
    for (i = 0; i < n; ++i) if (p[i].alpha > 0.0f) return 1;
    return 0;
}

static int any_particle(const NemsisPyroParticle *p, int n) {
    int i;
    for (i = 0; i < n; ++i) if (p[i].alpha > 0.0f) return 1;
    return 0;
}

static int any_shard(const NemsisPyroShard *p, int n) {
    int i;
    for (i = 0; i < n; ++i) if (p[i].alpha > 0.0f) return 1;
    return 0;
}

static int point_in_range(const NemsisPyroPoint *p) {
    return isfinite(p->x) && isfinite(p->y) && isfinite(p->width) && isfinite(p->alpha) && p->alpha >= 0.0f && p->alpha <= 1.0f;
}

static int particle_in_range(const NemsisPyroParticle *p) {
    return isfinite(p->x) && isfinite(p->y) && isfinite(p->size) && isfinite(p->alpha) && isfinite(p->hue) && p->alpha >= 0.0f && p->alpha <= 1.0f;
}

static int shard_in_range(const NemsisPyroShard *p) {
    return isfinite(p->x) && isfinite(p->y) && isfinite(p->angle) && isfinite(p->length) && isfinite(p->alpha) && p->alpha >= 0.0f && p->alpha <= 1.0f;
}

int main(void) {
    NemsisPyroTiming t = timing();
    NemsisPyroPoint charge[NEMSIS_PYRO_CHARGE_RINGS * NEMSIS_PYRO_CHARGE_POINTS];
    NemsisPyroParticle motes[NEMSIS_PYRO_MOTES];
    NemsisPyroPoint bolt[2 * NEMSIS_PYRO_BOLT_COLUMNS];
    NemsisPyroParticle wisps[NEMSIS_PYRO_WISPS];
    NemsisPyroParticle embers[NEMSIS_PYRO_EMBERS];
    NemsisPyroParticle smoke[NEMSIS_PYRO_SMOKE];
    NemsisPyroShard launch[NEMSIS_PYRO_LAUNCH];
    NemsisPyroPoint floor[NEMSIS_PYRO_FLOOR_RINGS * NEMSIS_PYRO_FLOOR_POINTS];
    NemsisPyroPoint rings[NEMSIS_PYRO_IMPACT_RINGS * NEMSIS_PYRO_IMPACT_POINTS];
    NemsisPyroPoint scorch[NEMSIS_PYRO_SCORCH_POINTS];
    NemsisPyroShard sparks[NEMSIS_PYRO_SPARKS];
    NemsisPyroLight lights[NEMSIS_PYRO_LIGHTS];
    NemsisPyroPoint bolt_again[2 * NEMSIS_PYRO_BOLT_COLUMNS];
    double frame;
    int d;
    double distances[3] = {12.0, 300.0, 4000.0};

    /* Rejected input: NULL pointers, bad counts, bad timing, distance and frame. */
    check(!nemsis_pyro_charge(NULL, 5.0, 300.0, charge, 3, 20), "NULL timing must be rejected");
    check(!nemsis_pyro_bolt(&t, 20.0, 300.0, NULL, NEMSIS_PYRO_BOLT_COLUMNS), "NULL bolt output must be rejected");
    check(!nemsis_pyro_floor(&t, 20.0, 300.0, floor, 0, 33), "zero floor rings must be rejected");
    check(!nemsis_pyro_rings(&t, 30.0, 300.0, rings, 2, 1), "a one-point impact ring must be rejected");
    check(!nemsis_pyro_scorch(&t, 30.0, 300.0, scorch, 2), "a two-point scorch must be rejected");
    check(!nemsis_pyro_sparks(&t, 30.0, 0.0, sparks, NEMSIS_PYRO_SPARKS), "zero distance must be rejected");
    check(!nemsis_pyro_smoke(&t, 30.0, 6000.0, smoke, NEMSIS_PYRO_SMOKE), "distance above the cap must be rejected");
    check(!nemsis_pyro_embers(&t, NAN, 300.0, embers, NEMSIS_PYRO_EMBERS), "a NaN frame must be rejected");
    check(!nemsis_pyro_wisps(&t, -1.0, 300.0, wisps, NEMSIS_PYRO_WISPS), "a negative frame must be rejected");
    check(!nemsis_pyro_lights(&t, 30.0, 300.0, lights, 2), "a short light buffer must be rejected");
    {
        NemsisPyroTiming bad = t;
        bad.impact = bad.release;
        check(!nemsis_pyro_bolt(&bad, 30.0, 300.0, bolt, NEMSIS_PYRO_BOLT_COLUMNS), "impact not after release must be rejected");
        bad = t;
        bad.end = bad.impact;
        check(!nemsis_pyro_rings(&bad, 30.0, 300.0, rings, NEMSIS_PYRO_IMPACT_RINGS, NEMSIS_PYRO_IMPACT_POINTS), "end not after impact must be rejected");
        bad = t;
        bad.fps = 0.0;
        check(!nemsis_pyro_motes(&bad, 5.0, 300.0, motes, NEMSIS_PYRO_MOTES), "zero fps must be rejected");
    }

    /* Before release: the coil gathers, the bolt is hidden, the floor and contact are quiet. */
    check(nemsis_pyro_charge(&t, 8.0, 300.0, charge, NEMSIS_PYRO_CHARGE_RINGS, NEMSIS_PYRO_CHARGE_POINTS), "charge samples before release");
    check(any_point(charge, NEMSIS_PYRO_CHARGE_RINGS * NEMSIS_PYRO_CHARGE_POINTS), "the orb coil is visible before release");
    check(nemsis_pyro_motes(&t, 8.0, 300.0, motes, NEMSIS_PYRO_MOTES), "motes sample before release");
    check(any_particle(motes, NEMSIS_PYRO_MOTES), "orb motes are visible while charging");
    check(nemsis_pyro_bolt(&t, 8.0, 300.0, bolt, NEMSIS_PYRO_BOLT_COLUMNS), "bolt samples before release");
    check(!any_point(bolt, 2 * NEMSIS_PYRO_BOLT_COLUMNS), "the bolt is hidden before release");
    check(nemsis_pyro_floor(&t, 8.0, 300.0, floor, NEMSIS_PYRO_FLOOR_RINGS, NEMSIS_PYRO_FLOOR_POINTS), "floor rings sample before release");
    check(!any_point(floor, NEMSIS_PYRO_FLOOR_RINGS * NEMSIS_PYRO_FLOOR_POINTS), "floor rings wait for release");
    check(nemsis_pyro_sparks(&t, 8.0, 300.0, sparks, NEMSIS_PYRO_SPARKS), "sparks sample before contact");
    check(!any_shard(sparks, NEMSIS_PYRO_SPARKS), "sparks wait for contact");

    /* Mid-flight: the bolt, wisps, embers, smoke and the launch burst are live. */
    check(nemsis_pyro_bolt(&t, 22.0, 300.0, bolt, NEMSIS_PYRO_BOLT_COLUMNS), "bolt samples mid-flight");
    check(any_point(bolt, 2 * NEMSIS_PYRO_BOLT_COLUMNS), "the bolt is visible mid-flight");
    check(nemsis_pyro_wisps(&t, 22.0, 300.0, wisps, NEMSIS_PYRO_WISPS), "wisps sample mid-flight");
    check(any_particle(wisps, NEMSIS_PYRO_WISPS), "wisps trail behind the head");
    check(nemsis_pyro_embers(&t, 22.0, 300.0, embers, NEMSIS_PYRO_EMBERS), "embers sample mid-flight");
    check(any_particle(embers, NEMSIS_PYRO_EMBERS), "embers are thrown off the head");
    check(nemsis_pyro_smoke(&t, 22.0, 300.0, smoke, NEMSIS_PYRO_SMOKE), "smoke samples mid-flight");
    check(any_particle(smoke, NEMSIS_PYRO_SMOKE), "smoke is visible mid-flight");
    check(nemsis_pyro_launch(&t, 18.0, 300.0, launch, NEMSIS_PYRO_LAUNCH), "launch burst samples just after release");
    check(any_shard(launch, NEMSIS_PYRO_LAUNCH), "the launch burst is visible just after release");
    check(nemsis_pyro_floor(&t, 19.0, 300.0, floor, NEMSIS_PYRO_FLOOR_RINGS, NEMSIS_PYRO_FLOOR_POINTS), "floor rings sample just after release");
    check(any_point(floor, NEMSIS_PYRO_FLOOR_RINGS * NEMSIS_PYRO_FLOOR_POINTS), "floor rings open after release");

    /* At contact: the bolt is gone, the impact rings, scorch, sparks and flash appear. */
    check(nemsis_pyro_bolt(&t, 29.0, 300.0, bolt, NEMSIS_PYRO_BOLT_COLUMNS), "bolt samples just after contact");
    check(!any_point(bolt, 2 * NEMSIS_PYRO_BOLT_COLUMNS), "the bolt is gone just after contact");
    check(nemsis_pyro_rings(&t, 30.0, 300.0, rings, NEMSIS_PYRO_IMPACT_RINGS, NEMSIS_PYRO_IMPACT_POINTS), "impact rings sample after contact");
    check(any_point(rings, NEMSIS_PYRO_IMPACT_RINGS * NEMSIS_PYRO_IMPACT_POINTS), "impact rings open after contact");
    check(nemsis_pyro_scorch(&t, 30.0, 300.0, scorch, NEMSIS_PYRO_SCORCH_POINTS), "scorch samples after contact");
    check(any_point(scorch, NEMSIS_PYRO_SCORCH_POINTS), "the scorch mark shows after contact");
    check(nemsis_pyro_sparks(&t, 30.0, 300.0, sparks, NEMSIS_PYRO_SPARKS), "sparks sample after contact");
    check(any_shard(sparks, NEMSIS_PYRO_SPARKS), "sparks are visible after contact");
    check(nemsis_pyro_lights(&t, 28.0, 300.0, lights, NEMSIS_PYRO_LIGHTS), "lights sample at contact");
    check(lights[1].strength > 0.5f, "contact flash is bright at contact");

    /* Clip end: everything has faded. */
    check(nemsis_pyro_rings(&t, 52.0, 300.0, rings, NEMSIS_PYRO_IMPACT_RINGS, NEMSIS_PYRO_IMPACT_POINTS), "impact rings sample at clip end");
    check(!any_point(rings, NEMSIS_PYRO_IMPACT_RINGS * NEMSIS_PYRO_IMPACT_POINTS), "impact rings are gone at clip end");
    check(nemsis_pyro_lights(&t, 52.0, 300.0, lights, NEMSIS_PYRO_LIGHTS), "lights sample at clip end");
    check(lights[1].strength == 0.0f, "contact flash is out at clip end");

    /* Bounds: every packet stays finite and alpha stays in 0..1 across the clip. */
    for (d = 0; d < 3; ++d) {
        for (frame = 0.0; frame <= 52.0; frame += 0.5) {
            int j;
            check(nemsis_pyro_charge(&t, frame, distances[d], charge, NEMSIS_PYRO_CHARGE_RINGS, NEMSIS_PYRO_CHARGE_POINTS), "charge stays valid");
            for (j = 0; j < NEMSIS_PYRO_CHARGE_RINGS * NEMSIS_PYRO_CHARGE_POINTS; ++j) check(point_in_range(&charge[j]), "charge values stay finite");
            check(nemsis_pyro_bolt(&t, frame, distances[d], bolt, NEMSIS_PYRO_BOLT_COLUMNS), "bolt stays valid");
            for (j = 0; j < 2 * NEMSIS_PYRO_BOLT_COLUMNS; ++j) check(point_in_range(&bolt[j]), "bolt values stay finite");
            check(nemsis_pyro_embers(&t, frame, distances[d], embers, NEMSIS_PYRO_EMBERS), "embers stay valid");
            for (j = 0; j < NEMSIS_PYRO_EMBERS; ++j) check(particle_in_range(&embers[j]), "ember values stay finite");
            check(nemsis_pyro_smoke(&t, frame, distances[d], smoke, NEMSIS_PYRO_SMOKE), "smoke stays valid");
            for (j = 0; j < NEMSIS_PYRO_SMOKE; ++j) check(particle_in_range(&smoke[j]), "smoke values stay finite");
            check(nemsis_pyro_launch(&t, frame, distances[d], launch, NEMSIS_PYRO_LAUNCH), "launch stays valid");
            for (j = 0; j < NEMSIS_PYRO_LAUNCH; ++j) check(shard_in_range(&launch[j]), "launch values stay finite");
            check(nemsis_pyro_sparks(&t, frame, distances[d], sparks, NEMSIS_PYRO_SPARKS), "sparks stay valid");
            for (j = 0; j < NEMSIS_PYRO_SPARKS; ++j) check(shard_in_range(&sparks[j]), "spark values stay finite");
            check(nemsis_pyro_rings(&t, frame, distances[d], rings, NEMSIS_PYRO_IMPACT_RINGS, NEMSIS_PYRO_IMPACT_POINTS), "rings stay valid");
            for (j = 0; j < NEMSIS_PYRO_IMPACT_RINGS * NEMSIS_PYRO_IMPACT_POINTS; ++j) check(point_in_range(&rings[j]), "ring values stay finite");
            check(nemsis_pyro_scorch(&t, frame, distances[d], scorch, NEMSIS_PYRO_SCORCH_POINTS), "scorch stays valid");
            for (j = 0; j < NEMSIS_PYRO_SCORCH_POINTS; ++j) check(point_in_range(&scorch[j]), "scorch values stay finite");
        }
    }

    /* Determinism: the same frame gives the same output, every time. */
    check(nemsis_pyro_bolt(&t, 21.5, 300.0, bolt, NEMSIS_PYRO_BOLT_COLUMNS), "bolt samples once");
    check(nemsis_pyro_bolt(&t, 21.5, 300.0, bolt_again, NEMSIS_PYRO_BOLT_COLUMNS), "bolt samples twice");
    check(memcmp(bolt, bolt_again, sizeof(bolt)) == 0, "bolt is deterministic for the same frame");

    if (failures == 0) {
        printf("pyro cinder cast: all checks passed\n");
        return 0;
    }
    fprintf(stderr, "pyro cinder cast: %d check(s) failed\n", failures);
    return 1;
}
