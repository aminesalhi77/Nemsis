/* Aether Celestial Gale (PL7): pure samplers for the torso charge and its motes, the
 * wind ribbons with their drifting stars and flares, the launch burst, the floor halo,
 * the impact arcs, the contact burst and the lights. Units are caller units
 * (pixels / unit). Nothing here reads game state. */
#include "aether_celestial_gale.h"

#include <math.h>
#include <stddef.h>

#define NEMSIS_AETHER_PI 3.14159265358979323846
#define NEMSIS_AETHER_TAU (2.0 * NEMSIS_AETHER_PI)

/* Upper bounds that keep every sampler finite and bounded. */
#define NEMSIS_AETHER_MAX_FPS 240.0
#define NEMSIS_AETHER_MAX_FRAME 1000.0
#define NEMSIS_AETHER_MAX_DISTANCE 5000.0

/* Frames and seconds for each presentation stage. */
#define NEMSIS_AETHER_RAMP 2.0            /* frames the ribbons take to appear after release */
#define NEMSIS_AETHER_CHARGE_FADE 6.0     /* frames the torso charge takes to collapse after release */
#define NEMSIS_AETHER_LAUNCH_LIFE 0.35    /* seconds the launch burst lasts */
#define NEMSIS_AETHER_FLOOR_LIFE 0.8      /* seconds a floor halo ring expands and fades */
#define NEMSIS_AETHER_CONTACT_LIFE 0.9    /* seconds the impact arcs and burst take to fade */
#define NEMSIS_AETHER_STAR_TRAIL 80.0     /* units a star trails behind the gale head */
#define NEMSIS_AETHER_RIBBON_SWAY 15.0    /* ribbon wave frequency along its length */

/* Stage snapshot, computed once per frame. Every layer reads from this. */
typedef struct {
    double frame;
    double fps;
    double t;            /* seconds on the attack clock */
    double distance;
    double release;
    double impact;
    double end;
    double span;         /* frames the gale takes from release to contact */
    double progress;     /* 0..1 linear gale progress */
    double head;         /* gale head in gale units, 0 before release */
    double on;           /* 0..1 ribbon presence, ramps in after release, dissolves after contact */
    double charge;       /* 0..1 torso charge before release */
    double charge_out;   /* 1 until release, then collapses to 0 */
    double release_age;  /* seconds since release, negative before */
    double contact_age;  /* seconds since contact, negative before */
    double contact_fade; /* 1 at contact, eases to 0 over the contact life */
} NemsisAetherStage;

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

/* Fade for an effect that starts at age 0 and lasts `life` seconds. 0 before and after. */
static double age_fade(double age, double life) {
    if (age < 0.0 || age >= life) return 0.0;
    return 1.0 - smooth01(age / life);
}

static int valid_timing(const NemsisAetherTiming *t, double distance) {
    if (t == NULL) return 0;
    if (!finite_in(t->fps, 1.0, NEMSIS_AETHER_MAX_FPS)) return 0;
    if (!finite_in(t->release, 1.0, NEMSIS_AETHER_MAX_FRAME)) return 0;
    if (!finite_in(t->impact, t->release + 1.0, NEMSIS_AETHER_MAX_FRAME)) return 0;
    if (!finite_in(t->end, t->impact + 1.0, NEMSIS_AETHER_MAX_FRAME)) return 0;
    if (!finite_in(distance, 1.0, NEMSIS_AETHER_MAX_DISTANCE)) return 0;
    return 1;
}

static int valid_input(const NemsisAetherTiming *t, double frame, double distance) {
    if (!valid_timing(t, distance)) return 0;
    return finite_in(frame, 0.0, NEMSIS_AETHER_MAX_FRAME);
}

static void make_stage(const NemsisAetherTiming *t, double frame, double distance, NemsisAetherStage *s) {
    double ramp;
    double hold;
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
    /* Ribbons ramp in after release, then hold at the target and dissolve over the clip tail. */
    ramp = clamp01((frame - t->release) / NEMSIS_AETHER_RAMP);
    hold = 1.0 - smooth01((frame - t->impact) / (t->end - t->impact));
    s->on = ramp * hold;
    s->charge = smooth01(frame / t->release);
    s->charge_out = 1.0 - smooth01((frame - t->release) / NEMSIS_AETHER_CHARGE_FADE);
    s->release_age = (frame - t->release) / t->fps;
    s->contact_age = (frame - t->impact) / t->fps;
    s->contact_fade = age_fade(s->contact_age, NEMSIS_AETHER_CONTACT_LIFE);
}

/* Torso charge: arcs that spin around the chest and tighten toward release. Each arc
 * spins the other way. The charge collapses once the gale leaves. */
int nemsis_aether_charge(const NemsisAetherTiming *t, double frame, double distance,
    NemsisAetherPoint *out, int arcs, int points) {
    NemsisAetherStage s;
    int a, j;
    if (out == NULL || arcs < 1 || points < 2) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (a = 0; a < arcs; ++a) {
        double radius = 16.0 + (double)a * 10.0 + s.charge * 15.0;
        double spin = s.t * (a % 2 == 0 ? 1.6 : -1.3);
        double sweep = NEMSIS_AETHER_PI * 1.65;
        for (j = 0; j < points; ++j) {
            double u = (double)j / (double)(points - 1);
            double ang = spin + u * sweep;
            double flicker = 0.8 + 0.2 * sin(s.t * 17.0 + (double)(j + a * 5));
            NemsisAetherPoint *p = &out[a * points + j];
            p->x = (float)(cos(ang) * radius);
            p->y = (float)(sin(ang) * radius);
            p->width = (float)((1.4 + s.charge) * (1.0 - 0.4 * u));
            p->alpha = (float)clamp01(0.6 * s.charge * s.charge_out * flicker * (1.0 - 0.3 * u));
        }
    }
    return 1;
}

/* Motes that orbit the chest while it charges. They fade with the charge. */
int nemsis_aether_motes(const NemsisAetherTiming *t, double frame, double distance,
    NemsisAetherParticle *out, int count) {
    NemsisAetherStage s;
    int i;
    if (out == NULL || count < 1) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (i = 0; i < count; ++i) {
        double phase = wrap01(s.t * 1.1 + (double)i / (double)count);
        double angle = (double)i * NEMSIS_AETHER_TAU / (double)count - s.t * 1.5;
        double radius = 46.0 - 28.0 * phase;
        NemsisAetherParticle *p = &out[i];
        p->x = (float)(cos(angle) * radius);
        p->y = (float)(sin(angle) * radius);
        p->alpha = (float)clamp01(0.65 * s.charge * s.charge_out * sin(phase * NEMSIS_AETHER_PI));
        p->size = (float)((5.0 + 7.0 * s.charge) * (0.8 + 0.2 * hash01(i)));
        p->hue = (float)wrap01(0.55 + 0.02 * hash01(i + 3));
    }
    return 1;
}

/* Wind ribbons along the gale. Each ribbon is a centre line with a half-width per point, so
 * the wrapper can draw a soft band. The three ribbons weave and split apart as they travel. */
int nemsis_aether_ribbons(const NemsisAetherTiming *t, double frame, double distance,
    NemsisAetherPoint *out, int ribbons, int points) {
    NemsisAetherStage s;
    int r, j;
    if (out == NULL || ribbons < 1 || points < 3) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (r = 0; r < ribbons; ++r) {
        double edge = 1.0 - 0.25 * fabs((double)r - 1.0);
        for (j = 0; j < points; ++j) {
            double u = (double)j / (double)(points - 1);
            double sweep = sin(u * NEMSIS_AETHER_RIBBON_SWAY - s.t * 8.0 + (double)r * 2.1) * (7.0 + u * 23.0);
            NemsisAetherPoint *p = &out[r * points + j];
            p->x = (float)(u * s.head);
            p->y = (float)(sweep + ((double)r - 1.0) * 17.0 * u);
            p->width = (float)(5.0 + u * 17.0);
            p->alpha = (float)clamp01(s.on * 0.3 * edge * (0.4 + 0.6 * u));
        }
    }
    return 1;
}

/* Stars that drift back from the gale head as diamonds. Only the part behind the head shows. */
int nemsis_aether_stars(const NemsisAetherTiming *t, double frame, double distance,
    NemsisAetherParticle *out, int count) {
    NemsisAetherStage s;
    int i;
    double trail;
    if (out == NULL || count < 1) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    trail = s.head < NEMSIS_AETHER_STAR_TRAIL ? s.head : NEMSIS_AETHER_STAR_TRAIL;
    for (i = 0; i < count; ++i) {
        double phase = wrap01(s.t * 1.1 + (double)i * 0.17);
        NemsisAetherParticle *p = &out[i];
        p->x = (float)(s.head - phase * trail);
        p->y = (float)(sin((double)i * 2.1 + s.t * 3.0) * (12.0 + phase * 36.0));
        p->alpha = (float)clamp01(s.on * (1.0 - phase) * 0.8);
        p->size = (float)(6.0 * (1.0 - 0.5 * phase) * (0.6 + 0.4 * hash01(i)));
        p->hue = (float)wrap01(0.52 + 0.06 * hash01(i + 7));
    }
    return 1;
}

/* Filaments that loop along the gale and sway across it. */
int nemsis_aether_flares(const NemsisAetherTiming *t, double frame, double distance,
    NemsisAetherParticle *out, int count) {
    NemsisAetherStage s;
    int i;
    if (out == NULL || count < 1) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (i = 0; i < count; ++i) {
        double phase = wrap01(s.t * 1.3 + (double)i * 0.137);
        NemsisAetherParticle *p = &out[i];
        p->x = (float)(phase * s.head);
        p->y = (float)(sin((double)i * 4.0 + s.t * 4.0) * (8.0 + phase * 45.0));
        p->alpha = (float)clamp01(s.on * sin(phase * NEMSIS_AETHER_PI) * 0.8);
        p->size = (float)(6.0 + 5.0 * hash01(i));
        p->hue = (float)wrap01(0.5 + 0.03 * hash01(i + 11));
    }
    return 1;
}

/* Launch burst: short shards thrown outward from the torso at release, then gone. */
int nemsis_aether_launch(const NemsisAetherTiming *t, double frame, double distance,
    NemsisAetherShard *out, int count) {
    NemsisAetherStage s;
    int i;
    if (out == NULL || count < 1) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (i = 0; i < count; ++i) {
        double hash = hash01(i + 31);
        double angle = (double)i * NEMSIS_AETHER_TAU / (double)count + hash * 0.3;
        double live = s.release_age >= 0.0 && s.release_age < NEMSIS_AETHER_LAUNCH_LIFE ? 1.0 : 0.0;
        double fade = live * (1.0 - s.release_age / NEMSIS_AETHER_LAUNCH_LIFE);
        double travel = (s.release_age < 0.0 ? 0.0 : s.release_age) * (90.0 + 60.0 * hash);
        NemsisAetherShard *p = &out[i];
        p->x = (float)(cos(angle) * travel);
        p->y = (float)(sin(angle) * travel);
        p->angle = (float)angle;
        p->length = (float)((10.0 + 14.0 * hash) * fade);
        p->alpha = (float)clamp01(0.8 * fade);
    }
    return 1;
}

/* Floor halo under the feet: rings that open from release and fade. The rings are flat
 * ellipses in floor space. */
int nemsis_aether_floor(const NemsisAetherTiming *t, double frame, double distance,
    NemsisAetherPoint *out, int rings, int points) {
    NemsisAetherStage s;
    int r, j;
    double age;
    double fade;
    if (out == NULL || rings < 1 || points < 3) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    age = s.release_age < 0.0 ? 0.0 : s.release_age;
    fade = age_fade(s.release_age, NEMSIS_AETHER_FLOOR_LIFE);
    for (r = 0; r < rings; ++r) {
        double radius = 22.0 + age * (110.0 + (double)r * 30.0);
        for (j = 0; j < points; ++j) {
            double ang = (double)j * NEMSIS_AETHER_TAU / (double)(points - 1);
            NemsisAetherPoint *p = &out[r * points + j];
            p->x = (float)(cos(ang) * radius);
            p->y = (float)(sin(ang) * radius * 0.2);
            p->width = (float)(3.0 - 0.5 * (double)r);
            p->alpha = (float)clamp01(fade * (0.6 - 0.1 * (double)r));
        }
    }
    return 1;
}

/* Impact arcs in contact space: three arcs that sweep outward from the target and fade. */
int nemsis_aether_arcs(const NemsisAetherTiming *t, double frame, double distance,
    NemsisAetherPoint *out, int arcs, int points) {
    NemsisAetherStage s;
    int a, j;
    double age;
    double fade;
    if (out == NULL || arcs < 1 || points < 2) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    age = s.contact_age < 0.0 ? 0.0 : s.contact_age;
    fade = s.contact_fade;
    for (a = 0; a < arcs; ++a) {
        double radius = 12.0 + age * (100.0 + (double)a * 25.0);
        double start = age * (1.0 + (double)a);
        for (j = 0; j < points; ++j) {
            double u = (double)j / (double)(points - 1);
            double ang = start + u * NEMSIS_AETHER_TAU * 0.8;
            NemsisAetherPoint *p = &out[a * points + j];
            p->x = (float)(cos(ang) * radius);
            p->y = (float)(sin(ang) * radius);
            p->width = (float)(1.4 + 0.5 * (double)a);
            p->alpha = (float)clamp01(fade * 0.65 * (1.0 - 0.18 * (double)a) * (1.0 - 0.3 * u));
        }
    }
    return 1;
}

/* Contact burst in contact space: sparks thrown out from the target and lifted slightly. */
int nemsis_aether_burst(const NemsisAetherTiming *t, double frame, double distance,
    NemsisAetherParticle *out, int count) {
    NemsisAetherStage s;
    int i;
    double age;
    if (out == NULL || count < 1) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    age = s.contact_age < 0.0 ? 0.0 : s.contact_age;
    for (i = 0; i < count; ++i) {
        double hash = hash01(i);
        double dir = (double)i * NEMSIS_AETHER_TAU / (double)count + hash01(i + 5) * 0.25;
        double reach = age * (45.0 + hash01(i + 10) * 95.0);
        NemsisAetherParticle *p = &out[i];
        p->x = (float)(cos(dir) * reach);
        p->y = (float)(sin(dir) * reach - age * age * 12.0);
        p->alpha = (float)clamp01(s.contact_fade * 0.7);
        p->size = (float)(5.0 + 8.0 * hash);
        p->hue = (float)wrap01(0.55 + 0.04 * hash);
    }
    return 1;
}

/* Lights in gale space: the torso charge, the travelling gale head, and the contact flash
 * placed at the target (the gale distance). */
int nemsis_aether_lights(const NemsisAetherTiming *t, double frame, double distance,
    NemsisAetherLight *out, int count) {
    NemsisAetherStage s;
    double age;
    if (out == NULL || count < NEMSIS_AETHER_LIGHTS) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    age = s.contact_age < 0.0 ? 0.0 : s.contact_age;

    out[0].x = 0.0f;
    out[0].y = 0.0f;
    out[0].strength = (float)(0.34 * s.charge * s.charge_out);
    out[0].diameter = (float)(60.0 + 110.0 * s.charge);
    out[0].hue = 0.55f;

    out[1].x = (float)s.head;
    out[1].y = 0.0f;
    out[1].strength = (float)(0.28 * s.on);
    out[1].diameter = 95.0f;
    out[1].hue = 0.52f;

    out[2].x = (float)distance;
    out[2].y = 0.0f;
    out[2].strength = (float)(0.4 * s.contact_fade);
    out[2].diameter = (float)(105.0 + 90.0 * age);
    out[2].hue = 0.52f;
    return 1;
}
