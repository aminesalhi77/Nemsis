#include "terra_faultline_slam.h"

#include <math.h>
#include <stddef.h>

#define NEMSIS_TERRA_PI 3.14159265358979323846
#define NEMSIS_TERRA_TAU (2.0 * NEMSIS_TERRA_PI)

/* Upper bounds that keep every sampler finite and bounded. */
#define NEMSIS_TERRA_MAX_FPS 240.0
#define NEMSIS_TERRA_MAX_FRAME 1000.0
#define NEMSIS_TERRA_MAX_DISTANCE 5000.0

/* Seconds for each presentation stage. */
#define NEMSIS_TERRA_CRACK_HOLD 0.65  /* a crack stays hot after the wave opens it */
#define NEMSIS_TERRA_TOOTH_RISE 0.15  /* a stone tooth reaches full height */
#define NEMSIS_TERRA_TOOTH_LIFE 0.75  /* then it sinks back into the ground */
#define NEMSIS_TERRA_CHUNK_FLIGHT 0.9 /* a rock chunk's airtime */
#define NEMSIS_TERRA_DUST_LIFE 0.65   /* a dust puff's lifetime */
#define NEMSIS_TERRA_SHOCK_LIFE 0.8   /* the contact shock ring */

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

/* Stable hash in 0..1 from an integer seed. The same seed always gives the
 * same value, so every layer is deterministic. */
static double hash01(int seed) {
    double s = sin((double)seed * 127.1 + 311.7) * 43758.5453;
    return s - floor(s);
}

static int valid_timing(const NemsisTerraTiming *t, double distance) {
    if (t == NULL) return 0;
    if (!finite_in(t->fps, 1.0, NEMSIS_TERRA_MAX_FPS)) return 0;
    if (!finite_in(t->release, 1.0, NEMSIS_TERRA_MAX_FRAME)) return 0;
    if (!finite_in(t->impact, t->release + 1.0, NEMSIS_TERRA_MAX_FRAME)) return 0;
    if (!finite_in(t->end, t->impact + 1.0, NEMSIS_TERRA_MAX_FRAME)) return 0;
    if (!finite_in(distance, 1.0, NEMSIS_TERRA_MAX_DISTANCE)) return 0;
    return 1;
}

static int valid_input(const NemsisTerraTiming *t, double frame, double distance) {
    if (!valid_timing(t, distance)) return 0;
    return finite_in(frame, 0.0, NEMSIS_TERRA_MAX_FRAME);
}

/* One stage snapshot per frame. Every layer reads from this, so the attack
 * shares one clock and nothing is scheduled per segment. */
typedef struct {
    double frame;
    double fps;
    double distance;
    double release;
    double impact;
    double end;
    double span;     /* frames the wave takes from release to contact */
    double front;    /* wave front in wave-space units, 0 before release */
    double progress; /* 0..1 linear wave progress, constant speed */
    double hold;     /* 1 until the clip dissolves, then 0 at the clip end */
} NemsisTerraStage;

static void make_stage(const NemsisTerraTiming *t, double frame, double distance, NemsisTerraStage *s) {
    s->frame = frame;
    s->fps = t->fps;
    s->distance = distance;
    s->release = t->release;
    s->impact = t->impact;
    s->end = t->end;
    s->span = t->impact - t->release;
    s->progress = clamp01((frame - t->release) / s->span);
    s->front = distance * s->progress;
    s->hold = 1.0 - smooth01((frame - t->impact) / (t->end - t->impact));
}

/* Frame at which the wave reaches wave-space x. The wave is linear in x. */
static double arrival_frame(const NemsisTerraStage *s, double x) {
    return s->release + s->span * (x / s->distance);
}

/* Seconds since the wave reached x. Negative before it arrives. */
static double age_at(const NemsisTerraStage *s, double x) {
    return (s->frame - arrival_frame(s, x)) / s->fps;
}

/* Seconds since contact. Negative before contact. */
static double contact_age(const NemsisTerraStage *s) {
    return (s->frame - s->impact) / s->fps;
}

/* The ridge is visible only while the wave travels, from release to impact. */
static double ridge_on(const NemsisTerraStage *s) {
    double rise = smooth01((s->frame - s->release) / 2.0);
    double gone = 1.0 - smooth01((s->frame - s->impact) / 3.0);
    return rise * gone;
}

/* Cracks open behind the wave front. Each point is hot for a short time after
 * arrival, then settles into a dark, lasting rift that fades with the clip. */
int nemsis_terra_fissures(const NemsisTerraTiming *t, double frame, double distance,
    NemsisTerraPoint *out, int lines, int points) {
    NemsisTerraStage s;
    int l, j;
    if (out == NULL || lines < 1 || points < 2) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (l = 0; l < lines; ++l) {
        /* Fan the cracks across the ground, each with its own wander. */
        double lane = ((double)l + 0.5) / (double)lines * 2.0 - 1.0;
        double seed = hash01(l * 17 + 3);
        for (j = 0; j < points; ++j) {
            double u = (double)j / (double)(points - 1);
            double x = u * distance;
            double age = age_at(&s, x);
            double wander = (hash01(l * 131 + j * 7 + 11) - 0.5) * 4.0;
            NemsisTerraPoint *p = &out[l * points + j];
            p->x = (float)x;
            p->y = (float)(lane * 10.0 * (0.45 + 0.55 * u) + sin(u * 9.0 + seed * NEMSIS_TERRA_TAU) * 2.2 + wander * u);
            if (age < 0.0) {
                p->width = 1.0f;
                p->alpha = 0.0f;
                continue;
            }
            {
                double hot = clamp01(1.0 - age / NEMSIS_TERRA_CRACK_HOLD);
                p->width = (float)(1.1 + 1.6 * hot);
                p->alpha = (float)((0.28 + 0.6 * hot) * s.hold);
            }
        }
    }
    return 1;
}

/* The leading ridge: a bright line across the wave front while it travels. */
int nemsis_terra_ridge(const NemsisTerraTiming *t, double frame, double distance,
    NemsisTerraPoint *out, int points) {
    NemsisTerraStage s;
    double on;
    int j;
    if (out == NULL || points < 2) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    on = ridge_on(&s);
    for (j = 0; j < points; ++j) {
        double u = (double)j / (double)(points - 1);
        double height = (u * 2.0 - 1.0) * 13.0 * (0.55 + 0.45 * sin(u * NEMSIS_TERRA_PI));
        double ripple = sin(u * 11.0 + frame * 0.6) * 1.4;
        NemsisTerraPoint *p = &out[j];
        p->x = (float)(s.front + ripple * on);
        p->y = (float)height;
        p->width = (float)(2.2 + 1.8 * (1.0 - fabs(u * 2.0 - 1.0)));
        p->alpha = (float)(on * 0.85);
    }
    return 1;
}

/* Rock chunks thrown up from the wave as it passes. Each flies in an arc and
 * spins, then lands and disappears. Up is -y, so the arc lifts the chunk. */
int nemsis_terra_chunks(const NemsisTerraTiming *t, double frame, double distance,
    NemsisTerraShard *out, int count) {
    NemsisTerraStage s;
    int i;
    if (out == NULL || count < 1) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (i = 0; i < count; ++i) {
        double u = ((double)i + 0.5) / (double)count;
        double x0 = u * distance;
        double flight = NEMSIS_TERRA_CHUNK_FLIGHT * s.fps;
        double f = (frame - arrival_frame(&s, x0)) / flight;
        double lateral = (hash01(i * 13 + 5) - 0.5) * 18.0;
        double crest = 14.0 * (0.6 + 0.4 * hash01(i * 7 + 2));
        double carry = 6.0 + 8.0 * hash01(i * 3 + 1);
        NemsisTerraShard *c = &out[i];
        if (f < 0.0 || f >= 1.0) {
            c->x = (float)x0;
            c->y = 0.0f;
            c->angle = 0.0f;
            c->length = 0.0f;
            c->alpha = 0.0f;
            continue;
        }
        c->x = (float)(x0 + f * carry);
        c->y = (float)(lateral - 4.0 * crest * f * (1.0 - f));
        c->angle = (float)((hash01(i * 11 + 7) * 2.0 - 1.0) * NEMSIS_TERRA_PI + f * 5.0 * (hash01(i * 9 + 4) - 0.5));
        c->length = (float)(2.5 + 2.5 * hash01(i * 5 + 8));
        c->alpha = (float)(s.hold * (1.0 - smooth01((f - 0.6) / 0.4)));
    }
    return 1;
}

/* Stone teeth that push up through the ground as the wave reaches each point.
 * They grow fast, hold, then sink back. Angle -pi/2 points up the screen. */
int nemsis_terra_teeth(const NemsisTerraTiming *t, double frame, double distance,
    NemsisTerraShard *out, int count) {
    NemsisTerraStage s;
    int i;
    if (out == NULL || count < 1) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (i = 0; i < count; ++i) {
        double u = ((double)i + 0.5) / (double)count;
        double x = u * distance + (hash01(i * 19 + 3) - 0.5) * 4.0;
        double age = age_at(&s, u * distance);
        NemsisTerraShard *c = &out[i];
        c->x = (float)x;
        c->y = (float)((hash01(i * 23 + 6) - 0.5) * 4.0);
        c->angle = (float)(-NEMSIS_TERRA_PI * 0.5);
        if (age < 0.0 || age > NEMSIS_TERRA_TOOTH_LIFE) {
            c->length = 0.0f;
            c->alpha = 0.0f;
            continue;
        }
        {
            double fade = 1.0 - age / NEMSIS_TERRA_TOOTH_LIFE;
            double rise = age < NEMSIS_TERRA_TOOTH_RISE ? age : NEMSIS_TERRA_TOOTH_RISE;
            c->length = (float)((20.0 + rise * 150.0) * fade * (0.8 + 0.4 * hash01(i * 29 + 1)));
            c->alpha = (float)(fade * 0.9 * s.hold);
        }
    }
    return 1;
}

/* Dust: the first two thirds roll along the wave, the rest bloom at contact.
 * Puffs drift up and widen, then fade out. */
int nemsis_terra_dust(const NemsisTerraTiming *t, double frame, double distance,
    NemsisTerraParticle *out, int count) {
    NemsisTerraStage s;
    int i;
    if (out == NULL || count < 1) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (i = 0; i < count; ++i) {
        int along_wave = i < (count * 2) / 3;
        double seed_u = hash01(i * 23 + 9);
        double x = along_wave ? seed_u * distance : distance;
        double age = along_wave ? age_at(&s, x) : contact_age(&s);
        NemsisTerraParticle *p = &out[i];
        if (age < 0.0 || age > NEMSIS_TERRA_DUST_LIFE) {
            p->x = (float)x;
            p->y = 0.0f;
            p->alpha = 0.0f;
            p->size = 1.0f;
            p->hue = 0.1f;
            continue;
        }
        {
            double k = age / NEMSIS_TERRA_DUST_LIFE;
            double rise = (6.0 + age * 26.0) * (0.5 + 0.5 * hash01(i * 3 + 1));
            p->x = (float)(x + (hash01(i * 5 + 2) - 0.5) * 14.0 * k);
            p->y = (float)(-rise);
            p->alpha = (float)((1.0 - k) * 0.5);
            p->size = (float)(3.0 + 9.0 * k + 2.0 * hash01(i * 7 + 4));
            p->hue = (float)(0.09 + 0.03 * hash01(i * 17 + 5));
        }
    }
    return 1;
}

/* Contact shock: two flattened rings opened from the impact point, the second
 * a little later. Ring radius grows with age and is capped on screen. */
int nemsis_terra_shock(const NemsisTerraTiming *t, double frame, double distance,
    NemsisTerraPoint *out, int rings, int points) {
    NemsisTerraStage s;
    int r, j;
    if (out == NULL || rings < 1 || points < 3) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (r = 0; r < rings; ++r) {
        double delay = (double)r * 0.1;
        double age = contact_age(&s) - delay;
        for (j = 0; j < points; ++j) {
            double a = (double)j / (double)points * NEMSIS_TERRA_TAU;
            NemsisTerraPoint *p = &out[r * points + j];
            if (age < 0.0) {
                p->x = (float)distance;
                p->y = 0.0f;
                p->width = 1.0f;
                p->alpha = 0.0f;
                continue;
            }
            {
                double radius = fmin(15.0 + age * 120.0, 90.0) * (r == 0 ? 1.0 : 0.6);
                double fade = 1.0 - smooth01(age / NEMSIS_TERRA_SHOCK_LIFE);
                p->x = (float)(distance + cos(a) * radius);
                p->y = (float)(sin(a) * radius * 0.32);
                p->width = (float)(2.5 * fade + 0.6);
                p->alpha = (float)(fade * 0.6 * s.hold);
            }
        }
    }
    return 1;
}

/* Three lights: the ridge while it travels, the slam at contact, and a faint
 * warm pool behind the front where the ground is still cracked. */
int nemsis_terra_lights(const NemsisTerraTiming *t, double frame, double distance,
    NemsisTerraLight *out, int count) {
    NemsisTerraStage s;
    double age, fade;
    if (out == NULL || count < 3) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    age = contact_age(&s);
    fade = age < 0.0 ? 0.0 : 1.0 - smooth01(age / 0.9);

    out[0].x = (float)s.front;
    out[0].y = 0.0f;
    out[0].strength = (float)(ridge_on(&s) * 0.85);
    out[0].diameter = 80.0f;
    out[0].hue = 0.1f;

    out[1].x = (float)distance;
    out[1].y = -6.0f;
    out[1].strength = (float)(fade * 0.95);
    out[1].diameter = 110.0f;
    out[1].hue = 0.11f;

    out[2].x = (float)(s.front * 0.5);
    out[2].y = 0.0f;
    out[2].strength = (float)(s.front > 0.0 ? 0.22 * s.hold : 0.0);
    out[2].diameter = 60.0f;
    out[2].hue = 0.09f;
    return 1;
}
