/* Offline checks for the Mecha Reactor Breaker samplers (PL8).
 * Build and run (ASan and UBSan):
 *   cc -std=c11 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined \
 *      -fno-sanitize-recover=all src/mecha_reactor_breaker.c \
 *      tests/test_mecha_reactor_breaker.c -o /tmp/mecha_test -lm && /tmp/mecha_test
 */
#include "../src/mecha_reactor_breaker.h"

#include <math.h>
#include <stdio.h>

static int failures = 0;

static void check(int condition, const char *message) {
    if (!condition) {
        fprintf(stderr, "FAIL: %s\n", message);
        failures++;
    }
}

static NemsisMechaTiming timing(void) {
    NemsisMechaTiming t;
    t.fps = 24.0;
    t.launch = 11.0;
    t.trail_start = 15.0;
    t.trail_end = 26.0;
    t.impact = 22.0;
    t.end = 48.0;
    return t;
}

static int any_point(const NemsisMechaPoint *p, int n) {
    int i;
    for (i = 0; i < n; ++i) if (p[i].alpha > 0.0f) return 1;
    return 0;
}

static int any_particle(const NemsisMechaParticle *p, int n) {
    int i;
    for (i = 0; i < n; ++i) if (p[i].alpha > 0.0f) return 1;
    return 0;
}

static int any_shard(const NemsisMechaShard *p, int n) {
    int i;
    for (i = 0; i < n; ++i) if (p[i].alpha > 0.0f) return 1;
    return 0;
}

static int point_ok(const NemsisMechaPoint *p) {
    return isfinite(p->x) && isfinite(p->y) && isfinite(p->width) && isfinite(p->alpha) && p->alpha >= 0.0f && p->alpha <= 1.0f;
}

static int particle_ok(const NemsisMechaParticle *p) {
    return isfinite(p->x) && isfinite(p->y) && isfinite(p->size) && isfinite(p->alpha) && isfinite(p->hue) && p->alpha >= 0.0f && p->alpha <= 1.0f;
}

static int shard_ok(const NemsisMechaShard *p) {
    return isfinite(p->x) && isfinite(p->y) && isfinite(p->angle) && isfinite(p->length) && isfinite(p->alpha) && p->alpha >= 0.0f && p->alpha <= 1.0f;
}

static int light_ok(const NemsisMechaLight *p) {
    return isfinite(p->x) && isfinite(p->y) && isfinite(p->strength) && isfinite(p->diameter) && isfinite(p->hue) && p->strength >= 0.0f && p->strength <= 1.0f;
}

int main(void) {
    NemsisMechaTiming t = timing();
    NemsisMechaPoint charge[NEMSIS_MECHA_CHARGE_ARCS * NEMSIS_MECHA_CHARGE_POINTS];
    NemsisMechaPoint bolts[NEMSIS_MECHA_BOLTS * NEMSIS_MECHA_BOLT_POINTS];
    NemsisMechaPoint rings[NEMSIS_MECHA_LAUNCH_RINGS * NEMSIS_MECHA_RING_POINTS];
    NemsisMechaShard trail[NEMSIS_MECHA_TRAIL];
    NemsisMechaPoint drive[NEMSIS_MECHA_DRIVE_ARCS * NEMSIS_MECHA_DRIVE_POINTS];
    NemsisMechaPoint contact[NEMSIS_MECHA_CONTACT_RINGS * NEMSIS_MECHA_CONTACT_POINTS];
    NemsisMechaParticle diamonds[NEMSIS_MECHA_DIAMONDS];
    NemsisMechaPoint impact[NEMSIS_MECHA_IMPACT_ARCS * NEMSIS_MECHA_IMPACT_POINTS];
    NemsisMechaShard sparks[NEMSIS_MECHA_SPARKS];
    NemsisMechaLight lights[NEMSIS_MECHA_LIGHTS];
    double frame;
    int d;
    double distances[3] = {12.0, 180.0, 4000.0};

    /* Rejected input: NULL pointers, bad counts, bad timing, distance and frame. */
    check(!nemsis_mecha_charge(NULL, 5.0, 180.0, charge, 3, 24), "NULL timing must be rejected");
    check(!nemsis_mecha_bolts(&t, 10.0, 180.0, NULL, NEMSIS_MECHA_BOLTS, NEMSIS_MECHA_BOLT_POINTS), "NULL bolt output must be rejected");
    check(!nemsis_mecha_rings(&t, 12.0, 180.0, rings, 0, 33), "zero launch rings must be rejected");
    check(!nemsis_mecha_contact_rings(&t, 22.0, 180.0, contact, 3, 1), "a one-point contact ring must be rejected");
    check(!nemsis_mecha_trail(&t, 18.0, 0.0, trail, NEMSIS_MECHA_TRAIL), "zero distance must be rejected");
    check(!nemsis_mecha_diamonds(&t, 22.0, 6000.0, diamonds, NEMSIS_MECHA_DIAMONDS), "distance above the cap must be rejected");
    check(!nemsis_mecha_sparks(&t, NAN, 180.0, sparks, NEMSIS_MECHA_SPARKS), "a NaN frame must be rejected");
    check(!nemsis_mecha_drive(&t, -1.0, 180.0, drive, NEMSIS_MECHA_DRIVE_ARCS, NEMSIS_MECHA_DRIVE_POINTS), "a negative frame must be rejected");
    check(!nemsis_mecha_lights(&t, 22.0, 180.0, lights, 2), "a short light buffer must be rejected");
    {
        NemsisMechaTiming bad = t;
        bad.impact = bad.launch;
        check(!nemsis_mecha_bolts(&bad, 12.0, 180.0, bolts, NEMSIS_MECHA_BOLTS, NEMSIS_MECHA_BOLT_POINTS), "impact not after launch must be rejected");
        bad = t;
        bad.end = bad.impact;
        check(!nemsis_mecha_impact_arcs(&bad, 24.0, 180.0, impact, NEMSIS_MECHA_IMPACT_ARCS, NEMSIS_MECHA_IMPACT_POINTS), "end not after impact must be rejected");
        bad = t;
        bad.trail_end = bad.trail_start;
        check(!nemsis_mecha_trail(&bad, 18.0, 180.0, trail, NEMSIS_MECHA_TRAIL), "an empty trail window must be rejected");
        bad = t;
        bad.trail_start = -1.0;
        check(!nemsis_mecha_trail(&bad, 18.0, 180.0, trail, NEMSIS_MECHA_TRAIL), "a negative trail start must be rejected");
        bad = t;
        bad.fps = 0.0;
        check(!nemsis_mecha_charge(&bad, 5.0, 180.0, charge, NEMSIS_MECHA_CHARGE_ARCS, NEMSIS_MECHA_CHARGE_POINTS), "zero fps must be rejected");
    }

    /* Before the launch: the fist gathers and lightning crawls. The trail, rings and contact are quiet. */
    check(nemsis_mecha_charge(&t, 8.0, 180.0, charge, NEMSIS_MECHA_CHARGE_ARCS, NEMSIS_MECHA_CHARGE_POINTS), "charge samples before launch");
    check(any_point(charge, NEMSIS_MECHA_CHARGE_ARCS * NEMSIS_MECHA_CHARGE_POINTS), "the fist charge is visible before launch");
    check(nemsis_mecha_bolts(&t, 8.0, 180.0, bolts, NEMSIS_MECHA_BOLTS, NEMSIS_MECHA_BOLT_POINTS), "bolts sample before launch");
    check(any_point(bolts, NEMSIS_MECHA_BOLTS * NEMSIS_MECHA_BOLT_POINTS), "lightning crawls while the fist gathers");
    check(nemsis_mecha_rings(&t, 8.0, 180.0, rings, NEMSIS_MECHA_LAUNCH_RINGS, NEMSIS_MECHA_RING_POINTS), "launch rings sample before launch");
    check(!any_point(rings, NEMSIS_MECHA_LAUNCH_RINGS * NEMSIS_MECHA_RING_POINTS), "launch rings wait for the launch");
    check(nemsis_mecha_trail(&t, 8.0, 180.0, trail, NEMSIS_MECHA_TRAIL), "trail samples before launch");
    check(!any_shard(trail, NEMSIS_MECHA_TRAIL), "the fist trail waits for its window");
    check(nemsis_mecha_contact_rings(&t, 8.0, 180.0, contact, NEMSIS_MECHA_CONTACT_RINGS, NEMSIS_MECHA_CONTACT_POINTS), "contact rings sample before launch");
    check(!any_point(contact, NEMSIS_MECHA_CONTACT_RINGS * NEMSIS_MECHA_CONTACT_POINTS), "contact rings wait for contact");
    check(nemsis_mecha_lights(&t, 8.0, 180.0, lights, NEMSIS_MECHA_LIGHTS), "lights sample before launch");
    check(lights[0].strength > 0.0f, "the fist glows while it gathers");
    check(lights[1].strength == 0.0f, "the trail glow waits for the trail");

    /* Launch: the launch ring opens. */
    check(nemsis_mecha_rings(&t, 12.0, 180.0, rings, NEMSIS_MECHA_LAUNCH_RINGS, NEMSIS_MECHA_RING_POINTS), "launch rings sample just after launch");
    check(any_point(rings, NEMSIS_MECHA_LAUNCH_RINGS * NEMSIS_MECHA_RING_POINTS), "the launch ring opens just after launch");

    /* Trail window: the trail and drive arcs are live. */
    check(nemsis_mecha_trail(&t, 18.0, 180.0, trail, NEMSIS_MECHA_TRAIL), "trail samples mid-window");
    check(any_shard(trail, NEMSIS_MECHA_TRAIL), "the fist trail is visible mid-window");
    check(nemsis_mecha_drive(&t, 18.0, 180.0, drive, NEMSIS_MECHA_DRIVE_ARCS, NEMSIS_MECHA_DRIVE_POINTS), "drive arcs sample mid-window");
    check(any_point(drive, NEMSIS_MECHA_DRIVE_ARCS * NEMSIS_MECHA_DRIVE_POINTS), "the drive arcs sweep with the punch");
    check(nemsis_mecha_lights(&t, 18.0, 180.0, lights, NEMSIS_MECHA_LIGHTS), "lights sample mid-window");
    check(lights[1].strength > 0.0f, "the trail glows at the fist");

    /* Contact: the contact rings, diamonds, impact arcs and sparks appear, and the flash lights. */
    check(nemsis_mecha_contact_rings(&t, 22.0, 180.0, contact, NEMSIS_MECHA_CONTACT_RINGS, NEMSIS_MECHA_CONTACT_POINTS), "contact rings sample at contact");
    check(any_point(contact, NEMSIS_MECHA_CONTACT_RINGS * NEMSIS_MECHA_CONTACT_POINTS), "contact rings open at contact");
    check(nemsis_mecha_diamonds(&t, 22.0, 180.0, diamonds, NEMSIS_MECHA_DIAMONDS), "diamonds sample at contact");
    check(any_particle(diamonds, NEMSIS_MECHA_DIAMONDS), "diamonds fly out at contact");
    check(nemsis_mecha_impact_arcs(&t, 22.0, 180.0, impact, NEMSIS_MECHA_IMPACT_ARCS, NEMSIS_MECHA_IMPACT_POINTS), "impact arcs sample at contact");
    check(any_point(impact, NEMSIS_MECHA_IMPACT_ARCS * NEMSIS_MECHA_IMPACT_POINTS), "impact arcs open at contact");
    check(nemsis_mecha_sparks(&t, 22.0, 180.0, sparks, NEMSIS_MECHA_SPARKS), "sparks sample at contact");
    check(any_shard(sparks, NEMSIS_MECHA_SPARKS), "sparks are thrown at contact");
    check(nemsis_mecha_lights(&t, 22.0, 180.0, lights, NEMSIS_MECHA_LIGHTS), "lights sample at contact");
    check(lights[2].strength > 0.3f, "the contact flash is bright at contact");
    check(fabsf(lights[2].x - 180.0f) < 0.01f, "the contact flash sits at the punch distance");

    /* After the trail window: the trail has gone. */
    check(nemsis_mecha_trail(&t, 33.0, 180.0, trail, NEMSIS_MECHA_TRAIL), "trail samples after its window");
    check(!any_shard(trail, NEMSIS_MECHA_TRAIL), "the fist trail is gone after its window");

    /* Clip end: everything has faded. */
    check(nemsis_mecha_charge(&t, 48.0, 180.0, charge, NEMSIS_MECHA_CHARGE_ARCS, NEMSIS_MECHA_CHARGE_POINTS), "charge samples at clip end");
    check(!any_point(charge, NEMSIS_MECHA_CHARGE_ARCS * NEMSIS_MECHA_CHARGE_POINTS), "the fist charge is gone at clip end");
    check(nemsis_mecha_contact_rings(&t, 48.0, 180.0, contact, NEMSIS_MECHA_CONTACT_RINGS, NEMSIS_MECHA_CONTACT_POINTS), "contact rings sample at clip end");
    check(!any_point(contact, NEMSIS_MECHA_CONTACT_RINGS * NEMSIS_MECHA_CONTACT_POINTS), "contact rings are gone at clip end");
    check(nemsis_mecha_impact_arcs(&t, 48.0, 180.0, impact, NEMSIS_MECHA_IMPACT_ARCS, NEMSIS_MECHA_IMPACT_POINTS), "impact arcs sample at clip end");
    check(!any_point(impact, NEMSIS_MECHA_IMPACT_ARCS * NEMSIS_MECHA_IMPACT_POINTS), "impact arcs are gone at clip end");
    check(nemsis_mecha_lights(&t, 48.0, 180.0, lights, NEMSIS_MECHA_LIGHTS), "lights sample at clip end");
    check(lights[0].strength == 0.0f && lights[1].strength == 0.0f && lights[2].strength == 0.0f, "all lights are out at clip end");

    /* Bounds: every packet stays finite and alpha stays in 0..1 across the clip. */
    for (d = 0; d < 3; ++d) {
        for (frame = 0.0; frame <= 48.0; frame += 0.5) {
            int j;
            int ok = 1;
            double dist = distances[d];
            if (!nemsis_mecha_charge(&t, frame, dist, charge, NEMSIS_MECHA_CHARGE_ARCS, NEMSIS_MECHA_CHARGE_POINTS)) ok = 0;
            for (j = 0; ok && j < NEMSIS_MECHA_CHARGE_ARCS * NEMSIS_MECHA_CHARGE_POINTS; ++j) ok = point_ok(&charge[j]);
            if (!nemsis_mecha_bolts(&t, frame, dist, bolts, NEMSIS_MECHA_BOLTS, NEMSIS_MECHA_BOLT_POINTS)) ok = 0;
            for (j = 0; ok && j < NEMSIS_MECHA_BOLTS * NEMSIS_MECHA_BOLT_POINTS; ++j) ok = point_ok(&bolts[j]);
            if (!nemsis_mecha_rings(&t, frame, dist, rings, NEMSIS_MECHA_LAUNCH_RINGS, NEMSIS_MECHA_RING_POINTS)) ok = 0;
            for (j = 0; ok && j < NEMSIS_MECHA_LAUNCH_RINGS * NEMSIS_MECHA_RING_POINTS; ++j) ok = point_ok(&rings[j]);
            if (!nemsis_mecha_trail(&t, frame, dist, trail, NEMSIS_MECHA_TRAIL)) ok = 0;
            for (j = 0; ok && j < NEMSIS_MECHA_TRAIL; ++j) ok = shard_ok(&trail[j]);
            if (!nemsis_mecha_drive(&t, frame, dist, drive, NEMSIS_MECHA_DRIVE_ARCS, NEMSIS_MECHA_DRIVE_POINTS)) ok = 0;
            for (j = 0; ok && j < NEMSIS_MECHA_DRIVE_ARCS * NEMSIS_MECHA_DRIVE_POINTS; ++j) ok = point_ok(&drive[j]);
            if (!nemsis_mecha_contact_rings(&t, frame, dist, contact, NEMSIS_MECHA_CONTACT_RINGS, NEMSIS_MECHA_CONTACT_POINTS)) ok = 0;
            for (j = 0; ok && j < NEMSIS_MECHA_CONTACT_RINGS * NEMSIS_MECHA_CONTACT_POINTS; ++j) ok = point_ok(&contact[j]);
            if (!nemsis_mecha_diamonds(&t, frame, dist, diamonds, NEMSIS_MECHA_DIAMONDS)) ok = 0;
            for (j = 0; ok && j < NEMSIS_MECHA_DIAMONDS; ++j) ok = particle_ok(&diamonds[j]);
            if (!nemsis_mecha_impact_arcs(&t, frame, dist, impact, NEMSIS_MECHA_IMPACT_ARCS, NEMSIS_MECHA_IMPACT_POINTS)) ok = 0;
            for (j = 0; ok && j < NEMSIS_MECHA_IMPACT_ARCS * NEMSIS_MECHA_IMPACT_POINTS; ++j) ok = point_ok(&impact[j]);
            if (!nemsis_mecha_sparks(&t, frame, dist, sparks, NEMSIS_MECHA_SPARKS)) ok = 0;
            for (j = 0; ok && j < NEMSIS_MECHA_SPARKS; ++j) ok = shard_ok(&sparks[j]);
            if (!nemsis_mecha_lights(&t, frame, dist, lights, NEMSIS_MECHA_LIGHTS)) ok = 0;
            for (j = 0; ok && j < NEMSIS_MECHA_LIGHTS; ++j) ok = light_ok(&lights[j]);
            check(ok, "every packet is finite and in range across the clip");
        }
    }

    /* Determinism: the same frame always gives the same packet. */
    {
        NemsisMechaPoint first[NEMSIS_MECHA_BOLTS * NEMSIS_MECHA_BOLT_POINTS];
        NemsisMechaPoint second[NEMSIS_MECHA_BOLTS * NEMSIS_MECHA_BOLT_POINTS];
        int j;
        int same = 1;
        nemsis_mecha_bolts(&t, 14.5, 180.0, first, NEMSIS_MECHA_BOLTS, NEMSIS_MECHA_BOLT_POINTS);
        nemsis_mecha_bolts(&t, 14.5, 180.0, second, NEMSIS_MECHA_BOLTS, NEMSIS_MECHA_BOLT_POINTS);
        for (j = 0; j < NEMSIS_MECHA_BOLTS * NEMSIS_MECHA_BOLT_POINTS; ++j) {
            if (first[j].x != second[j].x || first[j].y != second[j].y || first[j].alpha != second[j].alpha) same = 0;
        }
        check(same, "samplers are deterministic for the same frame");
    }

    if (failures == 0) {
        printf("mecha reactor breaker: all checks passed\n");
        return 0;
    }
    return 1;
}
