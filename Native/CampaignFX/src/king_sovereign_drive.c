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

/* Phase envelopes. Gather runs to the advance; drive runs to contact; retract
 * follows contact; ember and fade follow the return to home. */
int nemsis_drive_phase(const NemsisDriveTiming *timing, double frame, NemsisDrivePhase *out) {
    double f, fps, after, gather, drive, contact, flash, retract, ember, fade;
    if (!out || !timing_valid(timing, frame)) return 0;
    fps = timing->fps;
    f = clamp_range(frame, 0.0, timing->end);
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

/* Deforming gold-violet lance from the staff (x=0) to the advancing head. Two
 * travelling waves give it life; it thins and shortens as it withdraws. */
int nemsis_drive_lance(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDrivePoint *out, int count) {
    NemsisDrivePhase p;
    double f, time_s, head, u, env, wave, sway, width, alpha, flow, out_fade;
    int i;
    if (!out || count < 2 || count > NEMSIS_DRIVE_LANCE_POINTS) return 0;
    if (!distance_valid(distance) || !nemsis_drive_phase(timing, frame, &p)) return 0;
    f = clamp_range(frame, 0.0, timing->end);
    time_s = f / timing->fps;
    head = distance * (double)p.drive * (1.0 - 0.92 * (double)p.retract);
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

/* Contact sparks burst forward from the head, then fall under a simple gravity. */
int nemsis_drive_sparks(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDriveParticle *out, int count) {
    NemsisDrivePhase p;
    double f, age, fade_s, seed_a, seed_v, seed_g, seed_life, alive;
    int i;
    if (!out || count < 1 || count > NEMSIS_DRIVE_SPARKS) return 0;
    if (!distance_valid(distance) || !nemsis_drive_phase(timing, frame, &p)) return 0;
    f = clamp_range(frame, 0.0, timing->end);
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

/* Embers are released after contact and drift back along the return path. */
int nemsis_drive_embers(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDriveParticle *out, int count) {
    NemsisDrivePhase p;
    double f, birth, s, seed_w, seed_y, alive, fade_out;
    int i;
    if (!out || count < 1 || count > NEMSIS_DRIVE_EMBERS) return 0;
    if (!distance_valid(distance) || !nemsis_drive_phase(timing, frame, &p)) return 0;
    f = clamp_range(frame, 0.0, timing->end);
    for (i = 0; i < count; ++i) {
        seed_w = hash_unit((uint32_t)i, 131);
        seed_y = 2.0 * hash_unit((uint32_t)i, 137) - 1.0;
        birth = timing->impact + (timing->return_end - timing->impact) * 0.7 * seed_w;
        s = smooth_step(birth, timing->return_end, f);
        alive = smooth_step(birth, birth + 0.1 * timing->fps, f);
        fade_out = 1.0 - smooth_step(timing->return_end - 0.4 * timing->fps, timing->return_end, f);
        out[i].x = (float)(distance * (1.0 - 0.9 * s) + seed_y * distance * 0.02 * (1.0 - s));
        out[i].y = (float)(-sin(DRIVE_PI * s) * distance * 0.05 * (0.5 + seed_w) + seed_y * distance * 0.01);
        out[i].size = (float)(0.9 + 1.3 * hash_unit((uint32_t)i, 139));
        out[i].alpha = (float)clamp_range(alive * fade_out * (1.0 - (double)p.fade) * 0.9, 0.0, 1.0);
    }
    return count;
}

/* Dust puffs trail behind the advancing feet; they drift and widen as they fade. */
int nemsis_drive_dust(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDriveParticle *out, int count) {
    NemsisDrivePhase p;
    double f, birth, age, seed_s, seed_y, alive, fade_out;
    int i;
    if (!out || count < 1 || count > NEMSIS_DRIVE_DUST) return 0;
    if (!distance_valid(distance) || !nemsis_drive_phase(timing, frame, &p)) return 0;
    f = clamp_range(frame, 0.0, timing->end);
    for (i = 0; i < count; ++i) {
        birth = timing->travel_start + (timing->impact - timing->travel_start) * hash_unit((uint32_t)i, 151);
        seed_s = 0.5 + hash_unit((uint32_t)i, 157);
        seed_y = 2.0 * hash_unit((uint32_t)i, 163) - 1.0;
        age = (f - birth) / timing->fps;
        if (age < 0.0) age = 0.0;
        alive = smooth_step(birth, birth + 0.1 * timing->fps, f);
        fade_out = 1.0 - smooth_step(birth + 0.5 * timing->fps, birth + 1.4 * timing->fps, f);
        out[i].x = (float)(-age * distance * 0.10 * seed_s);
        out[i].y = (float)(seed_y * distance * 0.02 + age * distance * 0.01);
        out[i].size = (float)((1.2 + age * 4.0) * (0.7 + 0.6 * hash_unit((uint32_t)i, 167)));
        out[i].alpha = (float)clamp_range(alive * fade_out * (1.0 - (double)p.fade) * 0.55, 0.0, 1.0);
    }
    return count;
}
