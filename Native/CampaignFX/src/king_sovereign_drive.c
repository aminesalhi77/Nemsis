#include "king_sovereign_drive.h"
#include <math.h>
#include <stdint.h>

#define DRIVE_TAU 6.283185307179586
#define DRIVE_PI 3.141592653589793
#define DRIVE_MAX_DISTANCE 5000.0
#define DRIVE_MIN_DISTANCE 1.0

/* Pure, allocation-free helpers. Every sampler is a function of its inputs only,
 * so scrubbing the attack or replaying it always yields the same frame. */

static double clamp_range(double value, double low, double high) {
    if (value < low) return low;
    if (value > high) return high;
    return value;
}

static double smooth_step(double edge0, double edge1, double x) {
    double t;
    if (edge1 <= edge0) return x >= edge1 ? 1.0 : 0.0;
    t = clamp_range((x - edge0) / (edge1 - edge0), 0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
}

static uint32_t hash_u32(uint32_t n) {
    n ^= n >> 16;
    n *= 0x7feb352dU;
    n ^= n >> 15;
    n *= 0x846ca68bU;
    n ^= n >> 16;
    return n;
}

static double hash_unit(uint32_t index, uint32_t salt) {
    return (double)hash_u32(index * 2654435761U + salt * 40503U + 2024U) / 4294967295.0;
}

static int timing_valid(const NemsisDriveTiming *t, double frame) {
    if (!t || !isfinite(frame)) return 0;
    if (!isfinite(t->fps) || t->fps <= 0.0) return 0;
    if (!isfinite(t->travel_start) || !isfinite(t->impact) || !isfinite(t->recover)) return 0;
    if (!isfinite(t->trail_end) || !isfinite(t->return_end) || !isfinite(t->end)) return 0;
    return t->travel_start > 0.0 && t->impact > t->travel_start &&
        t->recover > t->impact && t->trail_end > t->impact &&
        t->return_end > t->recover && t->end > t->return_end;
}

static int distance_valid(double distance) {
    return isfinite(distance) && distance >= DRIVE_MIN_DISTANCE && distance <= DRIVE_MAX_DISTANCE;
}

static double frame_clamp(const NemsisDriveTiming *t, double frame) {
    return clamp_range(frame, 0.0, t->end);
}

/* Ease-out cubic over the advance: the lance accelerates off the staff and settles on contact. */
static double drive_reach(const NemsisDriveTiming *t, double f) {
    double raw = clamp_range((f - t->travel_start) / (t->impact - t->travel_start), 0.0, 1.0);
    double inv = 1.0 - raw;
    return 1.0 - inv * inv * inv;
}

/* Phase envelopes. Gather runs to the advance; drive runs to contact; retract
 * follows contact; ember and fade follow the return to home. */
int nemsis_drive_phase(const NemsisDriveTiming *timing, double frame, NemsisDrivePhase *out) {
    double f, fps, after, gather, drive, contact, flash, retract, ember, fade;
    if (!out || !timing_valid(timing, frame)) return 0;
    fps = timing->fps;
    f = frame_clamp(timing, frame);
    after = f >= timing->impact ? 1.0 : 0.0;
    gather = smooth_step(0.0, timing->travel_start, f);
    drive = smooth_step(timing->travel_start, timing->impact, f);
    contact = after * (1.0 - smooth_step(timing->impact, timing->impact + 0.3 * fps, f));
    flash = after * (1.0 - smooth_step(timing->impact, timing->impact + 0.12 * fps, f));
    retract = smooth_step(timing->impact, timing->recover, f);
    ember = smooth_step(timing->impact, timing->impact + 0.2 * fps, f) *
        (1.0 - smooth_step(timing->return_end - 0.4 * fps, timing->return_end, f));
    fade = smooth_step(timing->return_end, timing->end, f);
    out->gather = (float)gather;
    out->drive = (float)drive;
    out->contact = (float)contact;
    out->retract = (float)retract;
    out->ember = (float)ember;
    out->fade = (float)fade;
    out->flash = (float)flash;
    return 1;
}

int nemsis_drive_reach(const NemsisDriveTiming *timing, double frame, double *out) {
    if (!out || !timing_valid(timing, frame)) return 0;
    *out = drive_reach(timing, frame_clamp(timing, frame));
    return 1;
}

/* Deforming gold-violet lance from the staff (x=0) to the eased head. Two
 * travelling waves give it life; it thins and shortens as it withdraws. */
int nemsis_drive_lance(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDrivePoint *out, int count) {
    NemsisDrivePhase p;
    double f, time_s, head, u, env, wave, sway, width, alpha, flow, out_fade;
    int i;
    if (!out || count < 2 || count > NEMSIS_DRIVE_LANCE_POINTS) return 0;
    if (!distance_valid(distance) || !nemsis_drive_phase(timing, frame, &p)) return 0;
    f = frame_clamp(timing, frame);
    time_s = f / timing->fps;
    head = distance * drive_reach(timing, f) * (1.0 - 0.92 * (double)p.retract);
    out_fade = 1.0 - smooth_step(timing->recover, timing->return_end, f);
    for (i = 0; i < count; ++i) {
        u = (double)i / (double)(count - 1);
        env = sin(DRIVE_PI * u);
        if (env < 0.0) env = 0.0;
        wave = 0.7 * sin(DRIVE_TAU * 1.6 * u - 9.0 * time_s) + 0.3 * sin(DRIVE_TAU * 3.2 * u + 5.0 * time_s);
        sway = wave * distance * 0.035 * (0.25 + 0.75 * u) * (double)p.drive * (1.0 - 0.8 * (double)p.retract);
        width = (0.6 + 6.0 * sqrt(env)) * (0.4 + 0.6 * (double)p.drive) * (1.0 - 0.5 * (double)p.retract);
        width += 0.8 * (double)p.contact * env;
        flow = 0.6 + 0.4 * sin(DRIVE_TAU * 2.0 * u - 14.0 * time_s);
        alpha = (double)p.drive * (1.0 - 0.85 * (double)p.retract) * (0.4 + 0.6 * sqrt(env)) * flow * out_fade;
        alpha += (double)p.flash * smooth_step(0.85, 1.0, u) * 0.6;
        out[i].x = (float)(u * head);
        out[i].y = (float)sway;
        out[i].width = (float)(width < 0.0 ? 0.0 : width);
        out[i].alpha = (float)clamp_range(alpha, 0.0, 1.0);
    }
    return count;
}

/* Gather motes spiral inward to the staff tip and speed up as they collapse. */
int nemsis_drive_motes(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDriveParticle *out, int count) {
    NemsisDrivePhase p;
    double f, birth, life_in, s, radius, theta, spin, collapse_fade, seed_r, seed_w;
    int i;
    if (!out || count < 1 || count > NEMSIS_DRIVE_MOTES) return 0;
    if (!distance_valid(distance) || !nemsis_drive_phase(timing, frame, &p)) return 0;
    f = frame_clamp(timing, frame);
    for (i = 0; i < count; ++i) {
        uint32_t idx = (uint32_t)i;
        birth = 0.5 * timing->travel_start * hash_unit(idx, 201);
        s = smooth_step(birth, timing->impact, f);
        seed_r = 0.55 + 0.45 * hash_unit(idx, 203);
        seed_w = 6.0 + 6.0 * hash_unit(idx, 207);
        spin = seed_w * (f - birth) / timing->fps * (1.0 + 2.0 * s);
        theta = DRIVE_TAU * hash_unit(idx, 211) + spin;
        radius = (14.0 + 0.02 * distance) * seed_r * (1.0 - s);
        life_in = smooth_step(birth, birth + 0.15 * timing->fps, f);
        collapse_fade = 1.0 - smooth_step(timing->impact - 0.1 * timing->fps, timing->impact + 0.1 * timing->fps, f);
        out[i].x = (float)(cos(theta) * radius);
        out[i].y = (float)(sin(theta) * radius * 0.6);
        out[i].size = (float)((0.9 + 1.6 * hash_unit(idx, 213)) * (1.0 + 0.5 * (1.0 - s)));
        out[i].alpha = (float)clamp_range(life_in * collapse_fade * (1.0 - (double)p.fade) * 0.9, 0.0, 1.0);
    }
    return count;
}

/* Charge ring around the staff: a wobbling, breathing loop that closes into the tip. */
int nemsis_drive_ring(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDrivePoint *out, int count) {
    NemsisDrivePhase p;
    double f, time_s, collapse, radius, u, theta, wobble, arc, alpha;
    int i;
    if (!out || count < 8 || count > NEMSIS_DRIVE_RING_POINTS) return 0;
    if (!distance_valid(distance) || !nemsis_drive_phase(timing, frame, &p)) return 0;
    f = frame_clamp(timing, frame);
    time_s = f / timing->fps;
    collapse = smooth_step(0.0, timing->impact, f);
    radius = (14.0 + 0.02 * distance) * (1.0 - 0.5 * collapse) * (1.0 - 0.85 * (double)p.drive);
    for (i = 0; i < count; ++i) {
        u = (double)i / (double)count;
        theta = DRIVE_TAU * u;
        wobble = 1.0 + 0.12 * sin(3.0 * theta - 7.0 * time_s);
        arc = 0.5 + 0.5 * cos(2.0 * theta + 5.0 * time_s);
        alpha = (1.0 - (double)p.drive) * smooth_step(0.0, 0.2 * timing->fps, f) * arc * (1.0 - (double)p.fade);
        out[i].x = (float)(cos(theta) * radius * wobble);
        out[i].y = (float)(sin(theta) * radius * wobble * 0.6);
        out[i].width = (float)(1.0 + 1.5 * arc);
        out[i].alpha = (float)clamp_range(alpha, 0.0, 1.0);
    }
    return count;
}

/* Helical filaments wind around the lance core. Each strand has its own phase. */
int nemsis_drive_filaments(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDrivePoint *out, int strands, int points) {
    NemsisDrivePhase p;
    double f, time_s, head, u, sway, phase, amp, out_fade, alpha, wave;
    int s, j;
    if (!out || strands < 1 || strands > NEMSIS_DRIVE_STRANDS) return 0;
    if (points < 2 || points > NEMSIS_DRIVE_STRAND_POINTS) return 0;
    if (!distance_valid(distance) || !nemsis_drive_phase(timing, frame, &p)) return 0;
    f = frame_clamp(timing, frame);
    time_s = (f - timing->travel_start) / timing->fps;
    if (time_s < 0.0) time_s = 0.0;
    head = distance * drive_reach(timing, f) * (1.0 - 0.92 * (double)p.retract);
    out_fade = 1.0 - smooth_step(timing->recover, timing->return_end, f);
    for (s = 0; s < strands; ++s) {
        phase = DRIVE_TAU * (double)s / (double)strands;
        for (j = 0; j < points; ++j) {
            u = (double)j / (double)(points - 1);
            wave = DRIVE_TAU * 1.3 * u + phase - 10.0 * time_s;
            sway = sin(wave);
            amp = distance * 0.02 * sin(DRIVE_PI * u) * (double)p.drive * (1.0 - 0.8 * (double)p.retract);
            alpha = (double)p.drive * (1.0 - 0.85 * (double)p.retract) * (0.25 + 0.5 * sin(DRIVE_PI * u));
            alpha *= (0.55 + 0.45 * cos(wave)) * out_fade;
            out[s * points + j].x = (float)(u * head);
            out[s * points + j].y = (float)(sway * amp);
            out[s * points + j].width = (float)(0.5 + 1.5 * (1.0 - u) * (1.0 - 0.6 * (double)p.retract));
            out[s * points + j].alpha = (float)clamp_range(alpha, 0.0, 1.0);
        }
    }
    return strands * points;
}

/* Contact shards burst forward from the target and fall under gravity. Positions
 * are measured from the staff, so the contact point sits at x = distance. */
int nemsis_drive_shards(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDriveShard *out, int count) {
    NemsisDrivePhase p;
    double f, birth, age, life, theta, speed, gravity, vx, vy, fade_s, px, py;
    int i;
    if (!out || count < 1 || count > NEMSIS_DRIVE_SHARDS) return 0;
    if (!distance_valid(distance) || !nemsis_drive_phase(timing, frame, &p)) return 0;
    f = frame_clamp(timing, frame);
    for (i = 0; i < count; ++i) {
        uint32_t idx = (uint32_t)i;
        birth = timing->impact + 0.08 * timing->fps * hash_unit(idx, 221);
        age = (f - birth) / timing->fps;
        if (age < 0.0) age = 0.0;
        life = 0.35 + 0.25 * hash_unit(idx, 223);
        theta = DRIVE_PI * (hash_unit(idx, 227) - 0.5) * 0.9;
        speed = distance * (0.12 + 0.18 * hash_unit(idx, 229));
        gravity = distance * (0.8 + 0.6 * hash_unit(idx, 233));
        px = distance + cos(theta) * speed * age;
        py = sin(theta) * speed * age + 0.5 * gravity * age * age;
        vx = cos(theta) * speed;
        vy = sin(theta) * speed + gravity * age;
        fade_s = smooth_step(0.0, life, age);
        out[i].x = (float)px;
        out[i].y = (float)py;
        out[i].angle = (float)atan2(vy, vx);
        out[i].length = (float)((6.0 + 10.0 * hash_unit(idx, 237)) * (1.0 - 0.5 * fade_s));
        out[i].alpha = (float)clamp_range((f >= birth ? 1.0 : 0.0) * (1.0 - fade_s) * (1.0 - (double)p.fade), 0.0, 1.0);
    }
    return count;
}

/* Radial rays pulse out from the contact point for a fraction of a second. */
int nemsis_drive_rays(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDrivePoint *out, int count) {
    NemsisDrivePhase p;
    double f, pulse_t, grow, fade, seed, theta, len, alive;
    int i;
    if (!out || count < 1 || count > NEMSIS_DRIVE_RAYS) return 0;
    if (!distance_valid(distance) || !nemsis_drive_phase(timing, frame, &p)) return 0;
    f = frame_clamp(timing, frame);
    pulse_t = (f - timing->impact) / timing->fps;
    if (pulse_t < 0.0) pulse_t = 0.0;
    alive = f >= timing->impact ? 1.0 : 0.0;
    grow = smooth_step(0.0, 0.18, pulse_t);
    fade = 1.0 - smooth_step(0.1, 0.45, pulse_t);
    for (i = 0; i < count; ++i) {
        seed = hash_unit((uint32_t)i, 241);
        theta = DRIVE_TAU * ((double)i + 0.5 * seed) / (double)count;
        len = (distance * 0.02 + 14.0) * (0.6 + 0.8 * seed) * grow;
        out[i].x = (float)(cos(theta) * len);
        out[i].y = (float)(sin(theta) * len * 0.5);
        out[i].width = (float)(1.0 + 1.8 * (1.0 - seed));
        out[i].alpha = (float)clamp_range(alive * fade * (0.5 + 0.5 * seed) * (1.0 - (double)p.fade), 0.0, 1.0);
    }
    return count;
}

/* After withdrawal the lance tail whips in a damped spring around the tip. */
int nemsis_drive_whip(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDrivePoint *out, int count) {
    NemsisDrivePhase p;
    double f, t, decay, amp, head, u, sway, alpha;
    int i;
    if (!out || count < 2 || count > NEMSIS_DRIVE_WHIP_POINTS) return 0;
    if (!distance_valid(distance) || !nemsis_drive_phase(timing, frame, &p)) return 0;
    f = frame_clamp(timing, frame);
    t = (f - timing->impact) / timing->fps;
    if (t < 0.0) t = 0.0;
    decay = exp(-2.4 * t);
    amp = distance * 0.035 * decay;
    head = distance * drive_reach(timing, f) * (1.0 - 0.92 * (double)p.retract);
    for (i = 0; i < count; ++i) {
        u = (double)i / (double)(count - 1);
        sway = sin(DRIVE_TAU * 2.2 * t - 5.0 * u) * amp * u;
        alpha = (double)p.retract * (1.0 - (double)p.fade) * (1.0 - 0.5 * u) * decay;
        out[i].x = (float)(head * (0.7 + 0.3 * u));
        out[i].y = (float)sway;
        out[i].width = (float)(0.5 + 3.0 * (1.0 - u));
        out[i].alpha = (float)clamp_range(alpha, 0.0, 1.0);
    }
    return count;
}

/* Afterglow ghosts sample the advance a little in the past, forming a comet trail
 * behind the lance head. They vanish once the contact pulse has settled. */
int nemsis_drive_afterglow(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDriveParticle *out, int count) {
    NemsisDrivePhase p;
    double f, window, u, lag, sample, reach, wave, alpha;
    int k;
    if (!out || count < 1 || count > NEMSIS_DRIVE_AFTERGLOW) return 0;
    if (!distance_valid(distance) || !nemsis_drive_phase(timing, frame, &p)) return 0;
    f = frame_clamp(timing, frame);
    window = smooth_step(timing->travel_start, timing->travel_start + 0.15 * timing->fps, f) *
        (1.0 - smooth_step(timing->impact, timing->impact + 0.3 * timing->fps, f)) *
        (1.0 - (double)p.fade);
    for (k = 0; k < count; ++k) {
        u = (double)(k + 1) / (double)count;
        lag = u * 0.6 * timing->fps;
        sample = clamp_range(f - lag, 0.0, timing->end);
        reach = drive_reach(timing, sample);
        wave = sin(f / timing->fps * 4.0 + (double)k * 0.9);
        alpha = window * (1.0 - u) * 0.45;
        out[k].x = (float)(distance * reach);
        out[k].y = (float)(wave * distance * 0.004);
        out[k].size = (float)(3.0 - 1.8 * u);
        out[k].alpha = (float)clamp_range(alpha, 0.0, 1.0);
    }
    return count;
}

/* Sparks burst forward from the head, then fall under a simple gravity. */
int nemsis_drive_sparks(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDriveParticle *out, int count) {
    NemsisDrivePhase p;
    double f, age, fade_s, seed_a, seed_v, seed_g, seed_life, alive;
    int i;
    if (!out || count < 1 || count > NEMSIS_DRIVE_SPARKS) return 0;
    if (!distance_valid(distance) || !nemsis_drive_phase(timing, frame, &p)) return 0;
    f = frame_clamp(timing, frame);
    for (i = 0; i < count; ++i) {
        seed_a = DRIVE_PI * (hash_unit((uint32_t)i, 101) * 1.2 - 0.6);
        seed_v = distance * (0.25 + 0.5 * hash_unit((uint32_t)i, 103));
        seed_g = distance * (0.8 + 0.6 * hash_unit((uint32_t)i, 107));
        seed_life = 0.45 + 0.55 * hash_unit((uint32_t)i, 109);
        age = (f - timing->impact) / timing->fps;
        if (age < 0.0) age = 0.0;
        fade_s = smooth_step(0.0, seed_life, age);
        alive = f >= timing->impact ? 1.0 : 0.0;
        out[i].x = (float)(distance + cos(seed_a) * seed_v * age);
        out[i].y = (float)(sin(seed_a) * seed_v * age * 0.6 + 0.5 * seed_g * age * age);
        out[i].size = (float)((1.2 + 2.2 * hash_unit((uint32_t)i, 113)) * (1.0 - 0.5 * fade_s));
        out[i].alpha = (float)clamp_range(alive * (1.0 - fade_s) * (1.0 - (double)p.fade), 0.0, 1.0);
    }
    return count;
}

/* Embers leave the contact after impact and follow a quadratic curve back toward
 * the staff, so the return reads as a sweep rather than a straight slide. */
int nemsis_drive_embers(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDriveParticle *out, int count) {
    NemsisDrivePhase p;
    double f, birth, s, seed_w, seed_y, alive, fade_out, inv, c1x, c1y, c2x, c2y, ex, ey;
    int i;
    if (!out || count < 1 || count > NEMSIS_DRIVE_EMBERS) return 0;
    if (!distance_valid(distance) || !nemsis_drive_phase(timing, frame, &p)) return 0;
    f = frame_clamp(timing, frame);
    for (i = 0; i < count; ++i) {
        seed_w = hash_unit((uint32_t)i, 131);
        seed_y = 2.0 * hash_unit((uint32_t)i, 137) - 1.0;
        birth = timing->impact + (timing->return_end - timing->impact) * 0.7 * seed_w;
        s = smooth_step(birth, timing->return_end, f);
        alive = smooth_step(birth, birth + 0.1 * timing->fps, f);
        fade_out = 1.0 - smooth_step(timing->return_end - 0.4 * timing->fps, timing->return_end, f);
        inv = 1.0 - s;
        /* Quadratic Bezier: contact -> arc control -> staff-side landing point. */
        c1x = distance * 0.6;
        c1y = -distance * 0.25 * (0.5 + seed_w);
        c2x = distance * 0.15;
        c2y = seed_y * distance * 0.04;
        ex = inv * inv * distance + 2.0 * inv * s * c1x + s * s * c2x;
        ey = 2.0 * inv * s * c1y + s * s * c2y;
        out[i].x = (float)ex;
        out[i].y = (float)(ey + seed_y * distance * 0.01);
        out[i].size = (float)((0.9 + 1.3 * hash_unit((uint32_t)i, 139)) * (1.0 - 0.4 * s));
        out[i].alpha = (float)clamp_range(alive * fade_out * (1.0 - (double)p.fade) * 0.9, 0.0, 1.0);
    }
    return count;
}

/* Dust puffs trail behind the advancing feet; they drift, sway and widen as they fade. */
int nemsis_drive_dust(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDriveParticle *out, int count) {
    NemsisDrivePhase p;
    double f, birth, age, seed_s, seed_y, alive, fade_out, sway;
    int i;
    if (!out || count < 1 || count > NEMSIS_DRIVE_DUST) return 0;
    if (!distance_valid(distance) || !nemsis_drive_phase(timing, frame, &p)) return 0;
    f = frame_clamp(timing, frame);
    for (i = 0; i < count; ++i) {
        birth = timing->travel_start + (timing->impact - timing->travel_start) * hash_unit((uint32_t)i, 151);
        seed_s = 0.5 + hash_unit((uint32_t)i, 157);
        seed_y = 2.0 * hash_unit((uint32_t)i, 163) - 1.0;
        age = (f - birth) / timing->fps;
        if (age < 0.0) age = 0.0;
        alive = smooth_step(birth, birth + 0.1 * timing->fps, f);
        fade_out = 1.0 - smooth_step(birth + 0.5 * timing->fps, birth + 1.4 * timing->fps, f);
        sway = sin(age * 5.0 + seed_y * 3.0) * distance * 0.006 * age;
        out[i].x = (float)(-age * distance * 0.10 * seed_s);
        out[i].y = (float)(seed_y * distance * 0.02 + age * distance * 0.01 + sway);
        out[i].size = (float)((1.2 + age * 4.0) * (0.7 + 0.6 * hash_unit((uint32_t)i, 167)));
        out[i].alpha = (float)clamp_range(alive * fade_out * (1.0 - (double)p.fade) * 0.55, 0.0, 1.0);
    }
    return count;
}

/* Shared mote placement, so gather arcs attach to exactly the motes that are drawn. */
static void mote_position(const NemsisDriveTiming *t, double f, double distance, uint32_t idx, double *x, double *y) {
    double birth = 0.5 * t->travel_start * hash_unit(idx, 201);
    double s = smooth_step(birth, t->impact, f);
    double seed_r = 0.55 + 0.45 * hash_unit(idx, 203);
    double seed_w = 6.0 + 6.0 * hash_unit(idx, 207);
    double spin = seed_w * (f - birth) / t->fps * (1.0 + 2.0 * s);
    double theta = DRIVE_TAU * hash_unit(idx, 211) + spin;
    double radius = (14.0 + 0.02 * distance) * seed_r * (1.0 - s);
    *x = cos(theta) * radius;
    *y = sin(theta) * radius * 0.6;
}

/* Lightning-like arcs run from a gathering mote into the staff tip. The midpoints
 * re-roll every other frame, which gives a crackle without per-frame allocation. */
int nemsis_drive_arcs(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDrivePoint *out, int arcs, int segments) {
    NemsisDrivePhase p;
    double f, gate, cadence, mx, my, reach_len, t_seg, env, jitter, ax, ay, alpha;
    int a, k;
    if (!out || arcs < 1 || arcs > NEMSIS_DRIVE_ARCS) return 0;
    if (segments < 2 || segments > NEMSIS_DRIVE_ARC_SEGMENTS) return 0;
    if (!distance_valid(distance) || !nemsis_drive_phase(timing, frame, &p)) return 0;
    f = frame_clamp(timing, frame);
    gate = smooth_step(0.2 * timing->fps, 0.8 * timing->fps, f) *
        (1.0 - smooth_step(timing->impact - 0.2 * timing->fps, timing->impact, f)) *
        (1.0 - (double)p.drive) * (1.0 - (double)p.fade);
    cadence = floor(f / 2.0);
    for (a = 0; a < arcs; ++a) {
        mote_position(timing, f, distance, (uint32_t)(a * 3 + 1), &mx, &my);
        reach_len = sqrt(mx * mx + my * my);
        for (k = 0; k < segments; ++k) {
            t_seg = (double)k / (double)(segments - 1);
            env = sin(DRIVE_PI * t_seg);
            jitter = 2.0 * hash_unit((uint32_t)(a * 16 + k), (uint32_t)cadence) - 1.0;
            ax = mx * (1.0 - t_seg);
            ay = my * (1.0 - t_seg) + jitter * env * (0.15 * reach_len + 2.0);
            alpha = gate * env * (0.5 + 0.5 * hash_unit((uint32_t)(a * 16 + k), (uint32_t)cadence + 7U));
            out[a * segments + k].x = (float)ax;
            out[a * segments + k].y = (float)ay;
            out[a * segments + k].width = (float)(0.8 + 0.8 * env);
            out[a * segments + k].alpha = (float)clamp_range(alpha, 0.0, 1.0);
        }
    }
    return arcs * segments;
}

/* Energy beads ride the lance from the staff toward the head. Their spacing
 * compresses as the lance withdraws, so they leave with it. */
int nemsis_drive_beads(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDriveParticle *out, int count) {
    NemsisDrivePhase p;
    double f, t, head, seed, frac, gate, alpha;
    int i;
    if (!out || count < 1 || count > NEMSIS_DRIVE_BEADS) return 0;
    if (!distance_valid(distance) || !nemsis_drive_phase(timing, frame, &p)) return 0;
    f = frame_clamp(timing, frame);
    t = (f - timing->travel_start) / timing->fps;
    if (t < 0.0) t = 0.0;
    head = distance * drive_reach(timing, f) * (1.0 - 0.92 * (double)p.retract);
    gate = (double)p.drive * (1.0 - (double)p.retract) * (1.0 - (double)p.fade);
    for (i = 0; i < count; ++i) {
        seed = hash_unit((uint32_t)i, 251);
        frac = fmod(seed + t * (1.2 + seed), 1.0);
        alpha = gate * sin(DRIVE_PI * frac) * (0.6 + 0.4 * seed);
        out[i].x = (float)(head * frac);
        out[i].y = (float)(sin(DRIVE_TAU * (seed + frac)) * distance * 0.004);
        out[i].size = (float)((1.2 + 1.6 * seed) * (1.0 - 0.4 * frac));
        out[i].alpha = (float)clamp_range(alpha, 0.0, 1.0);
    }
    return count;
}

/* Scorch: a flattened ring burned into the ground at contact. It spreads over a
 * quarter second and fades out during the return. */
int nemsis_drive_scorch(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDrivePoint *out, int count) {
    NemsisDrivePhase p;
    double f, grow, fade, radius, u, theta, wobble, alpha;
    int i;
    if (!out || count < 8 || count > NEMSIS_DRIVE_SCORCH_POINTS) return 0;
    if (!distance_valid(distance) || !nemsis_drive_phase(timing, frame, &p)) return 0;
    f = frame_clamp(timing, frame);
    grow = smooth_step(timing->impact, timing->impact + 0.25 * timing->fps, f);
    fade = 1.0 - smooth_step(timing->impact + 0.6 * timing->fps, timing->return_end, f);
    radius = (16.0 + 0.03 * distance) * grow;
    for (i = 0; i < count; ++i) {
        u = (double)i / (double)count;
        theta = DRIVE_TAU * u;
        wobble = 1.0 + 0.1 * sin(4.0 * theta);
        alpha = grow * fade * (1.0 - (double)p.fade) * 0.5 * (0.6 + 0.4 * sin(2.0 * theta));
        out[i].x = (float)(distance + cos(theta) * radius * wobble);
        out[i].y = (float)(sin(theta) * radius * wobble * 0.35);
        out[i].width = (float)(1.0 + 1.4 * (0.5 + 0.5 * cos(3.0 * theta)));
        out[i].alpha = (float)clamp_range(alpha, 0.0, 1.0);
    }
    return count;
}
