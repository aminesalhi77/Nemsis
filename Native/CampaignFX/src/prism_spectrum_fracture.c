#include "prism_spectrum_fracture.h"

#include <math.h>
#include <stddef.h>

#define NEMSIS_PRISM_PI 3.14159265358979323846
#define NEMSIS_PRISM_TAU (2.0 * NEMSIS_PRISM_PI)

/* Upper bounds that keep every sampler finite and bounded. */
#define NEMSIS_PRISM_MAX_FPS 240.0
#define NEMSIS_PRISM_MAX_FRAME 1000.0
#define NEMSIS_PRISM_MAX_DISTANCE 5000.0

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

static double wrap01(double v) {
    v = fmod(v, 1.0);
    return v < 0.0 ? v + 1.0 : v;
}

static int valid_timing(const NemsisPrismTiming *t, double distance) {
    if (t == NULL) return 0;
    if (!finite_in(t->fps, 1.0, NEMSIS_PRISM_MAX_FPS)) return 0;
    if (!finite_in(t->release, 1.0, NEMSIS_PRISM_MAX_FRAME)) return 0;
    if (!finite_in(t->impact, t->release + 1.0, NEMSIS_PRISM_MAX_FRAME)) return 0;
    if (!finite_in(t->end, t->impact + 1.0, NEMSIS_PRISM_MAX_FRAME)) return 0;
    if (!finite_in(distance, 1.0, NEMSIS_PRISM_MAX_DISTANCE)) return 0;
    return 1;
}

/* One stage snapshot per frame. Every layer reads from this, so the whole
 * attack shares one clock and nothing is scheduled per segment. */
typedef struct {
    double frame;
    double charge;   /* 0..1 gather before release */
    double travel;   /* 0..1 eased beam front from release to impact */
    double beam;     /* 0..1 beam presence, ramps in after release */
    double age;      /* seconds since contact, 0 before contact */
    double dissolve; /* 0..1 from contact to clip end */
    double fade;     /* 1 until dissolve, then 0 at the clip end */
    double crystal;  /* 0..1 crystal visibility, collapses at release */
    double front;    /* beam front in beam-space units */
} NemsisPrismStage;

static void make_stage(const NemsisPrismTiming *t, double frame, double distance, NemsisPrismStage *s) {
    double span = t->impact - t->release;
    s->frame = frame;
    s->charge = smooth01(frame / t->release);
    s->travel = smooth01((frame - t->release) / span);
    s->beam = clamp01((frame - t->release) / 2.0);
    s->age = frame > t->impact ? (frame - t->impact) / t->fps : 0.0;
    s->dissolve = smooth01((frame - t->impact) / (t->end - t->impact));
    s->fade = 1.0 - s->dissolve;
    s->crystal = clamp01(frame / 4.0) * (1.0 - smooth01((frame - t->release) / 6.0));
    s->front = distance * s->travel;
}

/* Anticipation: motes gather on the socket. Delivery: the same motes stream
 * along the beam, carried by the front. Dissolution: they rise and fade. */
int nemsis_prism_motes(const NemsisPrismTiming *t, double frame, double distance,
    NemsisPrismParticle *out, int count) {
    NemsisPrismStage s;
    int i;
    if (!valid_timing(t, distance) || out == NULL || count != NEMSIS_PRISM_MOTES) return 0;
    if (!finite_in(frame, -1.0, NEMSIS_PRISM_MAX_FRAME)) return 0;
    make_stage(t, frame, distance, &s);
    for (i = 0; i < count; ++i) {
        double orbit = 70.0 - 45.0 * s.charge + 6.0 * hash01(i + 11);
        double angle = hash01(i + 3) * NEMSIS_PRISM_TAU + frame * (0.10 + 0.08 * hash01(i + 7));
        double gather_x = cos(angle) * orbit;
        double gather_y = sin(angle) * orbit * 0.55 - 8.0;
        double rate = 1.4 + 1.2 * hash01(i + 19);
        double p = wrap01(hash01(i + 29) + (frame - t->release) / t->fps * rate * 0.5);
        double stream_x = s.front * p;
        double stream_y = sin(p * NEMSIS_PRISM_TAU * 1.5 + frame * 0.2 + (double)i) * (3.0 + 5.0 * p);
        double gather_weight = 1.0 - s.beam;
        double stream_weight = s.beam * s.fade;
        double rise = s.age * (10.0 + 20.0 * hash01(i + 41));
        double gather_alpha = (0.15 + 0.7 * s.charge) * gather_weight;
        double stream_alpha = 0.85 * stream_weight * sin(p * NEMSIS_PRISM_PI);
        out[i].x = (float)(gather_x * gather_weight + stream_x * s.beam);
        out[i].y = (float)(gather_y * gather_weight + stream_y * s.beam - rise);
        out[i].alpha = (float)clamp01(gather_alpha + stream_alpha);
        out[i].size = (float)(1.2 + 1.8 * hash01(i + 53));
        out[i].hue = (float)hash01(i + 61);
    }
    return 1;
}

/* The prism crystal: three faceted triangles around the socket. It spins while
 * it gathers, then collapses into the beam at release. */
int nemsis_prism_crystal(const NemsisPrismTiming *t, double frame, double distance,
    NemsisPrismPoint *out, int verts) {
    NemsisPrismStage s;
    int k;
    if (!valid_timing(t, distance) || out == NULL || verts != NEMSIS_PRISM_CRYSTAL_VERTS) return 0;
    if (!finite_in(frame, -1.0, NEMSIS_PRISM_MAX_FRAME)) return 0;
    make_stage(t, frame, distance, &s);
    {
        double radius = (6.0 + 22.0 * s.charge) * (1.0 - 0.6 * s.beam);
        double spin = frame * 0.12;
        for (k = 0; k < 3; ++k) {
            double a0 = spin + (double)k * NEMSIS_PRISM_TAU / 3.0;
            double a1 = a0 + NEMSIS_PRISM_TAU / 3.0;
            double facet_alpha = s.crystal * (0.35 + 0.5 * s.charge) * (k % 2 ? 0.8 : 1.0);
            double width = (k == 0 ? 1.5 : 1.0) * (1.0 + 0.4 * sin(frame * 0.3 + (double)k));
            int base = k * 3;
            out[base].x = 0.0f;
            out[base].y = 0.0f;
            out[base].width = (float)width;
            out[base].alpha = (float)(facet_alpha * 0.4);
            out[base + 1].x = (float)(cos(a0) * radius);
            out[base + 1].y = (float)(sin(a0) * radius * 0.55);
            out[base + 1].width = (float)width;
            out[base + 1].alpha = (float)facet_alpha;
            out[base + 2].x = (float)(cos(a1) * radius);
            out[base + 2].y = (float)(sin(a1) * radius * 0.55);
            out[base + 2].width = (float)width;
            out[base + 2].alpha = (float)facet_alpha;
        }
    }
    return 1;
}

/* Five dispersion bands along the beam. They fan out as the front travels, and
 * wobble with secondary motion. The outer bands are dimmer. */
int nemsis_prism_bands(const NemsisPrismTiming *t, double frame, double distance,
    NemsisPrismPoint *out, int bands, int points) {
    NemsisPrismStage s;
    int b;
    int p;
    if (!valid_timing(t, distance) || out == NULL) return 0;
    if (bands != NEMSIS_PRISM_BANDS || points != NEMSIS_PRISM_BAND_POINTS) return 0;
    if (!finite_in(frame, -1.0, NEMSIS_PRISM_MAX_FRAME)) return 0;
    make_stage(t, frame, distance, &s);
    for (b = 0; b < bands; ++b) {
        double centre_offset = (double)(b - 2);
        double edge = 1.0 - 0.25 * fabs(centre_offset);
        double fan = 2.0 + 8.0 * s.travel + 6.0 * smooth01(s.age * 2.0);
        for (p = 0; p < points; ++p) {
            double u = (double)p / (double)(points - 1);
            int k = (b * points + p);
            double x = s.front * u;
            double wobble = sin(u * 11.0 - frame * 0.45 + (double)b * 1.3) * (1.5 + 5.0 * u) * s.travel;
            double y = centre_offset * fan * u + wobble;
            double width = (2.2 + 3.0 * (1.0 - u)) * (0.6 + 0.4 * s.beam);
            double alpha = s.beam * s.fade * (0.35 + 0.5 * u) * edge;
            out[k].x = (float)x;
            out[k].y = (float)y;
            out[k].width = (float)width;
            out[k].alpha = (float)clamp01(alpha);
        }
    }
    return 1;
}

/* The white-hot core that runs down the middle of the bands. */
int nemsis_prism_core(const NemsisPrismTiming *t, double frame, double distance,
    NemsisPrismPoint *out, int points) {
    NemsisPrismStage s;
    int p;
    if (!valid_timing(t, distance) || out == NULL || points != NEMSIS_PRISM_CORE_POINTS) return 0;
    if (!finite_in(frame, -1.0, NEMSIS_PRISM_MAX_FRAME)) return 0;
    make_stage(t, frame, distance, &s);
    for (p = 0; p < points; ++p) {
        double u = (double)p / (double)(points - 1);
        double x = s.front * u;
        double y = sin(u * 7.0 - frame * 0.6) * (1.2 * (1.0 - u)) * s.travel;
        double pulse = 1.0 + 0.25 * sin(frame * 0.8 + u * 4.0);
        double width = 1.8 * pulse * (1.0 - 0.55 * u) * (0.8 + 0.2 * s.beam);
        double alpha = s.beam * s.fade * 0.95 * (0.5 + 0.5 * u);
        out[p].x = (float)x;
        out[p].y = (float)y;
        out[p].width = (float)width;
        out[p].alpha = (float)clamp01(alpha);
    }
    return 1;
}

/* Riders are spectrum shards carried by the beam front. They stream back from
 * the front while it travels and fade after contact. */
int nemsis_prism_riders(const NemsisPrismTiming *t, double frame, double distance,
    NemsisPrismShard *out, int count) {
    NemsisPrismStage s;
    int i;
    if (!valid_timing(t, distance) || out == NULL || count != NEMSIS_PRISM_RIDERS) return 0;
    if (!finite_in(frame, -1.0, NEMSIS_PRISM_MAX_FRAME)) return 0;
    make_stage(t, frame, distance, &s);
    for (i = 0; i < count; ++i) {
        double speed = 0.8 + 0.4 * hash01(i + 97);
        double phase = wrap01(hash01(i + 91) + frame * 0.035 * speed);
        double trail = fmin(90.0, s.front);
        double x = s.front - phase * trail;
        double y = sin(phase * NEMSIS_PRISM_TAU * 2.0 + (double)i) * (4.0 + 6.0 * phase) * s.travel;
        double calm = 1.0 - clamp01(s.age * 2.0);
        double alpha = s.travel * s.fade * sin(phase * NEMSIS_PRISM_PI) * 0.9 * calm;
        out[i].x = (float)x;
        out[i].y = (float)y;
        out[i].angle = (float)(sin(frame * 0.4 + (double)i) * 0.2);
        out[i].length = (float)(5.0 + 6.0 * hash01(i + 101));
        out[i].alpha = (float)clamp01(alpha);
    }
    return 1;
}

/* Twinkles along the beam. Each glint flashes on its own phase. */
int nemsis_prism_glints(const NemsisPrismTiming *t, double frame, double distance,
    NemsisPrismParticle *out, int count) {
    NemsisPrismStage s;
    int i;
    if (!valid_timing(t, distance) || out == NULL || count != NEMSIS_PRISM_GLINTS) return 0;
    if (!finite_in(frame, -1.0, NEMSIS_PRISM_MAX_FRAME)) return 0;
    make_stage(t, frame, distance, &s);
    for (i = 0; i < count; ++i) {
        double u = hash01(i + 151);
        double twinkle_wave = sin(frame * 0.5 + (double)i * 2.3);
        double twinkle = twinkle_wave > 0.0 ? twinkle_wave * twinkle_wave * twinkle_wave : 0.0;
        out[i].x = (float)(s.front * u);
        out[i].y = (float)((hash01(i + 157) - 0.5) * 16.0 * s.travel);
        out[i].alpha = (float)clamp01(twinkle * s.beam * s.fade * 0.9);
        out[i].size = (float)(1.0 + 1.6 * hash01(i + 163));
        out[i].hue = (float)hash01(i + 167);
    }
    return 1;
}

/* Light shafts rise from the contact point after impact, then dissolve. */
int nemsis_prism_shafts(const NemsisPrismTiming *t, double frame, double distance,
    NemsisPrismShard *out, int count) {
    NemsisPrismStage s;
    int i;
    if (!valid_timing(t, distance) || out == NULL || count != NEMSIS_PRISM_SHAFTS) return 0;
    if (!finite_in(frame, -1.0, NEMSIS_PRISM_MAX_FRAME)) return 0;
    make_stage(t, frame, distance, &s);
    for (i = 0; i < count; ++i) {
        double spread = (double)i / (double)(count - 1) - 0.5;
        double angle = -NEMSIS_PRISM_PI * 0.5 + spread * 2.6 + (hash01(i + 71) - 0.5) * 0.2;
        double length = (30.0 + 130.0 * hash01(i + 73)) * smooth01(s.age * 3.0) * (1.0 - 0.3 * s.dissolve);
        double alpha = clamp01(s.age * 6.0) * s.fade * (0.45 + 0.4 * hash01(i + 79));
        out[i].x = 0.0f;
        out[i].y = 0.0f;
        out[i].angle = (float)angle;
        out[i].length = (float)length;
        out[i].alpha = (float)clamp01(alpha);
    }
    return 1;
}

/* A spectrum burst thrown from the contact point: a ballistic upward cone with
 * gravity, a short hot start, and a fade. Hue picks the band colour. */
int nemsis_prism_burst(const NemsisPrismTiming *t, double frame, double distance,
    NemsisPrismParticle *out, int count) {
    NemsisPrismStage s;
    int i;
    if (!valid_timing(t, distance) || out == NULL || count != NEMSIS_PRISM_BURST) return 0;
    if (!finite_in(frame, -1.0, NEMSIS_PRISM_MAX_FRAME)) return 0;
    make_stage(t, frame, distance, &s);
    for (i = 0; i < count; ++i) {
        double a = s.age;
        double theta = -NEMSIS_PRISM_PI * 0.5 + (hash01(i + 113) - 0.5) * NEMSIS_PRISM_PI * 1.4;
        double v = 60.0 + 120.0 * hash01(i + 127);
        double alpha = 0.0;
        double size = 0.0;
        if (a > 0.0) {
            alpha = clamp01(a * 12.0) * (1.0 - smooth01((a - 0.2) / 1.4)) * (0.7 + 0.3 * hash01(i + 131)) * s.fade;
            size = (1.6 + 2.2 * hash01(i + 137)) * (1.0 - 0.5 * smooth01(a / 1.4));
        }
        out[i].x = (float)(cos(theta) * v * a);
        out[i].y = (float)(sin(theta) * v * a + 170.0 * a * a);
        out[i].alpha = (float)clamp01(alpha);
        out[i].size = (float)size;
        out[i].hue = (float)hash01(i + 139);
    }
    return 1;
}

/* Three chromatic rings expanding on the ground at the contact point. Each ring
 * sits a little further right than the last, which gives chromatic separation. */
int nemsis_prism_rings(const NemsisPrismTiming *t, double frame, double distance,
    NemsisPrismPoint *out, int rings, int points) {
    NemsisPrismStage s;
    int r;
    int p;
    if (!valid_timing(t, distance) || out == NULL) return 0;
    if (rings != NEMSIS_PRISM_RINGS || points != NEMSIS_PRISM_RING_POINTS) return 0;
    if (!finite_in(frame, -1.0, NEMSIS_PRISM_MAX_FRAME)) return 0;
    make_stage(t, frame, distance, &s);
    for (r = 0; r < rings; ++r) {
        double radius = 4.0 + s.age * (70.0 + 22.0 * (double)r);
        double offset = (double)r * 1.6 * clamp01(s.age * 2.0);
        double alpha = (s.age > 0.0 ? 1.0 : 0.0) * (1.0 - smooth01(s.age / 1.3)) * (0.9 - 0.2 * (double)r) * s.fade;
        for (p = 0; p < points; ++p) {
            double ang = (double)p / (double)points * NEMSIS_PRISM_TAU;
            int k = r * points + p;
            out[k].x = (float)(cos(ang) * radius + offset);
            out[k].y = (float)(sin(ang) * radius * 0.42);
            out[k].width = (float)(2.6 - 0.6 * (double)r);
            out[k].alpha = (float)clamp01(alpha);
        }
    }
    return 1;
}

/* Lens-flare streaks at the contact point. Six spikes, with the horizontal pair
 * brightest. They are gone within about half a second. */
int nemsis_prism_flares(const NemsisPrismTiming *t, double frame, double distance,
    NemsisPrismShard *out, int count) {
    NemsisPrismStage s;
    int i;
    if (!valid_timing(t, distance) || out == NULL || count != NEMSIS_PRISM_FLARES) return 0;
    if (!finite_in(frame, -1.0, NEMSIS_PRISM_MAX_FRAME)) return 0;
    make_stage(t, frame, distance, &s);
    for (i = 0; i < count; ++i) {
        double length = s.age > 0.0 ? 20.0 + 110.0 * (1.0 - smooth01(s.age / 0.35)) : 0.0;
        double brightness = (i % 3 == 0) ? 1.0 : 0.6;
        double alpha = clamp01(s.age * 20.0) * (1.0 - smooth01(s.age / 0.5)) * brightness;
        out[i].x = 0.0f;
        out[i].y = 0.0f;
        out[i].angle = (float)((double)i * NEMSIS_PRISM_PI / 3.0 + 0.12);
        out[i].length = (float)length;
        out[i].alpha = (float)clamp01(alpha);
    }
    return 1;
}

/* Caustic lines of light on the floor under the Prism. They widen with the
 * travel, and fade out when the clip dissolves. Floor space, origin at feet. */
int nemsis_prism_caustic(const NemsisPrismTiming *t, double frame, double distance,
    NemsisPrismPoint *out, int lines, int points) {
    NemsisPrismStage s;
    int l;
    int p;
    if (!valid_timing(t, distance) || out == NULL) return 0;
    if (lines != NEMSIS_PRISM_CAUSTIC_LINES || points != NEMSIS_PRISM_CAUSTIC_POINTS) return 0;
    if (!finite_in(frame, -1.0, NEMSIS_PRISM_MAX_FRAME)) return 0;
    make_stage(t, frame, distance, &s);
    for (l = 0; l < lines; ++l) {
        double row = ((double)l - (double)(lines - 1) * 0.5) * 4.0;
        double envelope = (0.25 * s.charge * (1.0 - s.beam) + 0.6 * s.beam) * s.fade;
        for (p = 0; p < points; ++p) {
            double u = (double)p / (double)(points - 1);
            double half = 22.0 + 60.0 * s.travel;
            double x = (u * 2.0 - 1.0) * half;
            double y = row + sin(u * 6.0 + frame * 0.25 + (double)l * 1.7) * 2.2;
            double edge = 1.0 - fabs(u * 2.0 - 1.0);
            double shimmer = 0.6 + 0.4 * sin(frame * 0.2 + (double)l);
            int k = l * points + p;
            out[k].x = (float)x;
            out[k].y = (float)y;
            out[k].width = 1.4f;
            out[k].alpha = (float)clamp01(envelope * edge * 0.7 * shimmer);
        }
    }
    return 1;
}

/* Light sources for the battle lighting: the socket while it gathers, the
 * middle of the beam while it travels, and the contact flash. Each source has a
 * strength and a hue that the caller converts to colour. */
int nemsis_prism_lights(const NemsisPrismTiming *t, double frame, double distance,
    NemsisPrismLight *out, int count) {
    NemsisPrismStage s;
    if (!valid_timing(t, distance) || out == NULL || count != NEMSIS_PRISM_LIGHTS) return 0;
    if (!finite_in(frame, -1.0, NEMSIS_PRISM_MAX_FRAME)) return 0;
    make_stage(t, frame, distance, &s);
    out[0].x = 0.0f;
    out[0].y = 0.0f;
    out[0].strength = (float)clamp01(s.charge * 0.5 * (1.0 - s.beam));
    out[0].diameter = (float)(60.0 + 80.0 * s.charge);
    out[0].hue = (float)wrap01(0.75 + frame * 0.01);
    out[1].x = (float)(s.front * 0.5);
    out[1].y = 0.0f;
    out[1].strength = (float)clamp01(0.45 * s.beam * s.fade);
    out[1].diameter = (float)(40.0 + 120.0 * s.travel);
    out[1].hue = (float)wrap01(0.35 + frame * 0.008);
    out[2].x = (float)distance;
    out[2].y = 0.0f;
    out[2].strength = (float)clamp01((s.age > 0.0 ? 0.9 * (1.0 - smooth01(s.age / 0.6)) : 0.0) + 0.3 * s.fade * (s.age > 0.0 ? 1.0 : 0.0));
    out[2].diameter = (float)(100.0 + 120.0 * smooth01(s.age * 2.0));
    out[2].hue = (float)wrap01(0.1 + s.age * 0.6);
    return 1;
}
