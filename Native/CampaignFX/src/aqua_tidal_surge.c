#include "aqua_tidal_surge.h"

#include <math.h>
#include <stddef.h>

#define NEMSIS_AQUA_PI 3.14159265358979323846
#define NEMSIS_AQUA_TAU (2.0 * NEMSIS_AQUA_PI)

/* Upper bounds that keep every sampler finite and bounded. */
#define NEMSIS_AQUA_MAX_FPS 240.0
#define NEMSIS_AQUA_MAX_FRAME 1000.0
#define NEMSIS_AQUA_MAX_DISTANCE 5000.0

/* Seconds for each presentation stage. */
#define NEMSIS_AQUA_RIPPLE_LIFE 0.75  /* a floor ripple expands and fades */
#define NEMSIS_AQUA_SPLASH_LIFE 0.85  /* the splash spray falls and fades */
#define NEMSIS_AQUA_IMPACT_LIFE 0.85  /* the impact rings open and fade */
#define NEMSIS_AQUA_GLOW_FADE 6.0     /* frames the orb charge takes to collapse */
#define NEMSIS_AQUA_BODY_RAMP 2.0     /* frames the torrent body takes to appear */

static double clamp01(double v) {
    if (v < 0.0) return 0.0;
    if (v > 1.0) return 1.0;
    return v;
}

static double smooth01(double v) {
    v = clamp01(v);
    return v * v * (3.0 - 2.0 * v);
}

static int finite_in(double v, double low, double high) {
    return v == v && v >= low && v <= high;
}

/* Stable hash in 0..1 from an integer seed. The same seed always gives the same
 * value, so every layer is deterministic. */
static double hash01(int seed) {
    double s = sin((double)seed * 127.1 + 311.7) * 43758.5453;
    return s - floor(s);
}

/* Wraps any value into 0..1. Used for looping particle phases. */
static double wrap01(double v) {
    v = fmod(v, 1.0);
    return v < 0.0 ? v + 1.0 : v;
}

static int valid_timing(const NemsisAquaTiming *t, double distance) {
    if (t == NULL) return 0;
    if (!finite_in(t->fps, 1.0, NEMSIS_AQUA_MAX_FPS)) return 0;
    if (!finite_in(t->release, 1.0, NEMSIS_AQUA_MAX_FRAME)) return 0;
    if (!finite_in(t->impact, t->release + 1.0, NEMSIS_AQUA_MAX_FRAME)) return 0;
    if (!finite_in(t->end, t->impact + 1.0, NEMSIS_AQUA_MAX_FRAME)) return 0;
    if (!finite_in(distance, 1.0, NEMSIS_AQUA_MAX_DISTANCE)) return 0;
    return 1;
}

static int valid_input(const NemsisAquaTiming *t, double frame, double distance) {
    if (!valid_timing(t, distance)) return 0;
    return finite_in(frame, 0.0, NEMSIS_AQUA_MAX_FRAME);
}

/* One stage snapshot per frame. Every layer reads from this, so the attack shares
 * one clock and nothing is scheduled per segment. */
typedef struct {
    double frame;
    double fps;
    double t;           /* seconds on the attack clock, the wave's time base */
    double distance;
    double release;
    double impact;
    double end;
    double span;        /* frames the torrent takes from release to contact */
    double progress;    /* 0..1 linear torrent progress, constant speed */
    double front;       /* torrent front in surge units, 0 before release */
    double body_on;     /* 0..1 torrent body presence, ramps in after release */
    double charge;      /* 0..1 orb charge before release */
    double charge_out;  /* 1 until release, then collapses to 0 */
    double hold;        /* 1 until the clip dissolves, then 0 at the clip end */
    double release_age; /* seconds since release, negative before */
    double contact_age; /* seconds since contact, negative before */
    double contact_fade;/* 1 at contact, eases to 0 over the splash life */
} NemsisAquaStage;

static void make_stage(const NemsisAquaTiming *t, double frame, double distance, NemsisAquaStage *s) {
    s->frame = frame;
    s->fps = t->fps;
    s->t = frame / t->fps;
    s->distance = distance;
    s->release = t->release;
    s->impact = t->impact;
    s->end = t->end;
    s->span = t->impact - t->release;
    s->progress = clamp01((frame - t->release) / s->span);
    s->front = distance * s->progress;
    s->body_on = clamp01((frame - t->release) / NEMSIS_AQUA_BODY_RAMP);
    s->charge = smooth01(frame / t->release);
    s->charge_out = 1.0 - smooth01((frame - t->release) / NEMSIS_AQUA_GLOW_FADE);
    s->hold = 1.0 - smooth01((frame - t->impact) / (t->end - t->impact));
    s->release_age = (frame - t->release) / t->fps;
    s->contact_age = (frame - t->impact) / t->fps;
    s->contact_fade = s->contact_age < 0.0 ? 0.0 : 1.0 - smooth01(s->contact_age / NEMSIS_AQUA_SPLASH_LIFE);
}

/* Orb charge: partial arcs that spin around the orb and tighten toward release.
 * Each ring spins the other way. The arcs collapse after the torrent leaves. */
int nemsis_aqua_charge(const NemsisAquaTiming *t, double frame, double distance,
    NemsisAquaPoint *out, int rings, int points) {
    NemsisAquaStage s;
    int r, j;
    if (out == NULL || rings < 1 || points < 2) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (r = 0; r < rings; ++r) {
        double radius = (10.0 + (double)r * 8.0 + s.charge * 14.0);
        double dir = (r % 2 == 0) ? 1.0 : -1.0;
        double spin = s.t * 2.0 * dir;
        for (j = 0; j < points; ++j) {
            double u = (double)j / (double)(points - 1);
            double a = spin + u * NEMSIS_AQUA_PI * 1.55;
            NemsisAquaPoint *p = &out[r * points + j];
            p->x = (float)(cos(a) * radius);
            p->y = (float)(sin(a) * radius);
            p->width = (float)(1.5 + s.charge);
            p->alpha = (float)(s.charge * s.charge_out * 0.6 * (0.85 + 0.15 * sin(u * 9.0 + s.t * 5.0)));
        }
    }
    return 1;
}

/* Glow motes that orbit the orb while it charges, drifting outward and fading. */
int nemsis_aqua_orbit(const NemsisAquaTiming *t, double frame, double distance,
    NemsisAquaParticle *out, int count) {
    NemsisAquaStage s;
    int i;
    if (out == NULL || count < 1) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (i = 0; i < count; ++i) {
        double phase = wrap01(s.t * 1.2 + (double)i * 0.125);
        double angle = (double)i * NEMSIS_AQUA_TAU / (double)count + s.t * 2.0;
        double radius = (30.0 - phase * 18.0);
        NemsisAquaParticle *p = &out[i];
        p->x = (float)(cos(angle) * radius);
        p->y = (float)(sin(angle) * radius);
        p->alpha = (float)(s.charge * s.charge_out * sin(phase * NEMSIS_AQUA_PI) * 0.7);
        p->size = (float)(5.0 + s.charge * 5.0);
        p->hue = 0.5f;
    }
    return 1;
}

/* The torrent body: an upper and lower edge of a band that widens along its length.
 * A travelling wobble moves the band from side to side. Points 0..columns-1 are the
 * upper edge, points columns..2*columns-1 the lower edge. Nothing draws past the front. */
int nemsis_aqua_body(const NemsisAquaTiming *t, double frame, double distance,
    NemsisAquaPoint *out, int columns) {
    NemsisAquaStage s;
    int i;
    if (out == NULL || columns < 2) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (i = 0; i < columns; ++i) {
        double u = (double)i / (double)(columns - 1);
        double x = u * s.front;
        double wobble = (sin(u * 18.0 - s.t * 11.0) * 7.0 + sin(u * 33.0 + s.t * 7.0) * 3.0) * u;
        double width = 14.0 + 34.0 * u;
        double live = s.body_on * s.hold;
        NemsisAquaPoint *upper = &out[i];
        NemsisAquaPoint *lower = &out[columns + i];
        upper->x = (float)x;
        upper->y = (float)(wobble + width);
        upper->width = (float)(2.4 - 0.6 * u);
        upper->alpha = (float)(live * 0.42 * (1.0 - 0.3 * u));
        lower->x = (float)x;
        lower->y = (float)(wobble - width);
        lower->width = (float)(2.0 - 0.5 * u);
        lower->alpha = (float)(live * 0.36 * (1.0 - 0.3 * u));
    }
    return 1;
}

/* Foam crests: curved lines riding just behind the torrent front. Each crest is
 * wider and further back than the one before it. They fade in with the front. */
int nemsis_aqua_crests(const NemsisAquaTiming *t, double frame, double distance,
    NemsisAquaPoint *out, int lines, int points) {
    NemsisAquaStage s;
    int c, i;
    if (out == NULL || lines < 1 || points < 2) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (c = 0; c < lines; ++c) {
        double cc = (double)c;
        double ease = clamp01(s.front / 12.0);
        for (i = 0; i < points; ++i) {
            double uu = (double)i / (double)(points - 1) * 2.0 - 1.0;
            double x = s.front - (cc * 14.0 + uu * uu * 18.0);
            double y = uu * (36.0 + 13.0 * cc) + sin(s.t * 3.0 + cc) * 2.0;
            NemsisAquaPoint *p = &out[c * points + i];
            p->x = (float)x;
            p->y = (float)y;
            p->width = (float)(3.5 - 0.6 * cc);
            p->alpha = (float)(s.body_on * s.hold * ease * (0.75 - 0.14 * cc));
        }
    }
    return 1;
}

/* Foam flecks that ride backward from the front, lifting and shrinking as they go.
 * Each fleck loops on its own phase, so the foam keeps moving while the torrent runs. */
int nemsis_aqua_foam(const NemsisAquaTiming *t, double frame, double distance,
    NemsisAquaParticle *out, int count) {
    NemsisAquaStage s;
    int i;
    if (out == NULL || count < 1) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (i = 0; i < count; ++i) {
        double phase = wrap01(s.t * 1.3 + (double)i * 0.17);
        double live = s.body_on * s.hold * clamp01(s.front / 12.0);
        NemsisAquaParticle *p = &out[i];
        p->x = (float)(s.front - phase * 75.0);
        p->y = (float)(sin((double)i * 2.3 + s.t * 3.0) * (12.0 + phase * 37.0));
        p->alpha = (float)(live * (1.0 - phase) * 0.8);
        p->size = (float)(1.8 + hash01(i + 3) * 1.6);
        p->hue = (float)(0.5 + hash01(i + 9) * 0.05);
    }
    return 1;
}

/* Droplets streaked back from the front. Each drop is a short line pointing toward
 * the origin, so it reads as spray thrown forward by the torrent. */
int nemsis_aqua_droplets(const NemsisAquaTiming *t, double frame, double distance,
    NemsisAquaShard *out, int count) {
    NemsisAquaStage s;
    int i;
    if (out == NULL || count < 1) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (i = 0; i < count; ++i) {
        double phase = wrap01(s.t * 1.7 + (double)i * 0.083);
        double u = wrap01(phase + (double)i * 0.17);
        double spread = (hash01(i) - 0.5) * (22.0 + 75.0 * u);
        double live = s.body_on * s.hold * clamp01(s.front / 12.0);
        NemsisAquaShard *d = &out[i];
        d->x = (float)(s.front * u);
        d->y = (float)spread;
        d->angle = (float)NEMSIS_AQUA_PI;
        d->length = (float)(8.0 + u * 15.0);
        d->alpha = (float)(live * sin(phase * NEMSIS_AQUA_PI) * 0.75);
    }
    return 1;
}

/* Bubbles rising through the torrent body. They sway a little as they rise. */
int nemsis_aqua_bubbles(const NemsisAquaTiming *t, double frame, double distance,
    NemsisAquaParticle *out, int count) {
    NemsisAquaStage s;
    int i;
    if (out == NULL || count < 1) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (i = 0; i < count; ++i) {
        double phase = wrap01(s.t * 0.9 + (double)i * 0.07);
        double live = s.body_on * s.hold * clamp01(s.front / 12.0);
        NemsisAquaParticle *p = &out[i];
        p->x = (float)(s.front * (0.1 + 0.8 * hash01(i + 40)) + sin(phase * 6.0 + (double)i) * 2.0);
        p->y = (float)(-phase * (24.0 + hash01(i) * 16.0));
        p->alpha = (float)(live * sin(phase * NEMSIS_AQUA_PI) * 0.55);
        p->size = (float)(1.2 + hash01(i + 7) * 2.0);
        p->hue = 0.55f;
    }
    return 1;
}

/* Floor ripples under the Aqua's feet. They open at release and expand outward,
 * flattened for the ground plane, then fade by the ripple's lifetime. */
int nemsis_aqua_ripples(const NemsisAquaTiming *t, double frame, double distance,
    NemsisAquaPoint *out, int rings, int points) {
    NemsisAquaStage s;
    int r, j;
    if (out == NULL || rings < 1 || points < 3) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (r = 0; r < rings; ++r) {
        double rr = (double)r;
        double age = s.release_age;
        double live = (age >= 0.0 && age < NEMSIS_AQUA_RIPPLE_LIFE) ? 1.0 - age / NEMSIS_AQUA_RIPPLE_LIFE : 0.0;
        double radius = 20.0 + (age > 0.0 ? age : 0.0) * (105.0 + rr * 35.0);
        for (j = 0; j < points; ++j) {
            double a = (double)j / (double)(points - 1) * NEMSIS_AQUA_TAU;
            NemsisAquaPoint *p = &out[r * points + j];
            p->x = (float)(cos(a) * radius);
            p->y = (float)(sin(a) * radius * 0.2);
            p->width = (float)(3.5 - 0.6 * rr);
            p->alpha = (float)(live * (0.65 - 0.12 * rr));
        }
    }
    return 1;
}

/* Splash spray at contact, in contact space (unrotated). Droplets leave the impact
 * point on fixed arcs, pulled down by gravity, and streak downward as they fall. */
int nemsis_aqua_splash(const NemsisAquaTiming *t, double frame, double distance,
    NemsisAquaShard *out, int count) {
    NemsisAquaStage s;
    int i;
    if (out == NULL || count < 2) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (i = 0; i < count; ++i) {
        double a = -NEMSIS_AQUA_PI + (double)i / (double)(count - 1) * NEMSIS_AQUA_PI;
        double speed = 55.0 + hash01(i + 11) * 95.0;
        double age = s.contact_age < 0.0 ? 0.0 : s.contact_age;
        double px = cos(a) * speed * age;
        double py = sin(a) * speed * age + 100.0 * age * age;
        NemsisAquaShard *d = &out[i];
        d->x = (float)px;
        d->y = (float)py;
        d->angle = (float)(NEMSIS_AQUA_PI * 0.5);
        d->length = (float)(8.0 + 8.0 * age);
        d->alpha = (float)(s.contact_fade * 0.85 * (s.contact_age < 0.0 ? 0.0 : 1.0));
    }
    return 1;
}

/* Impact rings in contact space: two broken, flattened rings that open at contact.
 * The second ring is smaller and a little later, so the splash reads as a double hit. */
int nemsis_aqua_rings(const NemsisAquaTiming *t, double frame, double distance,
    NemsisAquaPoint *out, int rings, int points) {
    NemsisAquaStage s;
    int r, j;
    if (out == NULL || rings < 1 || points < 3) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (r = 0; r < rings; ++r) {
        double rr = (double)r;
        double age = s.contact_age;
        double open = age < 0.0 ? 0.0 : age;
        double radius = r == 0 ? 12.0 + open * 120.0 : 5.0 + open * 75.0;
        double width = r == 0 ? 2.8 : 3.5;
        double fade = age < 0.0 ? 0.0 : 1.0 - smooth01(age / NEMSIS_AQUA_IMPACT_LIFE);
        for (j = 0; j < points; ++j) {
            double u = (double)j / (double)(points - 1);
            double a = rr * 1.3 + u * NEMSIS_AQUA_TAU * 0.65;
            NemsisAquaPoint *p = &out[r * points + j];
            p->x = (float)(cos(a) * radius);
            p->y = (float)(sin(a) * radius * 0.55);
            p->width = (float)width;
            p->alpha = (float)(fade * (r == 0 ? 0.7 : 0.65));
        }
    }
    return 1;
}

/* Surge lights: the torrent front, the contact flash, and a soft pool mid-body. */
int nemsis_aqua_lights(const NemsisAquaTiming *t, double frame, double distance,
    NemsisAquaLight *out, int count) {
    NemsisAquaStage s;
    double contact_age;
    if (out == NULL || count < 3) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    contact_age = s.contact_age < 0.0 ? 0.0 : s.contact_age;

    out[0].x = (float)s.front;
    out[0].y = 0.0f;
    out[0].strength = (float)(s.body_on * s.hold * 0.35);
    out[0].diameter = 90.0f;
    out[0].hue = 0.5f;

    out[1].x = (float)distance;
    out[1].y = 0.0f;
    out[1].strength = (float)(s.contact_fade * 0.6);
    out[1].diameter = (float)(90.0 + contact_age * 90.0);
    out[1].hue = 0.52f;

    out[2].x = (float)(s.front * 0.5);
    out[2].y = 0.0f;
    out[2].strength = (float)(s.body_on * s.hold * 0.2 * clamp01(s.front / 20.0));
    out[2].diameter = 110.0f;
    out[2].hue = 0.5f;
    return 1;
}
