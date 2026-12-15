/* Offline checks for the Aether Celestial Gale samplers (PL7).
 * Build and run (ASan and UBSan):
 *   cc -std=c11 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined \
 *      -fno-sanitize-recover=all src/aether_celestial_gale.c \
 *      tests/test_aether_celestial_gale.c -o /tmp/aether_test -lm && /tmp/aether_test
 */
#include "../src/aether_celestial_gale.h"

#include <math.h>
#include <stdio.h>

static int failures = 0;

static void check(int condition, const char *message) {
    if (!condition) {
        fprintf(stderr, "FAIL: %s\n", message);
        failures++;
    }
}

static NemsisAetherTiming timing(void) {
    NemsisAetherTiming t;
    t.fps = 24.0;
    t.release = 17.0;
    t.impact = 28.0;
    t.end = 56.0;
    return t;
}

static int any_point(const NemsisAetherPoint *p, int n) {
    int i;
    for (i = 0; i < n; ++i) if (p[i].alpha > 0.0f) return 1;
    return 0;
}

static int any_particle(const NemsisAetherParticle *p, int n) {
    int i;
    for (i = 0; i < n; ++i) if (p[i].alpha > 0.0f) return 1;
    return 0;
}

static int any_shard(const NemsisAetherShard *p, int n) {
    int i;
    for (i = 0; i < n; ++i) if (p[i].alpha > 0.0f) return 1;
    return 0;
}

static int point_ok(const NemsisAetherPoint *p) {
    return isfinite(p->x) && isfinite(p->y) && isfinite(p->width) && isfinite(p->alpha) && p->alpha >= 0.0f && p->alpha <= 1.0f;
}

static int particle_ok(const NemsisAetherParticle *p) {
    return isfinite(p->x) && isfinite(p->y) && isfinite(p->size) && isfinite(p->alpha) && isfinite(p->hue) && p->alpha >= 0.0f && p->alpha <= 1.0f;
}

static int shard_ok(const NemsisAetherShard *p) {
    return isfinite(p->x) && isfinite(p->y) && isfinite(p->angle) && isfinite(p->length) && isfinite(p->alpha) && p->alpha >= 0.0f && p->alpha <= 1.0f;
}

static int light_ok(const NemsisAetherLight *p) {
    return isfinite(p->x) && isfinite(p->y) && isfinite(p->strength) && isfinite(p->diameter) && isfinite(p->hue) && p->strength >= 0.0f && p->strength <= 1.0f;
}

int main(void) {
    NemsisAetherTiming t = timing();
    NemsisAetherPoint charge[NEMSIS_AETHER_CHARGE_ARCS * NEMSIS_AETHER_CHARGE_POINTS];
    NemsisAetherParticle motes[NEMSIS_AETHER_MOTES];
    NemsisAetherPoint ribbons[NEMSIS_AETHER_RIBBONS * NEMSIS_AETHER_RIBBON_POINTS];
    NemsisAetherParticle stars[NEMSIS_AETHER_STARS];
    NemsisAetherParticle flares[NEMSIS_AETHER_FLARES];
    NemsisAetherShard launch[NEMSIS_AETHER_LAUNCH];
    NemsisAetherPoint floor[NEMSIS_AETHER_FLOOR_RINGS * NEMSIS_AETHER_FLOOR_POINTS];
    NemsisAetherPoint arcs[NEMSIS_AETHER_IMPACT_ARCS * NEMSIS_AETHER_IMPACT_POINTS];
    NemsisAetherParticle burst[NEMSIS_AETHER_BURST];
    NemsisAetherLight lights[NEMSIS_AETHER_LIGHTS];
    double frame;
    int d;
    double distances[3] = {12.0, 300.0, 4000.0};

    /* Rejected input: NULL pointers, bad counts, bad timing, distance and frame. */
    check(!nemsis_aether_charge(NULL, 5.0, 300.0, charge, 3, 24), "NULL timing must be rejected");
    check(!nemsis_aether_ribbons(&t, 20.0, 300.0, NULL, 3, 25), "NULL ribbon output must be rejected");
    check(!nemsis_aether_floor(&t, 20.0, 300.0, floor, 0, 33), "zero floor rings must be rejected");
    check(!nemsis_aether_arcs(&t, 30.0, 300.0, arcs, 3, 1), "a one-point impact arc must be rejected");
    check(!nemsis_aether_ribbons(&t, 22.0, 300.0, ribbons, 3, 2), "a two-point ribbon must be rejected");
    check(!nemsis_aether_burst(&t, 30.0, 0.0, burst, NEMSIS_AETHER_BURST), "zero distance must be rejected");
    check(!nemsis_aether_flares(&t, 30.0, 6000.0, flares, NEMSIS_AETHER_FLARES), "distance above the cap must be rejected");
    check(!nemsis_aether_stars(&t, NAN, 300.0, stars, NEMSIS_AETHER_STARS), "a NaN frame must be rejected");
    check(!nemsis_aether_motes(&t, -1.0, 300.0, motes, NEMSIS_AETHER_MOTES), "a negative frame must be rejected");
    check(!nemsis_aether_lights(&t, 30.0, 300.0, lights, 2), "a short light buffer must be rejected");
    {
        NemsisAetherTiming bad = t;
        bad.impact = bad.release;
        check(!nemsis_aether_ribbons(&bad, 30.0, 300.0, ribbons, NEMSIS_AETHER_RIBBONS, NEMSIS_AETHER_RIBBON_POINTS), "impact not after release must be rejected");
        bad = t;
        bad.end = bad.impact;
        check(!nemsis_aether_arcs(&bad, 30.0, 300.0, arcs, NEMSIS_AETHER_IMPACT_ARCS, NEMSIS_AETHER_IMPACT_POINTS), "end not after impact must be rejected");
        bad = t;
        bad.fps = 0.0;
        check(!nemsis_aether_motes(&bad, 5.0, 300.0, motes, NEMSIS_AETHER_MOTES), "zero fps must be rejected");
    }

    /* Before release: the torso charge gathers, the gale and contact are quiet. */
    check(nemsis_aether_charge(&t, 8.0, 300.0, charge, NEMSIS_AETHER_CHARGE_ARCS, NEMSIS_AETHER_CHARGE_POINTS), "charge samples before release");
    check(any_point(charge, NEMSIS_AETHER_CHARGE_ARCS * NEMSIS_AETHER_CHARGE_POINTS), "the torso charge is visible before release");
    check(nemsis_aether_motes(&t, 8.0, 300.0, motes, NEMSIS_AETHER_MOTES), "motes sample before release");
    check(any_particle(motes, NEMSIS_AETHER_MOTES), "charge motes orbit before release");
    check(nemsis_aether_ribbons(&t, 8.0, 300.0, ribbons, NEMSIS_AETHER_RIBBONS, NEMSIS_AETHER_RIBBON_POINTS), "ribbons sample before release");
    check(!any_point(ribbons, NEMSIS_AETHER_RIBBONS * NEMSIS_AETHER_RIBBON_POINTS), "the ribbons are hidden before release");
    check(nemsis_aether_stars(&t, 8.0, 300.0, stars, NEMSIS_AETHER_STARS), "stars sample before release");
    check(!any_particle(stars, NEMSIS_AETHER_STARS), "stars wait for the gale");
    check(nemsis_aether_floor(&t, 8.0, 300.0, floor, NEMSIS_AETHER_FLOOR_RINGS, NEMSIS_AETHER_FLOOR_POINTS), "floor halo samples before release");
    check(!any_point(floor, NEMSIS_AETHER_FLOOR_RINGS * NEMSIS_AETHER_FLOOR_POINTS), "the floor halo waits for release");
    check(nemsis_aether_burst(&t, 8.0, 300.0, burst, NEMSIS_AETHER_BURST), "burst samples before contact");
    check(!any_particle(burst, NEMSIS_AETHER_BURST), "the contact burst waits for contact");

    /* Mid-flight: ribbons, stars and flares are live, and the torso light glows. */
    check(nemsis_aether_ribbons(&t, 22.0, 300.0, ribbons, NEMSIS_AETHER_RIBBONS, NEMSIS_AETHER_RIBBON_POINTS), "ribbons sample mid-flight");
    check(any_point(ribbons, NEMSIS_AETHER_RIBBONS * NEMSIS_AETHER_RIBBON_POINTS), "the ribbons are visible mid-flight");
    check(nemsis_aether_stars(&t, 22.0, 300.0, stars, NEMSIS_AETHER_STARS), "stars sample mid-flight");
    check(any_particle(stars, NEMSIS_AETHER_STARS), "stars drift behind the gale head");
    check(nemsis_aether_flares(&t, 22.0, 300.0, flares, NEMSIS_AETHER_FLARES), "flares sample mid-flight");
    check(any_particle(flares, NEMSIS_AETHER_FLARES), "filaments loop along the gale");
    check(nemsis_aether_launch(&t, 18.0, 300.0, launch, NEMSIS_AETHER_LAUNCH), "launch burst samples just after release");
    check(any_shard(launch, NEMSIS_AETHER_LAUNCH), "the launch burst is visible just after release");
    check(nemsis_aether_floor(&t, 19.0, 300.0, floor, NEMSIS_AETHER_FLOOR_RINGS, NEMSIS_AETHER_FLOOR_POINTS), "floor halo samples just after release");
    check(any_point(floor, NEMSIS_AETHER_FLOOR_RINGS * NEMSIS_AETHER_FLOOR_POINTS), "the floor halo opens after release");
    check(nemsis_aether_lights(&t, 22.0, 300.0, lights, NEMSIS_AETHER_LIGHTS), "lights sample mid-flight");
    check(lights[1].strength > 0.0f, "the gale head is lit mid-flight");

    /* At contact: the arcs and burst appear, the ribbons hold at the target. */
    check(nemsis_aether_ribbons(&t, 28.0, 300.0, ribbons, NEMSIS_AETHER_RIBBONS, NEMSIS_AETHER_RIBBON_POINTS), "ribbons sample at contact");
    check(any_point(ribbons, NEMSIS_AETHER_RIBBONS * NEMSIS_AETHER_RIBBON_POINTS), "the ribbons hold at contact");
    check(nemsis_aether_arcs(&t, 30.0, 300.0, arcs, NEMSIS_AETHER_IMPACT_ARCS, NEMSIS_AETHER_IMPACT_POINTS), "impact arcs sample after contact");
    check(any_point(arcs, NEMSIS_AETHER_IMPACT_ARCS * NEMSIS_AETHER_IMPACT_POINTS), "impact arcs open after contact");
    check(nemsis_aether_burst(&t, 30.0, 300.0, burst, NEMSIS_AETHER_BURST), "burst samples after contact");
    check(any_particle(burst, NEMSIS_AETHER_BURST), "the contact burst is visible after contact");
    check(nemsis_aether_lights(&t, 28.0, 300.0, lights, NEMSIS_AETHER_LIGHTS), "lights sample at contact");
    check(lights[2].strength > 0.3f, "the contact flash is bright at contact");
    check(fabsf(lights[2].x - 300.0f) < 0.01f, "the contact flash sits at the target distance");

    /* Clip end: everything has faded and the ribbons have dissolved. */
    check(nemsis_aether_ribbons(&t, 56.0, 300.0, ribbons, NEMSIS_AETHER_RIBBONS, NEMSIS_AETHER_RIBBON_POINTS), "ribbons sample at clip end");
    check(!any_point(ribbons, NEMSIS_AETHER_RIBBONS * NEMSIS_AETHER_RIBBON_POINTS), "the ribbons are gone at clip end");
    check(nemsis_aether_arcs(&t, 56.0, 300.0, arcs, NEMSIS_AETHER_IMPACT_ARCS, NEMSIS_AETHER_IMPACT_POINTS), "impact arcs sample at clip end");
    check(!any_point(arcs, NEMSIS_AETHER_IMPACT_ARCS * NEMSIS_AETHER_IMPACT_POINTS), "impact arcs are gone at clip end");
    check(nemsis_aether_charge(&t, 56.0, 300.0, charge, NEMSIS_AETHER_CHARGE_ARCS, NEMSIS_AETHER_CHARGE_POINTS), "charge samples at clip end");
    check(!any_point(charge, NEMSIS_AETHER_CHARGE_ARCS * NEMSIS_AETHER_CHARGE_POINTS), "the torso charge is gone at clip end");
    check(nemsis_aether_lights(&t, 56.0, 300.0, lights, NEMSIS_AETHER_LIGHTS), "lights sample at clip end");
    check(lights[0].strength == 0.0f && lights[1].strength == 0.0f && lights[2].strength == 0.0f, "all lights are out at clip end");

    /* Bounds: every packet stays finite and alpha stays in 0..1 across the clip. */
    for (d = 0; d < 3; ++d) {
        for (frame = 0.0; frame <= 56.0; frame += 0.5) {
            int j;
            int ok = 1;
            double dist = distances[d];
            if (!nemsis_aether_charge(&t, frame, dist, charge, NEMSIS_AETHER_CHARGE_ARCS, NEMSIS_AETHER_CHARGE_POINTS)) ok = 0;
            for (j = 0; ok && j < NEMSIS_AETHER_CHARGE_ARCS * NEMSIS_AETHER_CHARGE_POINTS; ++j) ok = point_ok(&charge[j]);
            if (!nemsis_aether_ribbons(&t, frame, dist, ribbons, NEMSIS_AETHER_RIBBONS, NEMSIS_AETHER_RIBBON_POINTS)) ok = 0;
            for (j = 0; ok && j < NEMSIS_AETHER_RIBBONS * NEMSIS_AETHER_RIBBON_POINTS; ++j) ok = point_ok(&ribbons[j]);
            if (!nemsis_aether_floor(&t, frame, dist, floor, NEMSIS_AETHER_FLOOR_RINGS, NEMSIS_AETHER_FLOOR_POINTS)) ok = 0;
            for (j = 0; ok && j < NEMSIS_AETHER_FLOOR_RINGS * NEMSIS_AETHER_FLOOR_POINTS; ++j) ok = point_ok(&floor[j]);
            if (!nemsis_aether_arcs(&t, frame, dist, arcs, NEMSIS_AETHER_IMPACT_ARCS, NEMSIS_AETHER_IMPACT_POINTS)) ok = 0;
            for (j = 0; ok && j < NEMSIS_AETHER_IMPACT_ARCS * NEMSIS_AETHER_IMPACT_POINTS; ++j) ok = point_ok(&arcs[j]);
            if (!nemsis_aether_motes(&t, frame, dist, motes, NEMSIS_AETHER_MOTES)) ok = 0;
            for (j = 0; ok && j < NEMSIS_AETHER_MOTES; ++j) ok = particle_ok(&motes[j]);
            if (!nemsis_aether_stars(&t, frame, dist, stars, NEMSIS_AETHER_STARS)) ok = 0;
            for (j = 0; ok && j < NEMSIS_AETHER_STARS; ++j) ok = particle_ok(&stars[j]);
            if (!nemsis_aether_flares(&t, frame, dist, flares, NEMSIS_AETHER_FLARES)) ok = 0;
            for (j = 0; ok && j < NEMSIS_AETHER_FLARES; ++j) ok = particle_ok(&flares[j]);
            if (!nemsis_aether_burst(&t, frame, dist, burst, NEMSIS_AETHER_BURST)) ok = 0;
            for (j = 0; ok && j < NEMSIS_AETHER_BURST; ++j) ok = particle_ok(&burst[j]);
            if (!nemsis_aether_launch(&t, frame, dist, launch, NEMSIS_AETHER_LAUNCH)) ok = 0;
            for (j = 0; ok && j < NEMSIS_AETHER_LAUNCH; ++j) ok = shard_ok(&launch[j]);
            if (!nemsis_aether_lights(&t, frame, dist, lights, NEMSIS_AETHER_LIGHTS)) ok = 0;
            for (j = 0; ok && j < NEMSIS_AETHER_LIGHTS; ++j) ok = light_ok(&lights[j]);
            check(ok, "every packet is finite and in range across the clip");
        }
    }

    /* Determinism: the same frame always gives the same packet. */
    {
        NemsisAetherPoint first[NEMSIS_AETHER_RIBBONS * NEMSIS_AETHER_RIBBON_POINTS];
        NemsisAetherPoint second[NEMSIS_AETHER_RIBBONS * NEMSIS_AETHER_RIBBON_POINTS];
        int j;
        int same = 1;
        nemsis_aether_ribbons(&t, 21.5, 300.0, first, NEMSIS_AETHER_RIBBONS, NEMSIS_AETHER_RIBBON_POINTS);
        nemsis_aether_ribbons(&t, 21.5, 300.0, second, NEMSIS_AETHER_RIBBONS, NEMSIS_AETHER_RIBBON_POINTS);
        for (j = 0; j < NEMSIS_AETHER_RIBBONS * NEMSIS_AETHER_RIBBON_POINTS; ++j) {
            if (first[j].x != second[j].x || first[j].y != second[j].y || first[j].alpha != second[j].alpha) same = 0;
        }
        check(same, "samplers are deterministic for the same frame");
    }

    if (failures == 0) {
        printf("aether celestial gale: all checks passed\n");
        return 0;
    }
    return 1;
}
