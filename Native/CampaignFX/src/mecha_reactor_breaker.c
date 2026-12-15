/* Mecha Reactor Breaker (PL8): pure samplers for the fist charge and its lightning, the
 * launch rings, the fist trail and drive arcs, the contact rings, diamonds, impact arcs and
 * sparks, and the lights. Units are caller units (pixels / unit). Nothing here reads game
 * state. */
#include "mecha_reactor_breaker.h"

#include <math.h>
#include <stddef.h>

#define NEMSIS_MECHA_PI 3.14159265358979323846
#define NEMSIS_MECHA_TAU (2.0 * NEMSIS_MECHA_PI)

/* Upper bounds that keep every sampler finite and bounded. */
#define NEMSIS_MECHA_MAX_FPS 240.0
#define NEMSIS_MECHA_MAX_FRAME 1000.0
#define NEMSIS_MECHA_MAX_DISTANCE 5000.0

/* Frames and seconds for each presentation stage. */
#define NEMSIS_MECHA_CHARGE_START 3.0   /* frame the fist starts to gather */
#define NEMSIS_MECHA_CHARGE_FADE 6.0    /* frames the fist charge takes to fade after contact */
#define NEMSIS_MECHA_TRAIL_TAIL 5.0     /* frames the fist trail takes to fade after trail_end */
#define NEMSIS_MECHA_LAUNCH_LIFE 0.7    /* seconds a launch ring expands and fades */
#define NEMSIS_MECHA_CONTACT_LIFE 0.8   /* seconds the contact rings and diamonds take to fade */
#define NEMSIS_MECHA_ARC_LIFE 0.75      /* seconds the impact arcs and sparks take to fade */
#define NEMSIS_MECHA_SWEEP_RATE 0.5     /* rad/s the contact rings turn */

/* Stage snapshot, computed once per frame. Every layer reads from this. */
typedef struct {
    double frame;
    double fps;
    double t;            /* seconds on the attack clock */
    double distance;
    double launch;
    double trail_start;
    double trail_end;
    double impact;
    double end;
    double charge;       /* 0..1 fist charge, gathers from frame 3 to contact */
    double charge_out;   /* 1 until contact, then fades over the charge fade */
    double trail;        /* 0..1 fist trail presence, full between trail_start and trail_end */
    double launch_age;   /* seconds since launch, negative before */
    double launch_fade;  /* 1 at launch, eases to 0 over the launch life */
    double contact_age;  /* seconds since contact, negative before */
    double ring_fade;    /* contact rings and diamonds, 1 at contact */
    double arc_fade;     /* impact arcs and sparks, 1 at contact */
} NemsisMechaStage;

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

/* Fade for an effect that starts at age 0 and lasts `life` seconds. 0 before and after. */
static double age_fade(double age, double life) {
    if (age < 0.0 || age >= life) return 0.0;
    return 1.0 - clamp01(age / life);
}

static int valid_timing(const NemsisMechaTiming *t, double distance) {
    if (t == NULL) return 0;
    if (!finite_in(t->fps, 1.0, NEMSIS_MECHA_MAX_FPS)) return 0;
    if (!finite_in(t->launch, 1.0, NEMSIS_MECHA_MAX_FRAME)) return 0;
    if (!finite_in(t->trail_start, 0.0, NEMSIS_MECHA_MAX_FRAME)) return 0;
    if (!finite_in(t->trail_end, t->trail_start + 1.0, NEMSIS_MECHA_MAX_FRAME)) return 0;
    if (!finite_in(t->impact, t->launch + 1.0, NEMSIS_MECHA_MAX_FRAME)) return 0;
    if (!finite_in(t->end, t->impact + 1.0, NEMSIS_MECHA_MAX_FRAME)) return 0;
    if (!finite_in(distance, 1.0, NEMSIS_MECHA_MAX_DISTANCE)) return 0;
    return 1;
}

static int valid_input(const NemsisMechaTiming *t, double frame, double distance) {
    if (!valid_timing(t, distance)) return 0;
    return finite_in(frame, 0.0, NEMSIS_MECHA_MAX_FRAME);
}

static void make_stage(const NemsisMechaTiming *t, double frame, double distance, NemsisMechaStage *s) {
    double span = t->impact - NEMSIS_MECHA_CHARGE_START;
    double tail;
    if (span < 1.0) span = 1.0;
    s->frame = frame;
    s->fps = t->fps;
    s->t = frame / t->fps;
    s->distance = distance;
    s->launch = t->launch;
    s->trail_start = t->trail_start;
    s->trail_end = t->trail_end;
    s->impact = t->impact;
    s->end = t->end;
    s->charge = smooth01((frame - NEMSIS_MECHA_CHARGE_START) / span);
    s->charge_out = 1.0 - smooth01((frame - t->impact) / NEMSIS_MECHA_CHARGE_FADE);
    if (frame < t->trail_start) {
        s->trail = 0.0;
    } else if (frame <= t->trail_end) {
        s->trail = 1.0;
    } else {
        tail = (frame - t->trail_end) / NEMSIS_MECHA_TRAIL_TAIL;
        s->trail = 1.0 - clamp01(tail);
    }
    s->launch_age = (frame - t->launch) / t->fps;
    s->launch_fade = age_fade(s->launch_age, NEMSIS_MECHA_LAUNCH_LIFE);
    s->contact_age = (frame - t->impact) / t->fps;
    s->ring_fade = age_fade(s->contact_age, NEMSIS_MECHA_CONTACT_LIFE);
    s->arc_fade = age_fade(s->contact_age, NEMSIS_MECHA_ARC_LIFE);
}

/* Fist charge: arcs that turn around the fist and tighten as the punch winds up. Each arc
 * turns the other way. The charge fades once the punch lands. */
int nemsis_mecha_charge(const NemsisMechaTiming *t, double frame, double distance,
    NemsisMechaPoint *out, int arcs, int points) {
    NemsisMechaStage s;
    int a, j;
    if (out == NULL || arcs < 1 || points < 2) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (a = 0; a < arcs; ++a) {
        double radius = 17.0 + (double)a * 10.0 + s.charge * 14.0;
        double spin = s.t * (a % 2 == 0 ? 2.0 : -1.6);
        double sweep = NEMSIS_MECHA_TAU * 0.78;
        for (j = 0; j < points; ++j) {
            double u = (double)j / (double)(points - 1);
            double ang = spin + u * sweep;
            NemsisMechaPoint *p = &out[a * points + j];
            p->x = (float)(cos(ang) * radius);
            p->y = (float)(sin(ang) * radius * 0.82);
            p->width = (float)((1.4 + s.charge) * (1.0 - 0.3 * u));
            p->alpha = (float)clamp01(0.65 * s.charge * s.charge_out * sin(u * NEMSIS_MECHA_PI));
        }
    }
    return 1;
}

/* Lightning that crawls between the fist charge and the fist. Each bolt is a zig-zag with
 * a jitter that changes every frame, so the bolts flicker. */
int nemsis_mecha_bolts(const NemsisMechaTiming *t, double frame, double distance,
    NemsisMechaPoint *out, int bolts, int points) {
    NemsisMechaStage s;
    int b, j;
    double reach;
    double flicker;
    if (out == NULL || bolts < 1 || points < 2) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    reach = 35.0 + s.charge * 20.0;
    flicker = floor(s.t * 18.0);
    for (b = 0; b < bolts; ++b) {
        double angle = (double)b * NEMSIS_MECHA_TAU / (double)bolts + s.t * 2.0;
        double sx = cos(angle) * reach;
        double sy = sin(angle) * reach;
        double dx = -sx;
        double dy = -sy;
        double len = sqrt(dx * dx + dy * dy);
        double nx = dy / len;
        double ny = -dx / len;
        for (j = 0; j < points; ++j) {
            double u = (double)j / (double)(points - 1);
            double jitter = sin((double)j * 9.0 + flicker + (double)b) * 3.0 * sin(u * NEMSIS_MECHA_PI);
            NemsisMechaPoint *p = &out[b * points + j];
            p->x = (float)(sx * (1.0 - u) + nx * jitter);
            p->y = (float)(sy * (1.0 - u) + ny * jitter);
            p->width = 0.9f;
            p->alpha = (float)clamp01(0.6 * s.charge * s.charge_out);
        }
    }
    return 1;
}

/* Launch rings: flat rings that open around the fist when the strike begins. */
int nemsis_mecha_rings(const NemsisMechaTiming *t, double frame, double distance,
    NemsisMechaPoint *out, int rings, int points) {
    NemsisMechaStage s;
    int r, j;
    double age;
    if (out == NULL || rings < 1 || points < 3) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    age = s.launch_age < 0.0 ? 0.0 : s.launch_age;
    for (r = 0; r < rings; ++r) {
        double radius = 20.0 + age * (100.0 + (double)r * 30.0);
        for (j = 0; j < points; ++j) {
            double ang = (double)j * NEMSIS_MECHA_TAU / (double)(points - 1);
            NemsisMechaPoint *p = &out[r * points + j];
            p->x = (float)(cos(ang) * radius);
            p->y = (float)(sin(ang) * radius * 0.2);
            p->width = (float)(3.0 - 0.5 * (double)r);
            p->alpha = (float)clamp01(s.launch_fade * (0.6 - 0.1 * (double)r));
        }
    }
    return 1;
}

/* Fist trail: streaks that run back from the fist along the punch. The streaks sit at
 * fixed offsets across the fist, and they fade after the trail window. */
int nemsis_mecha_trail(const NemsisMechaTiming *t, double frame, double distance,
    NemsisMechaShard *out, int count) {
    NemsisMechaStage s;
    int i;
    if (out == NULL || count < 1) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (i = 0; i < count; ++i) {
        double hash = hash01(i);
        NemsisMechaShard *p = &out[i];
        p->x = 0.0f;
        p->y = (float)(((double)i - 5.5) * 6.0);
        p->angle = (float)NEMSIS_MECHA_PI;
        p->length = (float)(45.0 + 35.0 * hash);
        p->alpha = (float)clamp01(0.68 * s.trail);
    }
    return 1;
}

/* Drive arcs: three arcs across the front of the fist that sweep with the punch. */
int nemsis_mecha_drive(const NemsisMechaTiming *t, double frame, double distance,
    NemsisMechaPoint *out, int arcs, int points) {
    NemsisMechaStage s;
    int a, j;
    if (out == NULL || arcs < 1 || points < 2) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    for (a = 0; a < arcs; ++a) {
        double cx = -(double)a * 12.0;
        double radius = 15.0 + (double)a * 9.0;
        for (j = 0; j < points; ++j) {
            double u = (double)j / (double)(points - 1);
            double ang = -1.35 + u * 2.7;
            NemsisMechaPoint *p = &out[a * points + j];
            p->x = (float)(cx + cos(ang) * radius);
            p->y = (float)(sin(ang) * radius * 0.8);
            p->width = (float)(2.0 - 0.3 * (double)a);
            p->alpha = (float)clamp01(0.6 * s.trail * sin(u * NEMSIS_MECHA_PI));
        }
    }
    return 1;
}

/* Contact rings: heptagon rings in contact space that expand from the target and turn. */
int nemsis_mecha_contact_rings(const NemsisMechaTiming *t, double frame, double distance,
    NemsisMechaPoint *out, int rings, int points) {
    NemsisMechaStage s;
    int r, j;
    double age;
    if (out == NULL || rings < 1 || points < 2) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    age = s.contact_age < 0.0 ? 0.0 : s.contact_age;
    for (r = 0; r < rings; ++r) {
        double radius = 20.0 + age * (140.0 + (double)r * 30.0);
        for (j = 0; j < points; ++j) {
            double ang = (double)j * NEMSIS_MECHA_TAU / 6.0 + age * NEMSIS_MECHA_SWEEP_RATE;
            NemsisMechaPoint *p = &out[r * points + j];
            p->x = (float)(cos(ang) * radius);
            p->y = (float)(sin(ang) * radius);
            p->width = (float)(3.5 - 0.5 * (double)r);
            p->alpha = (float)clamp01(s.ring_fade * (0.7 - 0.12 * (double)r));
        }
    }
    return 1;
}

/* Diamonds: a ring of small diamonds that fly out from the contact point. The wrapper
 * orients each one along its radius. */
int nemsis_mecha_diamonds(const NemsisMechaTiming *t, double frame, double distance,
    NemsisMechaParticle *out, int count) {
    NemsisMechaStage s;
    int i;
    double age;
    if (out == NULL || count < 1) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    age = s.contact_age < 0.0 ? 0.0 : s.contact_age;
    for (i = 0; i < count; ++i) {
        double ang = (double)i * NEMSIS_MECHA_TAU / (double)count;
        double reach = 20.0 + age * (100.0 + (double)(i % 4) * 30.0);
        NemsisMechaParticle *p = &out[i];
        p->x = (float)(cos(ang) * reach);
        p->y = (float)(sin(ang) * reach);
        p->alpha = (float)clamp01(s.ring_fade * 0.75);
        p->size = (float)(9.0 * s.ring_fade);
        p->hue = (float)(0.5 + 0.03 * hash01(i));
    }
    return 1;
}

/* Impact arcs: three arcs that sweep out from the contact point and fade. */
int nemsis_mecha_impact_arcs(const NemsisMechaTiming *t, double frame, double distance,
    NemsisMechaPoint *out, int arcs, int points) {
    NemsisMechaStage s;
    int a, j;
    double age;
    if (out == NULL || arcs < 1 || points < 2) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    age = s.contact_age < 0.0 ? 0.0 : s.contact_age;
    for (a = 0; a < arcs; ++a) {
        double radius = 15.0 + age * (100.0 + (double)a * 30.0);
        for (j = 0; j < points; ++j) {
            double u = (double)j / (double)(points - 1);
            double ang = -1.5 + u * 3.0;
            NemsisMechaPoint *p = &out[a * points + j];
            p->x = (float)(cos(ang) * radius);
            p->y = (float)(sin(ang) * radius * 0.8);
            p->width = (float)(2.5 - 0.5 * (double)a);
            p->alpha = (float)clamp01(s.arc_fade * 0.65 * sin(u * NEMSIS_MECHA_PI));
        }
    }
    return 1;
}

/* Sparks: shards thrown out from the contact point. They fly forward, then drop. Each
 * shard is a short streak behind its head. */
int nemsis_mecha_sparks(const NemsisMechaTiming *t, double frame, double distance,
    NemsisMechaShard *out, int count) {
    NemsisMechaStage s;
    int i;
    double age;
    if (out == NULL || count < 1) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    age = s.contact_age < 0.0 ? 0.0 : s.contact_age;
    for (i = 0; i < count; ++i) {
        double angle = (hash01(i + 40) - 0.5) * 3.3;
        double hash = hash01(i + 60);
        double speed = 70.0 + 120.0 * hash;
        double vx = cos(angle) * speed;
        double vy = sin(angle) * speed;
        double head_x = vx * age;
        double head_y = vy * age + age * age * 80.0;
        double streak = 8.0 + s.arc_fade * 12.0;
        NemsisMechaShard *p = &out[i];
        p->x = (float)(head_x - cos(angle) * streak);
        p->y = (float)(head_y - sin(angle) * streak);
        p->angle = (float)angle;
        p->length = (float)streak;
        p->alpha = (float)clamp01(s.arc_fade * 0.8);
    }
    return 1;
}

/* Lights in fist space: the fist charge, the trail glow at the fist, and the contact flash
 * at the target (the punch distance). */
int nemsis_mecha_lights(const NemsisMechaTiming *t, double frame, double distance,
    NemsisMechaLight *out, int count) {
    NemsisMechaStage s;
    double age;
    if (out == NULL || count < NEMSIS_MECHA_LIGHTS) return 0;
    if (!valid_input(t, frame, distance)) return 0;
    make_stage(t, frame, distance, &s);
    age = s.contact_age < 0.0 ? 0.0 : s.contact_age;

    out[0].x = 0.0f;
    out[0].y = 0.0f;
    out[0].strength = (float)(0.4 * s.charge * s.charge_out);
    out[0].diameter = (float)(55.0 + 105.0 * s.charge);
    out[0].hue = 0.52f;

    out[1].x = 0.0f;
    out[1].y = 0.0f;
    out[1].strength = (float)(0.3 * s.trail);
    out[1].diameter = 105.0f;
    out[1].hue = 0.5f;

    out[2].x = (float)distance;
    out[2].y = 0.0f;
    out[2].strength = (float)(0.38 * s.arc_fade);
    out[2].diameter = (float)(110.0 + 90.0 * age);
    out[2].hue = 0.5f;
    return 1;
}
