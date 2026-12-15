/* Umbra Abyssal Maw (PL9): pure samplers for the mouth charge and motes, the release floor,
 * the surge strands and jaws, the maw motes, the contact arcs and rays, and the lights.
 * Units are caller units (pixels / unit). Nothing here reads game state. */
#include "umbra_abyssal_maw.h"

#include <math.h>
#include <stddef.h>

#define NEMSIS_UMBRA_PI 3.14159265358979323846
#define NEMSIS_UMBRA_TAU (2.0 * NEMSIS_UMBRA_PI)

#define NEMSIS_UMBRA_MAX_FPS 240.0
#define NEMSIS_UMBRA_MAX_FRAME 1000.0
#define NEMSIS_UMBRA_MAX_DISTANCE 5000.0

#define NEMSIS_UMBRA_CHARGE_START 3.0  /* the charge begins to gather after this frame */
#define NEMSIS_UMBRA_FLOOR_LIFE 0.8    /* seconds the release floor takes to fade */
#define NEMSIS_UMBRA_IMPACT_LIFE 0.85  /* seconds the contact arcs and rays take to fade */
#define NEMSIS_UMBRA_SURGE_TAIL 0.18   /* seconds the surge takes to fade after sustain_end */

/* Stage snapshot, computed once per frame. Every layer reads from this. */
typedef struct {
    double t;          /* seconds on the attack clock */
    double distance;
    double charge;     /* 0..1 while gathering before release, 0 after */
    double reach;      /* 0..1 surge progress from release to contact */
    double head_x;     /* surge head in mouth space: reach * distance */
    double surge_fade; /* 1 while held, falls over the tail after sustain_end, 0 before release */
    double floor_age;  /* seconds since release, negative before */
    double floor_fade;
    double impact_age; /* seconds since contact, negative before */
    double impact_fade;
} NemsisUmbraStage;

static double clamp01(double v) {
    if (v < 0.0) return 0.0;
    if (v > 1.0) return 1.0;
    return v;
}

static double smooth01(double v) {
    double c = clamp01(v);
    return c * c * (3.0 - 2.0 * c);
}

static int finite_in(double v, double low, double high) {
    return isfinite(v) && v >= low && v <= high;
}

/* Stable hash in 0..1 from an integer seed. */
static double hash01(int seed) {
    double v = sin((double)seed * 12.9898 + 78.233) * 43758.5453;
    return v - floor(v);
}

/* Fade for an effect that starts at age 0 and lasts `life` seconds. 0 before and after. */
static double age_fade(double age, double life) {
    if (age < 0.0 || age >= life) return 0.0;
    return 1.0 - clamp01(age / life);
}

static int valid_timing(const NemsisUmbraTiming *t, double distance) {
    if (t == NULL) return 0;
    if (!finite_in(t->fps, 1.0, NEMSIS_UMBRA_MAX_FPS)) return 0;
    if (!finite_in(t->release, 1.0, NEMSIS_UMBRA_MAX_FRAME)) return 0;
    if (!finite_in(t->impact, t->release + 1.0, NEMSIS_UMBRA_MAX_FRAME)) return 0;
    if (!finite_in(t->sustain_end, t->impact, NEMSIS_UMBRA_MAX_FRAME)) return 0;
    if (!finite_in(t->end, t->impact + 1.0, NEMSIS_UMBRA_MAX_FRAME)) return 0;
    if (!finite_in(distance, 1.0, NEMSIS_UMBRA_MAX_DISTANCE)) return 0;
    return 1;
}

static int valid_input(const NemsisUmbraTiming *t, double frame, double distance) {
    if (!valid_timing(t, distance)) return 0;
    return finite_in(frame, 0.0, NEMSIS_UMBRA_MAX_FRAME);
}

static void make_stage(const NemsisUmbraTiming *t, double frame, double distance, NemsisUmbraStage *s) {
    double release_t = t->release / t->fps;
    double impact_t = t->impact / t->fps;
    double until = t->sustain_end / t->fps;
    double charge_span = t->release - NEMSIS_UMBRA_CHARGE_START;
    s->t = frame / t->fps;
    s->distance = distance;
    /* Charge is windup only: it gathers from frame 3 until release, then stops. */
    if (frame > NEMSIS_UMBRA_CHARGE_START && frame < t->release && charge_span > 0.0) {
        s->charge = smooth01((frame - NEMSIS_UMBRA_CHARGE_START) / charge_span);
    } else {
        s->charge = 0.0;
    }
    s->reach = clamp01((s->t - release_t) / (impact_t - release_t));
    s->head_x = s->reach * distance;
    if (s->t < release_t) {
        s->surge_fade = 0.0;
    } else {
        s->surge_fade = clamp01((until + NEMSIS_UMBRA_SURGE_TAIL - s->t) / NEMSIS_UMBRA_SURGE_TAIL);
    }
    s->floor_age = s->t - release_t;
    s->floor_fade = age_fade(s->floor_age, NEMSIS_UMBRA_FLOOR_LIFE);
    s->impact_age = s->t - impact_t;
    s->impact_fade = age_fade(s->impact_age, NEMSIS_UMBRA_IMPACT_LIFE);
}

/* Charge arcs around the mouth. They turn in opposite directions and tighten as it gathers. */
int nemsis_umbra_charge(const NemsisUmbraTiming *t, double frame, double distance,
    NemsisUmbraPoint *out, int arcs, int points) {
    NemsisUmbraStage s;
    int a, j;
    if (out == NULL || arcs < 1 || points < 2) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (a = 0; a < arcs; ++a) {
        double radius = 18.0 + 10.0 * (double)a + 18.0 * s.charge;
        double start = s.t * (a % 2 == 0 ? 1.5 : -1.1);
        for (j = 0; j < points; ++j) {
            double u = (double)j / (double)(points - 1);
            double ang = start + u * NEMSIS_UMBRA_PI * 1.6;
            NemsisUmbraPoint *p = &out[a * points + j];
            p->x = (float)(cos(ang) * radius);
            p->y = (float)(sin(ang) * radius);
            p->width = (float)(1.5 + s.charge);
            p->alpha = (float)clamp01(s.charge * 0.55);
        }
    }
    return 1;
}

/* Motes that orbit the mouth and streak in toward it while it gathers. */
int nemsis_umbra_motes(const NemsisUmbraTiming *t, double frame, double distance,
    NemsisUmbraShard *out, int count) {
    NemsisUmbraStage s;
    int i;
    if (out == NULL || count < 1) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (i = 0; i < count; ++i) {
        double phase = fmod(s.t * 1.2 + (double)i / (double)count, 1.0);
        double angle = (double)i * NEMSIS_UMBRA_TAU / (double)count - s.t * 1.7;
        double radius = 50.0 - 32.0 * phase;
        double ax = cos(angle) * radius;
        double ay = sin(angle) * radius;
        double length = 0.25 * radius;
        NemsisUmbraShard *p = &out[i];
        /* The streak runs from the mote toward the mouth. */
        p->x = (float)ax;
        p->y = (float)ay;
        p->angle = (float)(atan2(-ay, -ax));
        p->length = (float)length;
        p->alpha = (float)clamp01(s.charge * sin(phase * NEMSIS_UMBRA_PI) * 0.75);
    }
    return 1;
}

/* Floor rings under the attacker's feet, from release. Sampled in feet space. */
int nemsis_umbra_floor(const NemsisUmbraTiming *t, double frame, double distance,
    NemsisUmbraPoint *out, int rings, int points) {
    NemsisUmbraStage s;
    int r, j;
    if (out == NULL || rings < 1 || points < 3) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (r = 0; r < rings; ++r) {
        double age = s.floor_age < 0.0 ? 0.0 : s.floor_age;
        double radius = 22.0 + age * (110.0 + 30.0 * (double)r);
        for (j = 0; j < points; ++j) {
            double ang = (double)j * NEMSIS_UMBRA_TAU / (double)(points - 1);
            NemsisUmbraPoint *p = &out[r * points + j];
            p->x = (float)(cos(ang) * radius);
            p->y = (float)(sin(ang) * radius * 0.2);
            p->width = (float)(3.0 - 0.5 * (double)r);
            p->alpha = (float)clamp01(s.floor_fade * (0.6 - 0.1 * (double)r));
        }
    }
    return 1;
}

/* Surge strands from the mouth to the head. Each strand waves across the path and holds
 * until sustain_end. The wrapper adds the smoke band in a shader. */
int nemsis_umbra_surge(const NemsisUmbraTiming *t, double frame, double distance,
    NemsisUmbraPoint *out, int strands, int points) {
    NemsisUmbraStage s;
    int k, i;
    if (out == NULL || strands < 1 || points < 2) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (k = 0; k < strands; ++k) {
        for (i = 0; i < points; ++i) {
            double u = (double)i / (double)(points - 1);
            double wave = sin(u * 17.0 - s.t * 8.0 + (double)k * NEMSIS_UMBRA_PI) * (10.0 + u * 35.0);
            NemsisUmbraPoint *p = &out[k * points + i];
            p->x = (float)(u * s.head_x);
            p->y = (float)wave;
            p->width = 2.0f;
            p->alpha = (float)clamp01(s.surge_fade * 0.48 * sin(u * NEMSIS_UMBRA_PI));
        }
    }
    return 1;
}

/* Jaw arcs that open either side of the surge head. */
int nemsis_umbra_jaws(const NemsisUmbraTiming *t, double frame, double distance,
    NemsisUmbraPoint *out, int jaws, int points) {
    NemsisUmbraStage s;
    int k, i;
    if (out == NULL || jaws < 1 || points < 2) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (k = 0; k < jaws; ++k) {
        double sign = k == 0 ? -1.0 : 1.0;
        for (i = 0; i < points; ++i) {
            double u = (double)i / (double)(points - 1);
            NemsisUmbraPoint *p = &out[k * points + i];
            p->x = (float)(s.head_x - (1.0 - u) * 80.0);
            p->y = (float)(sign * sin(u * NEMSIS_UMBRA_PI) * 48.0);
            p->width = 3.5f;
            p->alpha = (float)clamp01(s.surge_fade * 0.75);
        }
    }
    return 1;
}

/* Diamond motes that drift back from the surge head. */
int nemsis_umbra_maw_motes(const NemsisUmbraTiming *t, double frame, double distance,
    NemsisUmbraParticle *out, int count) {
    NemsisUmbraStage s;
    int i;
    if (out == NULL || count < 1) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (i = 0; i < count; ++i) {
        double phase = fmod(s.t * 1.1 + (double)i * 0.17, 1.0);
        NemsisUmbraParticle *p = &out[i];
        p->x = (float)(s.head_x - phase * 85.0);
        p->y = (float)(sin((double)i * 2.1 + s.t * 3.0) * (12.0 + phase * 36.0));
        p->alpha = (float)clamp01(s.surge_fade * (1.0 - phase) * 0.8);
        p->size = (float)(8.0 * (1.0 - phase * 0.5));
        p->hue = 0.78f;
    }
    return 1;
}

/* Contact arcs in contact space. They are radial and fade after contact. */
int nemsis_umbra_impact_arcs(const NemsisUmbraTiming *t, double frame, double distance,
    NemsisUmbraPoint *out, int arcs, int points) {
    NemsisUmbraStage s;
    int a, j;
    double age;
    if (out == NULL || arcs < 1 || points < 2) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    age = s.impact_age < 0.0 ? 0.0 : s.impact_age;
    for (a = 0; a < arcs; ++a) {
        double radius = 14.0 + age * (90.0 + 30.0 * (double)a);
        double start = age * (1.0 + (double)a);
        for (j = 0; j < points; ++j) {
            double u = (double)j / (double)(points - 1);
            double ang = start + u * NEMSIS_UMBRA_TAU * 0.8;
            NemsisUmbraPoint *p = &out[a * points + j];
            p->x = (float)(cos(ang) * radius);
            p->y = (float)(sin(ang) * radius);
            p->width = (float)(1.5 + 0.5 * (double)a);
            p->alpha = (float)clamp01(s.impact_fade * 0.6 * (1.0 - 0.2 * (double)a));
        }
    }
    return 1;
}

/* Rays that fly out from contact, in contact space. */
int nemsis_umbra_rays(const NemsisUmbraTiming *t, double frame, double distance,
    NemsisUmbraParticle *out, int count) {
    NemsisUmbraStage s;
    int i;
    double age;
    if (out == NULL || count < 1) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    age = s.impact_age < 0.0 ? 0.0 : s.impact_age;
    for (i = 0; i < count; ++i) {
        double ray = (double)i * NEMSIS_UMBRA_TAU / (double)count + hash01(i) * 0.25;
        double reach = age * (45.0 + hash01(i + 10) * 100.0);
        NemsisUmbraParticle *p = &out[i];
        p->x = (float)(cos(ray) * reach);
        p->y = (float)(sin(ray) * reach);
        p->alpha = (float)clamp01(s.impact_fade * 0.8);
        p->size = (float)(5.0 * s.impact_fade);
        p->hue = 0.8f;
    }
    return 1;
}

/* Lights: the mouth while it gathers (0), the surge head (1), and the contact flash (2). */
int nemsis_umbra_lights(const NemsisUmbraTiming *t, double frame, double distance,
    NemsisUmbraLight *out, int count) {
    NemsisUmbraStage s;
    if (out == NULL || count < NEMSIS_UMBRA_LIGHTS) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);

    out[0].x = 0.0f;
    out[0].y = 0.0f;
    out[0].strength = (float)(0.35 * s.charge);
    out[0].diameter = (float)(55.0 + 115.0 * s.charge);
    out[0].hue = 0.77f;

    out[1].x = (float)s.head_x;
    out[1].y = 0.0f;
    out[1].strength = (float)(0.28 * s.surge_fade);
    out[1].diameter = 115.0f;
    out[1].hue = 0.77f;

    out[2].x = (float)distance;
    out[2].y = 0.0f;
    out[2].strength = (float)(0.38 * s.impact_fade);
    out[2].diameter = (float)(100.0 + (s.impact_age < 0.0 ? 0.0 : s.impact_age) * 90.0);
    out[2].hue = 0.77f;
    return 1;
}
