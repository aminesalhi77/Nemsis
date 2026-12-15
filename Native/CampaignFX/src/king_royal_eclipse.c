#include "king_royal_eclipse.h"
#include <math.h>
#include <stdint.h>

#define KING_TAU 6.283185307179586
#define KING_PI 3.141592653589793
#define KING_MAX_DISTANCE 5000.0
#define KING_MIN_DISTANCE 1.0

/* Helpers: all pure functions of their inputs, no allocation, no globals. */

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

/* Deterministic per-particle random in [0,1]; the same seed always gives the
 * same debris, so scrubbing the attack never shuffles the fragments. */
static double hash_unit(uint32_t index, uint32_t salt) {
    return (double)hash_u32(index * 2654435761U + salt * 40503U + 12345U) / 4294967295.0;
}

static int timing_valid(double frame, double fps, double release, double impact,
    double sustain, double end) {
    return isfinite(frame) && isfinite(fps) && fps > 0.0 &&
        isfinite(release) && isfinite(impact) && isfinite(sustain) && isfinite(end) &&
        release > 0.0 && impact > release && sustain >= impact && end > sustain;
}

static int distance_valid(double distance) {
    return isfinite(distance) && distance >= KING_MIN_DISTANCE && distance <= KING_MAX_DISTANCE;
}

/* Phase envelope. Release is the staff flare, impact the single contact frame,
 * sustain the end of the held stream, and end the final authored frame. */
int nemsis_king_phase(double frame, double fps, double release, double impact,
    double sustain, double end, NemsisKingPhase *out) {
    double f, seconds, after, reach, seal_open, seal_close, contact, body, pulse, hold;
    if (!out || !timing_valid(frame, fps, release, impact, sustain, end)) return 0;
    f = clamp_range(frame, 0.0, end);
    seconds = f / fps;
    after = f >= impact ? 1.0 : 0.0;
    reach = smooth_step(release, impact, f);
    seal_open = smooth_step(release, release + 0.5 * fps, f);
    seal_close = smooth_step(impact + 0.5 * fps, impact + 1.1 * fps, f);
    contact = after * (1.0 - smooth_step(impact, impact + 0.3 * fps, f));
    hold = 1.0 - smooth_step(sustain, sustain + 0.85 * fps, f);
    body = reach * hold;
    pulse = after * (0.5 + 0.5 * sin(KING_TAU * 2.0 * seconds)) * hold;
    out->charge = (float)smooth_step(0.0, release, f);
    out->seal = (float)(seal_open * (1.0 - seal_close));
    out->reach = (float)reach;
    out->contact = (float)contact;
    out->body = (float)body;
    out->fade = (float)smooth_step(sustain, end, f);
    out->pulse = (float)pulse;
    return 1;
}

/* Curved, self-deforming stream from the staff (x=0) toward the torso (x=distance).
 * Lateral waves grow with distance from the staff and pin to zero at the source. */
int nemsis_king_stream(double frame, double fps, double release, double impact,
    double sustain, double end, double distance, NemsisKingPoint *out, int count) {
    NemsisKingPhase p;
    double f, t, span, u, env, wave, sway, curl, flow, width, alpha;
    int i;
    if (!out || count < 2 || count > NEMSIS_KING_MAX_STREAM) return 0;
    if (!distance_valid(distance)) return 0;
    if (!nemsis_king_phase(frame, fps, release, impact, sustain, end, &p)) return 0;
    f = clamp_range(frame, 0.0, end);
    t = f / fps;
    span = distance * (double)p.reach;
    for (i = 0; i < count; ++i) {
        u = (double)i / (double)(count - 1);
        env = sin(KING_PI * u);
        if (env < 0.0) env = 0.0;
        wave = 0.62 * sin(KING_TAU * 1.4 * u - 6.0 * t)
             + 0.26 * sin(KING_TAU * 3.1 * u + 3.3 * t)
             + 0.14 * cos(KING_TAU * 0.7 * u - 2.1 * t);
        sway = wave * distance * 0.055 * u * (double)p.body;
        curl = distance * 0.05 * smooth_step(0.75, 1.0, u) * sin(4.0 * t - KING_PI * 0.5) * (double)p.body;
        flow = 0.55 + 0.45 * sin(KING_TAU * 2.0 * u - 9.0 * t);
        width = (0.9 + 7.0 * env) * (double)p.body + 0.6 * (double)p.contact * env;
        alpha = (double)p.body * (0.25 + 0.75 * sqrt(env)) * flow * (1.0 - (double)p.fade);
        alpha += (double)p.contact * smooth_step(0.85, 1.0, u) * 0.5;
        out[i].x = (float)(u * span);
        out[i].y = (float)(sway + curl);
        out[i].width = (float)(width < 0.0 ? 0.0 : width);
        out[i].alpha = (float)clamp_range(alpha, 0.0, 1.0);
    }
    return count;
}

/* Cracked shards ride the advancing stream front, then scatter from the torso
 * at contact and fade within about a second and a half. */
int nemsis_king_shards(double frame, double fps, double release, double impact,
    double sustain, double end, double distance, NemsisKingShard *out, int count) {
    NemsisKingPhase p;
    double f, t, birth, s, x, y, seed_y, seed_a, seed_s, scatter, alive, fade_out;
    int i;
    if (!out || count < 1 || count > NEMSIS_KING_MAX_SHARDS) return 0;
    if (!distance_valid(distance)) return 0;
    if (!nemsis_king_phase(frame, fps, release, impact, sustain, end, &p)) return 0;
    f = clamp_range(frame, 0.0, end);
    t = f / fps;
    for (i = 0; i < count; ++i) {
        seed_s = 0.55 + 0.9 * hash_unit((uint32_t)i, 53);
        seed_y = 2.0 * hash_unit((uint32_t)i, 23) - 1.0;
        seed_a = KING_TAU * hash_unit((uint32_t)i, 37);
        birth = release + 0.85 * (impact - release) * hash_unit((uint32_t)i, 11);
        s = smooth_step(birth, impact, f);
        x = distance * 0.92 * s;
        y = seed_y * distance * 0.06 * (1.0 - 0.3 * s);
        scatter = distance * 0.2 * smooth_step(impact, impact + 0.9 * fps, f);
        x += cos(seed_a) * scatter;
        y += sin(seed_a) * scatter * 0.8;
        alive = smooth_step(birth, birth + 0.15 * fps, f);
        fade_out = 1.0 - smooth_step(impact + 0.3 * fps, impact + 1.5 * fps, f);
        out[i].x = (float)x;
        out[i].y = (float)y;
        out[i].angle = (float)(seed_a * 0.5 + t * (2.0 + 4.0 * seed_s));
        out[i].size = (float)(seed_s * (2.2 + 2.6 * s) * (1.0 + 0.5 * (double)p.contact));
        out[i].alpha = (float)clamp_range(alive * fade_out * (1.0 - (double)p.fade) * (0.55 + 0.45 * s), 0.0, 1.0);
    }
    return count;
}

/* Motes are in three bands: they orbit the staff while charging, travel along
 * the stream, then float away from the torso. Each band fades to zero at its
 * boundary so the change of band never shows as a jump. */
int nemsis_king_motes(double frame, double fps, double release, double impact,
    double sustain, double end, double distance, NemsisKingMote *out, int count) {
    NemsisKingPhase p;
    double f, t, seed_a, seed_r, seed_s, seed_b, orbit, ang, q, rise, alpha, hold;
    int i;
    if (!out || count < 1 || count > NEMSIS_KING_MAX_MOTES) return 0;
    if (!distance_valid(distance)) return 0;
    if (!nemsis_king_phase(frame, fps, release, impact, sustain, end, &p)) return 0;
    f = clamp_range(frame, 0.0, end);
    t = f / fps;
    hold = 1.0 - (double)p.fade;
    for (i = 0; i < count; ++i) {
        seed_a = KING_TAU * hash_unit((uint32_t)i, 61);
        seed_r = hash_unit((uint32_t)i, 67);
        seed_s = hash_unit((uint32_t)i, 71);
        seed_b = hash_unit((uint32_t)i, 73);
        out[i].size = (float)(0.7 + 1.4 * seed_b);
        if (f < release) {
            /* Charge: inward spiral that tightens as the staff flare nears. */
            orbit = distance * (0.10 + 0.09 * seed_r) * (1.0 - 0.85 * smooth_step(0.0, release, f));
            ang = seed_a + t * (4.0 + 4.0 * seed_s);
            out[i].x = (float)(cos(ang) * orbit);
            out[i].y = (float)(sin(ang) * orbit * 0.55);
            alpha = (1.0 - smooth_step(release - 0.25 * fps, release, f)) * smooth_step(0.0, 0.3 * fps, f);
        } else if (f < impact) {
            /* Travel: motes ride the stream toward the front. */
            q = 0.9 * (double)p.reach * (0.4 + 0.6 * seed_s);
            out[i].x = (float)(q * distance);
            out[i].y = (float)(sin(seed_a + 5.0 * t) * distance * 0.05 * seed_r);
            alpha = smooth_step(release, release + 0.25 * fps, f) *
                (1.0 - smooth_step(impact - 0.25 * fps, impact, f));
        } else {
            /* Float: rise from the torso after contact and dissolve by the end. */
            rise = clamp_range((f - impact) / fps, 0.0, 10.0);
            out[i].x = (float)(distance * (0.9 + 0.12 * seed_r) + cos(seed_a) * distance * 0.04 * rise);
            out[i].y = (float)(-rise * distance * 0.09 * (0.5 + seed_s));
            alpha = smooth_step(impact, impact + 0.3 * fps, f) * (1.0 - smooth_step(sustain, end, f));
        }
        out[i].alpha = (float)clamp_range(alpha * hold * 0.9, 0.0, 1.0);
    }
    return count;
}
