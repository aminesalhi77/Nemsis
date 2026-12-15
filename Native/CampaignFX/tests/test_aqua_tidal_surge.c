/* Offline checks for the Aqua Tidal Surge samplers (PL5).
 * Build and run (ASan and UBSan):
 *   cc -std=c11 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined \
 *      -fno-sanitize-recover=all src/aqua_tidal_surge.c \
 *      tests/test_aqua_tidal_surge.c -o /tmp/aqua_test -lm && /tmp/aqua_test
 */
#include "../src/aqua_tidal_surge.h"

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

static NemsisAquaTiming timing(void) {
    NemsisAquaTiming t;
    t.fps = 24.0;
    t.release = 16.0;
    t.impact = 25.0;
    t.end = 48.0;
    return t;
}

static int any_visible_point(const NemsisAquaPoint *p, int n) {
    int i;
    for (i = 0; i < n; ++i) if (p[i].alpha > 0.0f) return 1;
    return 0;
}

static int any_visible_particle(const NemsisAquaParticle *p, int n) {
    int i;
    for (i = 0; i < n; ++i) if (p[i].alpha > 0.0f) return 1;
    return 0;
}

static int any_visible_shard(const NemsisAquaShard *p, int n) {
    int i;
    for (i = 0; i < n; ++i) if (p[i].alpha > 0.0f) return 1;
    return 0;
}

static int finite_point(const NemsisAquaPoint *p) {
    return isfinite(p->x) && isfinite(p->y) && isfinite(p->width) && isfinite(p->alpha) && p->alpha >= 0.0f && p->alpha <= 1.0f;
}

int main(void) {
    NemsisAquaTiming t = timing();
    NemsisAquaPoint charge[NEMSIS_AQUA_CHARGE_RINGS * NEMSIS_AQUA_CHARGE_POINTS];
    NemsisAquaParticle orbit[NEMSIS_AQUA_ORBIT];
    NemsisAquaPoint body[2 * NEMSIS_AQUA_BODY_COLUMNS];
    NemsisAquaPoint crests[NEMSIS_AQUA_CREST_LINES * NEMSIS_AQUA_CREST_POINTS];
    NemsisAquaParticle foam[NEMSIS_AQUA_FOAM];
    NemsisAquaShard droplets[NEMSIS_AQUA_DROPLETS];
    NemsisAquaParticle bubbles[NEMSIS_AQUA_BUBBLES];
    NemsisAquaPoint ripples[NEMSIS_AQUA_RIPPLE_RINGS * NEMSIS_AQUA_RIPPLE_POINTS];
    NemsisAquaShard splash[NEMSIS_AQUA_SPLASH];
    NemsisAquaPoint rings[NEMSIS_AQUA_IMPACT_RINGS * NEMSIS_AQUA_IMPACT_POINTS];
    NemsisAquaLight lights[NEMSIS_AQUA_LIGHTS];
    NemsisAquaPoint again[NEMSIS_AQUA_BODY_COLUMNS * 2];

    /* Rejected input: NULL pointers, bad counts, bad timing, distance and frame. */
    check(!nemsis_aqua_charge(NULL, 5.0, 300.0, charge, 3, 24), "NULL timing must be rejected");
    check(!nemsis_aqua_body(&t, 30.0, 300.0, NULL, NEMSIS_AQUA_BODY_COLUMNS), "NULL body output must be rejected");
    check(!nemsis_aqua_crests(&t, 30.0, 300.0, crests, 0, 13), "zero crest lines must be rejected");
    check(!nemsis_aqua_ripples(&t, 30.0, 300.0, ripples, 3, 2), "a two-point ripple must be rejected");
    check(!nemsis_aqua_droplets(&t, 30.0, 0.0, droplets, NEMSIS_AQUA_DROPLETS), "zero distance must be rejected");
    check(!nemsis_aqua_splash(&t, 30.0, 6000.0, splash, NEMSIS_AQUA_SPLASH), "distance above the cap must be rejected");
    check(!nemsis_aqua_foam(&t, NAN, 300.0, foam, NEMSIS_AQUA_FOAM), "a NaN frame must be rejected");
    check(!nemsis_aqua_bubbles(&t, -1.0, 300.0, bubbles, NEMSIS_AQUA_BUBBLES), "a negative frame must be rejected");
    check(!nemsis_aqua_lights(&t, 30.0, 300.0, lights, 2), "a short light buffer must be rejected");
    {
        NemsisAquaTiming bad = t;
        bad.impact = bad.release;
        check(!nemsis_aqua_body(&bad, 30.0, 300.0, body, NEMSIS_AQUA_BODY_COLUMNS), "impact not after release must be rejected");
        bad = t;
        bad.end = bad.impact;
        check(!nemsis_aqua_rings(&bad, 30.0, 300.0, rings, NEMSIS_AQUA_IMPACT_RINGS, NEMSIS_AQUA_IMPACT_POINTS), "end not after impact must be rejected");
        bad = t;
        bad.fps = 0.0;
        check(!nemsis_aqua_orbit(&bad, 5.0, 300.0, orbit, NEMSIS_AQUA_ORBIT), "zero fps must be rejected");
    }

    /* Before release: the charge gathers, the torrent is absent, nothing hits the ground. */
    check(nemsis_aqua_charge(&t, 8.0, 300.0, charge, NEMSIS_AQUA_CHARGE_RINGS, NEMSIS_AQUA_CHARGE_POINTS), "charge samples before release");
    check(any_visible_point(charge, NEMSIS_AQUA_CHARGE_RINGS * NEMSIS_AQUA_CHARGE_POINTS), "the orb charge is visible before release");
    check(nemsis_aqua_orbit(&t, 8.0, 300.0, orbit, NEMSIS_AQUA_ORBIT), "orbit samples before release");
    check(any_visible_particle(orbit, NEMSIS_AQUA_ORBIT), "orbit motes are visible while charging");
    check(nemsis_aqua_body(&t, 8.0, 300.0, body, NEMSIS_AQUA_BODY_COLUMNS), "body samples before release");
    check(!any_visible_point(body, 2 * NEMSIS_AQUA_BODY_COLUMNS), "the torrent is hidden before release");
    check(nemsis_aqua_ripples(&t, 8.0, 300.0, ripples, NEMSIS_AQUA_RIPPLE_RINGS, NEMSIS_AQUA_RIPPLE_POINTS), "ripples sample before release");
    check(!any_visible_point(ripples, NEMSIS_AQUA_RIPPLE_RINGS * NEMSIS_AQUA_RIPPLE_POINTS), "floor ripples wait for release");
    check(nemsis_aqua_splash(&t, 8.0, 300.0, splash, NEMSIS_AQUA_SPLASH), "splash samples before contact");
    check(!any_visible_shard(splash, NEMSIS_AQUA_SPLASH), "splash waits for contact");

    /* Mid-travel: the torrent body, crests, droplets, bubbles and ripples are all live. */
    check(nemsis_aqua_body(&t, 21.0, 300.0, body, NEMSIS_AQUA_BODY_COLUMNS), "body samples mid-travel");
    check(any_visible_point(body, 2 * NEMSIS_AQUA_BODY_COLUMNS), "the torrent body is visible mid-travel");
    check(nemsis_aqua_crests(&t, 21.0, 300.0, crests, NEMSIS_AQUA_CREST_LINES, NEMSIS_AQUA_CREST_POINTS), "crests sample mid-travel");
    check(any_visible_point(crests, NEMSIS_AQUA_CREST_LINES * NEMSIS_AQUA_CREST_POINTS), "foam crests are visible mid-travel");
    check(nemsis_aqua_foam(&t, 21.0, 300.0, foam, NEMSIS_AQUA_FOAM), "foam samples mid-travel");
    check(any_visible_particle(foam, NEMSIS_AQUA_FOAM), "foam is visible mid-travel");
    check(nemsis_aqua_droplets(&t, 21.0, 300.0, droplets, NEMSIS_AQUA_DROPLETS), "droplets sample mid-travel");
    check(any_visible_shard(droplets, NEMSIS_AQUA_DROPLETS), "droplets are visible mid-travel");
    check(nemsis_aqua_bubbles(&t, 21.0, 300.0, bubbles, NEMSIS_AQUA_BUBBLES), "bubbles sample mid-travel");
    check(nemsis_aqua_ripples(&t, 21.0, 300.0, ripples, NEMSIS_AQUA_RIPPLE_RINGS, NEMSIS_AQUA_RIPPLE_POINTS), "ripples sample just after release");
    check(any_visible_point(ripples, NEMSIS_AQUA_RIPPLE_RINGS * NEMSIS_AQUA_RIPPLE_POINTS), "floor ripples open after release");

    /* At contact: the splash starts and the impact rings open. */
    check(nemsis_aqua_splash(&t, 26.0, 300.0, splash, NEMSIS_AQUA_SPLASH), "splash samples just after contact");
    check(any_visible_shard(splash, NEMSIS_AQUA_SPLASH), "splash is visible just after contact");
    check(nemsis_aqua_rings(&t, 26.0, 300.0, rings, NEMSIS_AQUA_IMPACT_RINGS, NEMSIS_AQUA_IMPACT_POINTS), "impact rings sample just after contact");
    check(any_visible_point(rings, NEMSIS_AQUA_IMPACT_RINGS * NEMSIS_AQUA_IMPACT_POINTS), "impact rings open at contact");
    check(nemsis_aqua_lights(&t, 25.0, 300.0, lights, NEMSIS_AQUA_LIGHTS), "lights sample at contact");
    check(lights[1].strength > 0.5f, "contact light is bright at impact");

    /* Clip end: everything has faded. */
    check(nemsis_aqua_rings(&t, 48.0, 300.0, rings, NEMSIS_AQUA_IMPACT_RINGS, NEMSIS_AQUA_IMPACT_POINTS), "impact rings sample at clip end");
    check(!any_visible_point(rings, NEMSIS_AQUA_IMPACT_RINGS * NEMSIS_AQUA_IMPACT_POINTS), "impact rings are gone at clip end");
    check(nemsis_aqua_lights(&t, 48.0, 300.0, lights, NEMSIS_AQUA_LIGHTS), "lights sample at clip end");
    check(lights[1].strength == 0.0f, "contact light is out at clip end");

    /* Bounds: values stay finite and alpha stays in 0..1 across the clip and several distances. */
    {
        double distances[3] = {12.0, 300.0, 4000.0};
        int d;
        for (d = 0; d < 3; ++d) {
            double frame;
            for (frame = 0.0; frame <= 48.0; frame += 0.5) {
                int j;
                check(nemsis_aqua_body(&t, frame, distances[d], body, NEMSIS_AQUA_BODY_COLUMNS), "body stays valid across the clip");
                for (j = 0; j < 2 * NEMSIS_AQUA_BODY_COLUMNS; ++j) check(finite_point(&body[j]), "body values stay finite and in range");
                check(nemsis_aqua_rings(&t, frame, distances[d], rings, NEMSIS_AQUA_IMPACT_RINGS, NEMSIS_AQUA_IMPACT_POINTS), "rings stay valid across the clip");
                for (j = 0; j < NEMSIS_AQUA_IMPACT_RINGS * NEMSIS_AQUA_IMPACT_POINTS; ++j) check(finite_point(&rings[j]), "ring values stay finite and in range");
                check(nemsis_aqua_charge(&t, frame, distances[d], charge, NEMSIS_AQUA_CHARGE_RINGS, NEMSIS_AQUA_CHARGE_POINTS), "charge stays valid across the clip");
                for (j = 0; j < NEMSIS_AQUA_CHARGE_RINGS * NEMSIS_AQUA_CHARGE_POINTS; ++j) check(finite_point(&charge[j]), "charge values stay finite and in range");
            }
        }
    }

    /* Determinism: the same frame gives the same output, every time. */
    check(nemsis_aqua_body(&t, 21.5, 300.0, body, NEMSIS_AQUA_BODY_COLUMNS), "body samples once");
    check(nemsis_aqua_body(&t, 21.5, 300.0, again, NEMSIS_AQUA_BODY_COLUMNS), "body samples twice");
    check(memcmp(body, again, sizeof(body)) == 0, "body is deterministic for the same frame");

    if (failures == 0) {
        printf("aqua tidal surge: all checks passed\n");
        return 0;
    }
    fprintf(stderr, "aqua tidal surge: %d check(s) failed\n", failures);
    return 1;
}
