/* Offline checks for the Umbra Abyssal Maw samplers (PL9).
 * Build and run (ASan and UBSan):
 *   cc -std=c11 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined \
 *      -fno-sanitize-recover=all src/umbra_abyssal_maw.c \
 *      tests/test_umbra_abyssal_maw.c -o /tmp/umbra_test -lm && /tmp/umbra_test
 */
#include "../src/umbra_abyssal_maw.h"

#include <math.h>
#include <stdio.h>

static int failures = 0;

static void check(int condition, const char *message) {
    if (!condition) {
        fprintf(stderr, "FAIL: %s\n", message);
        failures++;
    }
}

static NemsisUmbraTiming timing(void) {
    NemsisUmbraTiming t;
    t.fps = 24.0;
    t.release = 17.0;
    t.impact = 28.0;
    t.sustain_end = 33.0;
    t.end = 56.0;
    return t;
}

static int any_point(const NemsisUmbraPoint *p, int n) {
    int i;
    for (i = 0; i < n; ++i) if (p[i].alpha > 0.0f) return 1;
    return 0;
}

static int any_particle(const NemsisUmbraParticle *p, int n) {
    int i;
    for (i = 0; i < n; ++i) if (p[i].alpha > 0.0f) return 1;
    return 0;
}

static int any_shard(const NemsisUmbraShard *p, int n) {
    int i;
    for (i = 0; i < n; ++i) if (p[i].alpha > 0.0f) return 1;
    return 0;
}

static int point_ok(const NemsisUmbraPoint *p) {
    return isfinite(p->x) && isfinite(p->y) && isfinite(p->width) && isfinite(p->alpha) && p->alpha >= 0.0f && p->alpha <= 1.0f;
}

static int particle_ok(const NemsisUmbraParticle *p) {
    return isfinite(p->x) && isfinite(p->y) && isfinite(p->size) && isfinite(p->alpha) && isfinite(p->hue) && p->alpha >= 0.0f && p->alpha <= 1.0f;
}

static int shard_ok(const NemsisUmbraShard *p) {
    return isfinite(p->x) && isfinite(p->y) && isfinite(p->angle) && isfinite(p->length) && isfinite(p->alpha) && p->alpha >= 0.0f && p->alpha <= 1.0f;
}

static int light_ok(const NemsisUmbraLight *p) {
    return isfinite(p->x) && isfinite(p->y) && isfinite(p->strength) && isfinite(p->diameter) && isfinite(p->hue) && p->strength >= 0.0f && p->strength <= 1.0f;
}

int main(void) {
    NemsisUmbraTiming t = timing();
    NemsisUmbraPoint charge[NEMSIS_UMBRA_CHARGE_ARCS * NEMSIS_UMBRA_CHARGE_POINTS];
    NemsisUmbraShard motes[NEMSIS_UMBRA_MOTES];
    NemsisUmbraPoint floor_rings[NEMSIS_UMBRA_FLOOR_RINGS * NEMSIS_UMBRA_RING_POINTS];
    NemsisUmbraPoint surge[NEMSIS_UMBRA_SURGE_STRANDS * NEMSIS_UMBRA_SURGE_POINTS];
    NemsisUmbraPoint jaws[NEMSIS_UMBRA_JAWS * NEMSIS_UMBRA_JAW_POINTS];
    NemsisUmbraParticle maw[NEMSIS_UMBRA_MAW_MOTES];
    NemsisUmbraPoint arcs[NEMSIS_UMBRA_IMPACT_ARCS * NEMSIS_UMBRA_IMPACT_POINTS];
    NemsisUmbraParticle rays[NEMSIS_UMBRA_RAYS];
    NemsisUmbraLight lights[NEMSIS_UMBRA_LIGHTS];
    double distances[3] = {12.0, 180.0, 4000.0};
    int d;
    double frame;

    /* Rejected input: NULL pointers, bad counts, bad timing, distance and frame. */
    check(!nemsis_umbra_charge(NULL, 8.0, 180.0, charge, 3, 24), "NULL timing must be rejected");
    check(!nemsis_umbra_motes(&t, 8.0, 180.0, NULL, NEMSIS_UMBRA_MOTES), "NULL motes output must be rejected");
    check(!nemsis_umbra_floor(&t, 20.0, 180.0, floor_rings, 0, 33), "zero floor rings must be rejected");
    check(!nemsis_umbra_surge(&t, 20.0, 180.0, surge, 2, 1), "a one-point surge strand must be rejected");
    check(!nemsis_umbra_jaws(&t, 20.0, 0.0, jaws, 2, 13), "zero distance must be rejected");
    check(!nemsis_umbra_maw_motes(&t, 20.0, 6000.0, maw, NEMSIS_UMBRA_MAW_MOTES), "distance above the cap must be rejected");
    check(!nemsis_umbra_impact_arcs(&t, NAN, 180.0, arcs, NEMSIS_UMBRA_IMPACT_ARCS, NEMSIS_UMBRA_IMPACT_POINTS), "a NaN frame must be rejected");
    check(!nemsis_umbra_rays(&t, -1.0, 180.0, rays, NEMSIS_UMBRA_RAYS), "a negative frame must be rejected");
    check(!nemsis_umbra_lights(&t, 28.0, 180.0, lights, 2), "a short light buffer must be rejected");
    {
        NemsisUmbraTiming bad = t;
        bad.impact = bad.release;
        check(!nemsis_umbra_surge(&bad, 20.0, 180.0, surge, NEMSIS_UMBRA_SURGE_STRANDS, NEMSIS_UMBRA_SURGE_POINTS), "impact not after release must be rejected");
        bad = t;
        bad.sustain_end = bad.impact - 1.0;
        check(!nemsis_umbra_surge(&bad, 20.0, 180.0, surge, NEMSIS_UMBRA_SURGE_STRANDS, NEMSIS_UMBRA_SURGE_POINTS), "sustain before impact must be rejected");
        bad = t;
        bad.end = bad.impact;
        check(!nemsis_umbra_impact_arcs(&bad, 28.0, 180.0, arcs, NEMSIS_UMBRA_IMPACT_ARCS, NEMSIS_UMBRA_IMPACT_POINTS), "end not after impact must be rejected");
        bad = t;
        bad.fps = 0.0;
        check(!nemsis_umbra_charge(&bad, 8.0, 180.0, charge, NEMSIS_UMBRA_CHARGE_ARCS, NEMSIS_UMBRA_CHARGE_POINTS), "zero fps must be rejected");
    }

    /* Gathering: the charge, the motes and the mouth light are live before release. */
    check(nemsis_umbra_charge(&t, 8.0, 180.0, charge, NEMSIS_UMBRA_CHARGE_ARCS, NEMSIS_UMBRA_CHARGE_POINTS), "charge samples before release");
    check(any_point(charge, NEMSIS_UMBRA_CHARGE_ARCS * NEMSIS_UMBRA_CHARGE_POINTS), "the mouth gathers before release");
    check(nemsis_umbra_motes(&t, 8.0, 180.0, motes, NEMSIS_UMBRA_MOTES), "motes sample before release");
    check(any_shard(motes, NEMSIS_UMBRA_MOTES), "motes stream in while gathering");
    check(nemsis_umbra_lights(&t, 8.0, 180.0, lights, NEMSIS_UMBRA_LIGHTS), "lights sample before release");
    check(lights[0].strength > 0.0f, "the mouth glows while it gathers");
    check(lights[1].strength == 0.0f, "the surge head waits for release");
    check(lights[2].strength == 0.0f, "the contact flash waits for contact");
    check(nemsis_umbra_surge(&t, 8.0, 180.0, surge, NEMSIS_UMBRA_SURGE_STRANDS, NEMSIS_UMBRA_SURGE_POINTS), "surge samples before release");
    check(!any_point(surge, NEMSIS_UMBRA_SURGE_STRANDS * NEMSIS_UMBRA_SURGE_POINTS), "the surge waits for release");
    check(nemsis_umbra_floor(&t, 8.0, 180.0, floor_rings, NEMSIS_UMBRA_FLOOR_RINGS, NEMSIS_UMBRA_RING_POINTS), "floor samples before release");
    check(!any_point(floor_rings, NEMSIS_UMBRA_FLOOR_RINGS * NEMSIS_UMBRA_RING_POINTS), "the floor waits for release");

    /* The charge stops at release. */
    check(nemsis_umbra_charge(&t, 18.0, 180.0, charge, NEMSIS_UMBRA_CHARGE_ARCS, NEMSIS_UMBRA_CHARGE_POINTS), "charge samples after release");
    check(!any_point(charge, NEMSIS_UMBRA_CHARGE_ARCS * NEMSIS_UMBRA_CHARGE_POINTS), "the charge stops at release");

    /* Release and travel: the floor opens, the surge leaves the mouth and the head moves to the target. */
    check(nemsis_umbra_floor(&t, 19.0, 180.0, floor_rings, NEMSIS_UMBRA_FLOOR_RINGS, NEMSIS_UMBRA_RING_POINTS), "floor samples just after release");
    check(any_point(floor_rings, NEMSIS_UMBRA_FLOOR_RINGS * NEMSIS_UMBRA_RING_POINTS), "the floor opens at release");
    check(nemsis_umbra_surge(&t, 22.0, 180.0, surge, NEMSIS_UMBRA_SURGE_STRANDS, NEMSIS_UMBRA_SURGE_POINTS), "surge samples in travel");
    check(any_point(surge, NEMSIS_UMBRA_SURGE_STRANDS * NEMSIS_UMBRA_SURGE_POINTS), "the surge is visible in travel");
    check(nemsis_umbra_jaws(&t, 22.0, 180.0, jaws, NEMSIS_UMBRA_JAWS, NEMSIS_UMBRA_JAW_POINTS), "jaws sample in travel");
    check(any_point(jaws, NEMSIS_UMBRA_JAWS * NEMSIS_UMBRA_JAW_POINTS), "the jaws open in travel");
    check(nemsis_umbra_maw_motes(&t, 22.0, 180.0, maw, NEMSIS_UMBRA_MAW_MOTES), "maw motes sample in travel");
    check(any_particle(maw, NEMSIS_UMBRA_MAW_MOTES), "the maw motes drift from the head");
    check(nemsis_umbra_lights(&t, 22.0, 180.0, lights, NEMSIS_UMBRA_LIGHTS), "lights sample in travel");
    check(lights[1].strength > 0.0f, "the surge head glows in travel");
    check(lights[1].x > 0.0f && lights[1].x < 180.0f, "the surge head sits between the mouth and the target");

    /* Contact: the impact arcs, rays and flash come on. */
    check(nemsis_umbra_impact_arcs(&t, 28.0, 180.0, arcs, NEMSIS_UMBRA_IMPACT_ARCS, NEMSIS_UMBRA_IMPACT_POINTS), "impact arcs sample at contact");
    check(any_point(arcs, NEMSIS_UMBRA_IMPACT_ARCS * NEMSIS_UMBRA_IMPACT_POINTS), "impact arcs open at contact");
    check(nemsis_umbra_rays(&t, 28.0, 180.0, rays, NEMSIS_UMBRA_RAYS), "rays sample at contact");
    check(any_particle(rays, NEMSIS_UMBRA_RAYS), "rays fly out at contact");
    check(nemsis_umbra_lights(&t, 28.0, 180.0, lights, NEMSIS_UMBRA_LIGHTS), "lights sample at contact");
    check(lights[2].strength > 0.3f, "the contact flash is bright at contact");
    check(fabsf(lights[2].x - 180.0f) < 0.01f, "the contact flash sits at the surge distance");
    check(fabsf(lights[1].x - 180.0f) < 0.01f, "the surge head reaches the target at contact");

    /* Hold and tail: the surge holds until sustain_end, then fades. */
    check(nemsis_umbra_surge(&t, 33.0, 180.0, surge, NEMSIS_UMBRA_SURGE_STRANDS, NEMSIS_UMBRA_SURGE_POINTS), "surge samples at sustain_end");
    check(any_point(surge, NEMSIS_UMBRA_SURGE_STRANDS * NEMSIS_UMBRA_SURGE_POINTS), "the surge holds through sustain_end");
    check(nemsis_umbra_surge(&t, 38.0, 180.0, surge, NEMSIS_UMBRA_SURGE_STRANDS, NEMSIS_UMBRA_SURGE_POINTS), "surge samples after its tail");
    check(!any_point(surge, NEMSIS_UMBRA_SURGE_STRANDS * NEMSIS_UMBRA_SURGE_POINTS), "the surge is gone after its tail");

    /* Clip end: the floor, the arcs and the rays have faded. */
    check(nemsis_umbra_impact_arcs(&t, 56.0, 180.0, arcs, NEMSIS_UMBRA_IMPACT_ARCS, NEMSIS_UMBRA_IMPACT_POINTS), "impact arcs sample at clip end");
    check(!any_point(arcs, NEMSIS_UMBRA_IMPACT_ARCS * NEMSIS_UMBRA_IMPACT_POINTS), "impact arcs are gone at clip end");
    check(nemsis_umbra_floor(&t, 56.0, 180.0, floor_rings, NEMSIS_UMBRA_FLOOR_RINGS, NEMSIS_UMBRA_RING_POINTS), "floor samples at clip end");
    check(!any_point(floor_rings, NEMSIS_UMBRA_FLOOR_RINGS * NEMSIS_UMBRA_RING_POINTS), "the floor is gone at clip end");
    check(nemsis_umbra_lights(&t, 56.0, 180.0, lights, NEMSIS_UMBRA_LIGHTS), "lights sample at clip end");
    check(lights[0].strength == 0.0f && lights[1].strength == 0.0f && lights[2].strength == 0.0f, "all lights are out at clip end");

    /* Bounds: every packet stays finite and alpha stays in 0..1 across the clip. */
    for (d = 0; d < 3; ++d) {
        for (frame = 0.0; frame <= 56.0; frame += 0.5) {
            int j;
            int ok = 1;
            double dist = distances[d];
            if (!nemsis_umbra_charge(&t, frame, dist, charge, NEMSIS_UMBRA_CHARGE_ARCS, NEMSIS_UMBRA_CHARGE_POINTS)) ok = 0;
            for (j = 0; ok && j < NEMSIS_UMBRA_CHARGE_ARCS * NEMSIS_UMBRA_CHARGE_POINTS; ++j) ok = point_ok(&charge[j]);
            if (!nemsis_umbra_motes(&t, frame, dist, motes, NEMSIS_UMBRA_MOTES)) ok = 0;
            for (j = 0; ok && j < NEMSIS_UMBRA_MOTES; ++j) ok = shard_ok(&motes[j]);
            if (!nemsis_umbra_floor(&t, frame, dist, floor_rings, NEMSIS_UMBRA_FLOOR_RINGS, NEMSIS_UMBRA_RING_POINTS)) ok = 0;
            for (j = 0; ok && j < NEMSIS_UMBRA_FLOOR_RINGS * NEMSIS_UMBRA_RING_POINTS; ++j) ok = point_ok(&floor_rings[j]);
            if (!nemsis_umbra_surge(&t, frame, dist, surge, NEMSIS_UMBRA_SURGE_STRANDS, NEMSIS_UMBRA_SURGE_POINTS)) ok = 0;
            for (j = 0; ok && j < NEMSIS_UMBRA_SURGE_STRANDS * NEMSIS_UMBRA_SURGE_POINTS; ++j) ok = point_ok(&surge[j]);
            if (!nemsis_umbra_jaws(&t, frame, dist, jaws, NEMSIS_UMBRA_JAWS, NEMSIS_UMBRA_JAW_POINTS)) ok = 0;
            for (j = 0; ok && j < NEMSIS_UMBRA_JAWS * NEMSIS_UMBRA_JAW_POINTS; ++j) ok = point_ok(&jaws[j]);
            if (!nemsis_umbra_maw_motes(&t, frame, dist, maw, NEMSIS_UMBRA_MAW_MOTES)) ok = 0;
            for (j = 0; ok && j < NEMSIS_UMBRA_MAW_MOTES; ++j) ok = particle_ok(&maw[j]);
            if (!nemsis_umbra_impact_arcs(&t, frame, dist, arcs, NEMSIS_UMBRA_IMPACT_ARCS, NEMSIS_UMBRA_IMPACT_POINTS)) ok = 0;
            for (j = 0; ok && j < NEMSIS_UMBRA_IMPACT_ARCS * NEMSIS_UMBRA_IMPACT_POINTS; ++j) ok = point_ok(&arcs[j]);
            if (!nemsis_umbra_rays(&t, frame, dist, rays, NEMSIS_UMBRA_RAYS)) ok = 0;
            for (j = 0; ok && j < NEMSIS_UMBRA_RAYS; ++j) ok = particle_ok(&rays[j]);
            if (!nemsis_umbra_lights(&t, frame, dist, lights, NEMSIS_UMBRA_LIGHTS)) ok = 0;
            for (j = 0; ok && j < NEMSIS_UMBRA_LIGHTS; ++j) ok = light_ok(&lights[j]);
            check(ok, "every packet is finite and in range across the clip");
        }
    }

    /* Determinism: the same frame always gives the same packet. */
    {
        NemsisUmbraPoint first[NEMSIS_UMBRA_SURGE_STRANDS * NEMSIS_UMBRA_SURGE_POINTS];
        NemsisUmbraPoint second[NEMSIS_UMBRA_SURGE_STRANDS * NEMSIS_UMBRA_SURGE_POINTS];
        int j;
        int same = 1;
        nemsis_umbra_surge(&t, 24.5, 180.0, first, NEMSIS_UMBRA_SURGE_STRANDS, NEMSIS_UMBRA_SURGE_POINTS);
        nemsis_umbra_surge(&t, 24.5, 180.0, second, NEMSIS_UMBRA_SURGE_STRANDS, NEMSIS_UMBRA_SURGE_POINTS);
        for (j = 0; j < NEMSIS_UMBRA_SURGE_STRANDS * NEMSIS_UMBRA_SURGE_POINTS; ++j) {
            if (first[j].x != second[j].x || first[j].y != second[j].y || first[j].alpha != second[j].alpha) same = 0;
        }
        check(same, "samplers are deterministic for the same frame");
    }

    if (failures == 0) {
        printf("umbra abyssal maw: all checks passed\n");
        return 0;
    }
    return 1;
}
