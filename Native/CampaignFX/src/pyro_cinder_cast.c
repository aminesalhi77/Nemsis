/* Pyro Cinder Cast (PL6): pure samplers for the orb charge, the cinder bolt and its
 * trail, the launch burst, floor rings, the contact burst, the scorch and the lights.
 * Units are caller units (pixels / unit). Nothing here reads game state. */
#include "pyro_cinder_cast.h"

#include <math.h>
#include <stddef.h>

#define NEMSIS_PYRO_PI 3.14159265358979323846
#define NEMSIS_PYRO_TAU (2.0 * NEMSIS_PYRO_PI)

/* Upper bounds that keep every sampler finite and bounded. */
#define NEMSIS_PYRO_MAX_FPS 240.0
#define NEMSIS_PYRO_MAX_FRAME 1000.0
#define NEMSIS_PYRO_MAX_DISTANCE 5000.0

/* Seconds and frames for each presentation stage. */
#define NEMSIS_PYRO_BOLT_RAMP 1.5      /* frames the bolt takes to appear after release */
#define NEMSIS_PYRO_BOLT_FADE 1.0      /* frames the bolt takes to vanish at contact */
#define NEMSIS_PYRO_CHARGE_FADE 6.0    /* frames the orb charge takes to collapse */
#define NEMSIS_PYRO_LAUNCH_LIFE 0.35   /* seconds the launch burst lasts */
#define NEMSIS_PYRO_FLOOR_LIFE 0.8     /* seconds a floor ring expands and fades */
#define NEMSIS_PYRO_CONTACT_LIFE 0.9   /* seconds the impact rings take to fade */
#define NEMSIS_PYRO_RING_STAGGER 0.08  /* seconds between the two impact rings */
#define NEMSIS_PYRO_SCORCH_LIFE 2.0    /* seconds the scorch mark takes to cool */
#define NEMSIS_PYRO_SPARK_LIFE 0.9     /* seconds a falling spark lives */
#define NEMSIS_PYRO_GRAVITY 220.0      /* units per second squared, pulls sparks down */

/* Stage snapshot, computed once per frame. Every layer reads from this. */
typedef struct {
    double frame;
    double fps;
    double t;            /* seconds on the attack clock */
    double distance;
    double release;
    double impact;
    double end;
    double span;         /* frames the bolt takes from release to contact */
    double progress;     /* 0..1 linear bolt progress */
    double head;         /* bolt head in bolt units, 0 before release */
    double bolt_on;      /* 0..1 bolt presence, ramps in after release, gone at contact */
    double charge;       /* 0..1 orb charge before release */
    double charge_out;   /* 1 until release, then collapses to 0 */
    double hold;         /* 1 until contact, then fades to 0 at the clip end */
    double release_age;  /* seconds since release, negative before */
    double contact_age;  /* seconds since contact, negative before */
    double contact_fade; /* 1 at contact, eases to 0 over the contact life */
} NemsisPyroStage;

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

/* Stable hash in 0..1 from an integer seed. The same seed always gives the same value. */
static double hash01(int seed) {
    double v = sin((double)seed * 12.9898 + 78.233) * 43758.5453;
    return v - floor(v);
}

/* Wraps any value into 0..1. Used for looping particle phases. */
static double wrap01(double v) {
    return v - floor(v);
}

static int valid_timing(const NemsisPyroTiming *t, double distance) {
    if (t == NULL) return 0;
    if (!finite_in(t->fps, 1.0, NEMSIS_PYRO_MAX_FPS)) return 0;
    if (!finite_in(t->release, 1.0, NEMSIS_PYRO_MAX_FRAME)) return 0;
    if (!finite_in(t->impact, t->release + 1.0, NEMSIS_PYRO_MAX_FRAME)) return 0;
    if (!finite_in(t->end, t->impact + 1.0, NEMSIS_PYRO_MAX_FRAME)) return 0;
    if (!finite_in(distance, 1.0, NEMSIS_PYRO_MAX_DISTANCE)) return 0;
    return 1;
}

static int valid_input(const NemsisPyroTiming *t, double frame, double distance) {
    if (!valid_timing(t, distance)) return 0;
    return finite_in(frame, 0.0, NEMSIS_PYRO_MAX_FRAME);
}

static void make_stage(const NemsisPyroTiming *t, double frame, double distance, NemsisPyroStage *s) {
    s->frame = frame;
    s->fps = t->fps;
    s->t = frame / t->fps;
    s->distance = distance;
    s->release = t->release;
    s->impact = t->impact;
    s->end = t->end;
    s->span = t->impact - t->release;
    s->progress = clamp01((frame - t->release) / s->span);
    s->head = distance * s->progress;
    s->bolt_on = clamp01((frame - t->release) / NEMSIS_PYRO_BOLT_RAMP) * (1.0 - clamp01((frame - t->impact) / NEMSIS_PYRO_BOLT_FADE));
    s->charge = smooth01(frame / t->release);
    s->charge_out = 1.0 - smooth01((frame - t->release) / NEMSIS_PYRO_CHARGE_FADE);
    s->hold = 1.0 - smooth01((frame - t->impact) / (t->end - t->impact));
    s->release_age = (frame - t->release) / t->fps;
    s->contact_age = (frame - t->impact) / t->fps;
    s->contact_fade = s->contact_age < 0.0 ? 0.0 : 1.0 - smooth01(s->contact_age / NEMSIS_PYRO_CONTACT_LIFE);
}

/* Orb charge: coil arcs that spin around the orb and tighten toward release. Each ring
 * spins the other way. The coil collapses once the bolt leaves. */
int nemsis_pyro_charge(const NemsisPyroTiming *t, double frame, double distance,
    NemsisPyroPoint *out, int rings, int points) {
    NemsisPyroStage s;
    int r, j;
    if (out == NULL || rings < 1 || points < 2) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (r = 0; r < rings; ++r) {
        double radius = 9.0 + (double)r * 5.0 + s.charge * 11.0;
        double spin = s.t * (r % 2 == 0 ? 2.6 : -2.6) + (double)r * 2.1;
        double sweep = NEMSIS_PYRO_PI * (0.9 + 0.5 * s.charge);
        double base = s.charge * s.charge_out;
        for (j = 0; j < points; ++j) {
            double u = (double)j / (double)(points - 1);
            double a = spin + u * sweep;
            double flicker = 0.75 + 0.25 * sin(s.t * 23.0 + (double)(j + r * 7));
            NemsisPyroPoint *p = &out[r * points + j];
            p->x = (float)(cos(a) * radius);
            p->y = (float)(sin(a) * radius);
            p->width = (float)((1.1 + 0.9 * s.charge) * (1.0 - 0.3 * u));
            p->alpha = (float)clamp01(base * flicker * (1.0 - 0.35 * u));
        }
    }
    return 1;
}

/* Motes that orbit the orb while it charges, hot and small. They fade with the coil. */
int nemsis_pyro_motes(const NemsisPyroTiming *t, double frame, double distance,
    NemsisPyroParticle *out, int count) {
    NemsisPyroStage s;
    int i;
    if (out == NULL || count < 1) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (i = 0; i < count; ++i) {
        double seed = hash01(i * 7 + 3);
        double angle = (double)i * NEMSIS_PYRO_TAU / (double)count + s.t * (1.6 + seed * 1.4);
        double radius = 16.0 + 9.0 * s.charge + 6.0 * seed;
        double pulse = 0.45 + 0.55 * sin(s.t * 9.0 + (double)i);
        NemsisPyroParticle *p = &out[i];
        p->x = (float)(cos(angle) * radius);
        p->y = (float)(sin(angle) * radius);
        p->alpha = (float)clamp01(s.charge * s.charge_out * pulse * 0.9);
        p->size = (float)(1.2 + 1.6 * seed);
        p->hue = (float)(0.05 + 0.05 * hash01(i + 91));
    }
    return 1;
}

/* The cinder bolt: a core strand and a wider halo strand from the orb to the head.
 * Points 0..columns-1 are the core, points columns..2*columns-1 the halo. The bolt is
 * brightest at the head, flickers, and never draws past the head. */
int nemsis_pyro_bolt(const NemsisPyroTiming *t, double frame, double distance,
    NemsisPyroPoint *out, int columns) {
    NemsisPyroStage s;
    int i;
    if (out == NULL || columns < 2) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (i = 0; i < columns; ++i) {
        double u = (double)i / (double)(columns - 1);
        double x = u * s.head;
        double wobble = (sin(u * 14.0 - s.t * 19.0) * 1.4 + sin(u * 31.0 + s.t * 9.0) * 0.6) * u;
        NemsisPyroPoint *core = &out[i];
        NemsisPyroPoint *halo = &out[columns + i];
        core->x = (float)x;
        core->y = (float)wobble;
        core->width = (float)(3.4 - 1.8 * u);
        core->alpha = (float)clamp01(s.bolt_on * (0.35 + 0.65 * u));
        halo->x = (float)x;
        halo->y = (float)(wobble * 1.3);
        halo->width = (float)(9.0 - 4.0 * u);
        halo->alpha = (float)clamp01(s.bolt_on * 0.22 * u);
    }
    return 1;
}

/* Wisps: slow spiral sparks that trail behind the head while the bolt flies. */
int nemsis_pyro_wisps(const NemsisPyroTiming *t, double frame, double distance,
    NemsisPyroParticle *out, int count) {
    NemsisPyroStage s;
    int i;
    if (out == NULL || count < 1) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (i = 0; i < count; ++i) {
        double phase = wrap01(s.t * 1.4 + (double)i / (double)count);
        double x = s.head - phase * 42.0;
        double y = sin((double)i * 2.3 + s.t * 5.0) * (5.0 + phase * 13.0);
        NemsisPyroParticle *p = &out[i];
        p->x = (float)(x < 0.0 ? 0.0 : x);
        p->y = (float)y;
        p->alpha = (float)clamp01(s.bolt_on * (1.0 - phase) * 0.7);
        p->size = (float)(1.0 + phase * 1.8);
        p->hue = (float)(0.09 + 0.03 * hash01(i + 17));
    }
    return 1;
}

/* Embers: fast, small sparks thrown backward off the head. */
int nemsis_pyro_embers(const NemsisPyroTiming *t, double frame, double distance,
    NemsisPyroParticle *out, int count) {
    NemsisPyroStage s;
    int i;
    if (out == NULL || count < 1) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (i = 0; i < count; ++i) {
        double phase = wrap01(s.t * 1.9 + hash01(i));
        double x = s.head - phase * 70.0;
        double y = sin((double)i * 1.7 + s.t * 6.0) * (4.0 + phase * 22.0);
        NemsisPyroParticle *p = &out[i];
        p->x = (float)(x < 0.0 ? 0.0 : x);
        p->y = (float)y;
        p->alpha = (float)clamp01(s.bolt_on * (1.0 - phase) * 0.9);
        p->size = (float)(0.9 + (1.0 - phase) * 1.3);
        p->hue = (float)(0.06 + 0.05 * hash01(i + 5));
    }
    return 1;
}

/* Smoke: dark warm puffs that rise along the bolt's path, while the bolt flies and for a
 * short time after contact at the target. */
int nemsis_pyro_smoke(const NemsisPyroTiming *t, double frame, double distance,
    NemsisPyroParticle *out, int count) {
    NemsisPyroStage s;
    int i;
    double live;
    if (out == NULL || count < 1) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    live = s.release_age >= 0.0 ? s.hold : 0.0;
    for (i = 0; i < count; ++i) {
        double phase = wrap01(s.t * 0.45 + (double)i / (double)count);
        double x = s.head * (0.25 + 0.75 * phase);
        double y = sin((double)i * 3.1 + phase * 4.0) * (8.0 + phase * 16.0) - phase * 12.0;
        NemsisPyroParticle *p = &out[i];
        p->x = (float)x;
        p->y = (float)y;
        p->alpha = (float)clamp01(live * sin(phase * NEMSIS_PYRO_PI) * 0.24);
        p->size = (float)(6.0 + phase * 18.0);
        p->hue = (float)(0.05 + 0.01 * hash01(i + 61));
    }
    return 1;
}

/* Launch burst: sparks thrown outward from the orb at release. Short-lived, then gone. */
int nemsis_pyro_launch(const NemsisPyroTiming *t, double frame, double distance,
    NemsisPyroShard *out, int count) {
    NemsisPyroStage s;
    int i;
    double k;
    if (out == NULL || count < 1) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    k = clamp01(s.release_age / NEMSIS_PYRO_LAUNCH_LIFE);
    for (i = 0; i < count; ++i) {
        double seed = hash01(i + 3);
        double angle = (double)i * NEMSIS_PYRO_TAU / (double)count + seed * 0.4;
        double radius = 4.0 + 36.0 * k * (0.5 + hash01(i + 13));
        double live = s.release_age >= 0.0 ? (1.0 - k) * 0.9 : 0.0;
        NemsisPyroShard *p = &out[i];
        p->x = (float)(cos(angle) * radius);
        p->y = (float)(sin(angle) * radius);
        p->angle = (float)angle;
        p->length = (float)((6.0 + 10.0 * (1.0 - k)) * (0.6 + 0.4 * hash01(i + 9)));
        p->alpha = (float)clamp01(live);
    }
    return 1;
}

/* Floor rings under the Pyro's feet (floor space). They open at release and expand outward,
 * flattened for the ground plane, then fade by the ring's lifetime. */
int nemsis_pyro_floor(const NemsisPyroTiming *t, double frame, double distance,
    NemsisPyroPoint *out, int rings, int points) {
    NemsisPyroStage s;
    int r, j;
    if (out == NULL || rings < 1 || points < 2) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (r = 0; r < rings; ++r) {
        double radius = 12.0 + s.release_age * (90.0 + 30.0 * (double)r);
        double fade = s.release_age < 0.0 ? 0.0 : 1.0 - smooth01(s.release_age / NEMSIS_PYRO_FLOOR_LIFE);
        for (j = 0; j < points; ++j) {
            double angle = (double)j * NEMSIS_PYRO_TAU / (double)(points - 1);
            NemsisPyroPoint *p = &out[r * points + j];
            p->x = (float)(cos(angle) * radius);
            p->y = (float)(sin(angle) * radius * 0.2);
            p->width = (float)(3.0 - 0.5 * (double)r);
            p->alpha = (float)clamp01(fade * (0.62 - 0.1 * (double)r));
        }
    }
    return 1;
}

/* Impact rings in contact space: two broken, flattened rings that open at contact.
 * The second ring is smaller and a little later, so the hit reads as a double pop. */
int nemsis_pyro_rings(const NemsisPyroTiming *t, double frame, double distance,
    NemsisPyroPoint *out, int rings, int points) {
    NemsisPyroStage s;
    int r, j;
    if (out == NULL || rings < 1 || points < 2) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (r = 0; r < rings; ++r) {
        double rage = s.contact_age - (double)r * NEMSIS_PYRO_RING_STAGGER;
        double age = rage < 0.0 ? 0.0 : rage;
        double radius = 10.0 + age * 110.0 - (double)r * 10.0;
        double fade = rage < 0.0 ? 0.0 : 1.0 - smooth01(rage / NEMSIS_PYRO_CONTACT_LIFE);
        for (j = 0; j < points; ++j) {
            double angle = (double)j * NEMSIS_PYRO_TAU / (double)(points - 1);
            double gap = 0.5 + 0.5 * sin(angle * 3.0 + (double)r * 1.7 + age * 2.0);
            NemsisPyroPoint *p = &out[r * points + j];
            p->x = (float)(cos(angle) * radius);
            p->y = (float)(sin(angle) * radius * 0.25);
            p->width = (float)(3.2 - 0.8 * (double)r);
            p->alpha = (float)clamp01(clamp01(gap * 1.4) * fade * 0.85);
        }
    }
    return 1;
}

/* Scorch mark in contact space: a slightly irregular dark ring under the impact that
 * grows a little and cools over NEMSIS_PYRO_SCORCH_LIFE. The wrapper fills it. */
int nemsis_pyro_scorch(const NemsisPyroTiming *t, double frame, double distance,
    NemsisPyroPoint *out, int points) {
    NemsisPyroStage s;
    int j;
    double alpha;
    if (out == NULL || points < 3) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    alpha = s.contact_age < 0.0 ? 0.0 : (1.0 - clamp01(s.contact_age / NEMSIS_PYRO_SCORCH_LIFE)) * 0.6;
    for (j = 0; j < points; ++j) {
        double angle = (double)j * NEMSIS_PYRO_TAU / (double)(points - 1);
        double jitter = 1.0 + 0.12 * sin(angle * 5.0 + 1.3) + 0.06 * sin(angle * 9.0);
        double radius = (18.0 + clamp01(s.contact_age) * 4.0) * jitter;
        NemsisPyroPoint *p = &out[j];
        p->x = (float)(cos(angle) * radius);
        p->y = (float)(sin(angle) * radius * 0.35);
        p->width = 6.0f;
        p->alpha = (float)clamp01(alpha);
    }
    return 1;
}

/* Falling sparks in contact space. They leave the impact point in a cone that points up,
 * are pulled down by gravity, and streak in the direction they are moving. */
int nemsis_pyro_sparks(const NemsisPyroTiming *t, double frame, double distance,
    NemsisPyroShard *out, int count) {
    NemsisPyroStage s;
    int i;
    if (out == NULL || count < 1) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (i = 0; i < count; ++i) {
        double seed = hash01(i + 31);
        double a = -NEMSIS_PYRO_PI / 2.0 + (hash01(i + 7) - 0.5) * 2.4;
        double speed = 70.0 + 90.0 * seed;
        double age = s.contact_age < 0.0 ? 0.0 : s.contact_age;
        double vx = cos(a) * speed;
        double vy = sin(a) * speed;
        double vy_now = vy + NEMSIS_PYRO_GRAVITY * age;
        NemsisPyroShard *p = &out[i];
        p->x = (float)(vx * age);
        p->y = (float)(vy * age + 0.5 * NEMSIS_PYRO_GRAVITY * age * age);
        p->angle = (float)atan2(vy_now, vx);
        p->length = (float)(3.0 + 6.0 * seed);
        p->alpha = s.contact_age < 0.0 ? 0.0f : (float)clamp01((1.0 - age / NEMSIS_PYRO_SPARK_LIFE) * 0.9);
    }
    return 1;
}

/* Bolt lights: the bolt head while it flies, the contact flash, and the launch flare. */
int nemsis_pyro_lights(const NemsisPyroTiming *t, double frame, double distance,
    NemsisPyroLight *out, int count) {
    NemsisPyroStage s;
    double launch_k;
    if (out == NULL || count < 3) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    launch_k = clamp01(s.release_age / NEMSIS_PYRO_LAUNCH_LIFE);

    out[0].x = (float)s.head;
    out[0].y = 0.0f;
    out[0].strength = (float)(s.bolt_on * 0.45);
    out[0].diameter = 80.0f;
    out[0].hue = 0.07f;

    out[1].x = (float)distance;
    out[1].y = 0.0f;
    out[1].strength = (float)(s.contact_fade * 0.65);
    out[1].diameter = (float)(100.0 + clamp01(s.contact_age) * 90.0);
    out[1].hue = 0.06f;

    out[2].x = 0.0f;
    out[2].y = 0.0f;
    out[2].strength = (float)(s.release_age >= 0.0 ? (1.0 - launch_k) * 0.5 : 0.0);
    out[2].diameter = 70.0f;
    out[2].hue = 0.08f;
    return 1;
}
