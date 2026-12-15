#include "sovereign_faultbreaker_fragments.h"

#include <math.h>
#include <stdint.h>

static double clamp01(double value) {
    return fmax(0.0, fmin(1.0, value));
}

static double ease(double value) {
    value = clamp01(value);
    return value * value * (3.0 - 2.0 * value);
}

/* Index-based hashing keeps frame seeking, skipped frames and replays stable. */
static double random01(uint32_t seed) {
    seed ^= seed >> 16;
    seed *= UINT32_C(0x7feb352d);
    seed ^= seed >> 15;
    seed *= UINT32_C(0x846ca68b);
    seed ^= seed >> 16;
    return (double)seed / 4294967295.0;
}

static double random_channel(int index, uint32_t channel) {
    return random01((uint32_t)(index + 1) * UINT32_C(0x9e3779b9) + channel);
}

static void clear_fragment(NemsisFaultFragment *fragment) {
    fragment->x = 0.0f;
    fragment->y = 0.0f;
    fragment->width = 0.0f;
    fragment->height = 0.0f;
    fragment->rotation = 0.0f;
    fragment->opacity = 0.0f;
    fragment->heat = 0.0f;
    fragment->kind = 0;
}

/* Heavy rock teeth emerge in sequential pairs, then settle and cool. */
static void sample_wave_rock(
    int index,
    double frame,
    double release,
    double impact,
    double end,
    double distance,
    NemsisFaultFragment *out
) {
    int pair = index / 2;
    double side = (index % 2 == 0) ? -1.0 : 1.0;
    double fraction = (pair + 0.55) / 9.0;
    double spawn = release + fraction * (impact - release);
    double age = frame - spawn;
    double size = 0.72 + 0.56 * random_channel(index, 11);
    double rise = ease(age / 2.8);
    double fall = ease((frame - (end - 14.0)) / 14.0);
    double alive = rise * (1.0 - fall);
    double oscillation = sin(age * 0.9 + index) * exp(-fmax(age, 0.0) * 0.24);

    out->x = (float)(distance * fraction + side * (3.0 + random_channel(index, 12) * 7.0));
    out->y = (float)(side * 8.0 - 9.0 * rise + 7.0 * fall);
    out->width = (float)((14.0 + 6.0 * random_channel(index, 13)) * size);
    out->height = (float)((28.0 + 32.0 * random_channel(index, 14)) * size * rise);
    out->rotation = (float)(side * 0.14 + oscillation * 0.09);
    out->opacity = (float)alive;
    out->heat = (float)((1.0 - ease(age / 15.0)) * alive);
    out->kind = 0;
}

/* Ejected splinters use bounded ballistic paths and deterministic rotations. */
static void sample_burst_shard(
    int index,
    int local,
    int count,
    double frame,
    double spawn,
    double distance,
    int target_burst,
    NemsisFaultFragment *out
) {
    double age = frame - spawn;
    double lifetime = 17.0 + random_channel(index, 31) * 13.0;
    double a = clamp01(age / lifetime);
    double rise = ease(age / 1.8);
    double fade = 1.0 - ease((a - 0.62) / 0.38);
    double angle = ((double)local / (double)(count - 1) - 0.5) * 2.2;
    double speed = 3.4 + random_channel(index, 32) * 4.4;
    double drift = sin(angle) * speed * fmax(age, 0.0);
    double lift = (2.6 + random_channel(index, 33) * 3.2) * fmax(age, 0.0);
    double gravity = 0.12 * fmax(age, 0.0) * fmax(age, 0.0);

    out->x = (float)((target_burst ? distance : 0.0) + drift);
    out->y = (float)(-fmax(0.0, lift - gravity));
    out->width = (float)(4.5 + random_channel(index, 34) * 6.5);
    out->height = (float)(11.0 + random_channel(index, 35) * 15.0);
    out->rotation = (float)(angle + age * (random_channel(index, 36) - 0.5) * 0.22);
    out->opacity = (float)(rise * fade);
    out->heat = (float)((1.0 - ease(a * 1.4)) * rise * fade);
    out->kind = target_burst ? 2 : 1;
}

int nemsis_fault_fragment_sample(
    int index,
    double frame,
    double release,
    double impact,
    double end,
    double distance_in_units,
    NemsisFaultFragment *out
) {
    if (!out || index < 0 || index >= NEMSIS_FAULT_FRAGMENT_COUNT ||
        !isfinite(frame) || !isfinite(release) || !isfinite(impact) ||
        !isfinite(end) || !isfinite(distance_in_units) || frame < 0.0 ||
        frame > 100000.0 || release <= 8.0 || impact <= release ||
        end <= impact || end > 100000.0 || distance_in_units <= 0.0 ||
        distance_in_units > 15000.0) {
        return 0;
    }
    clear_fragment(out);
    if (index < NEMSIS_FAULT_WAVE_ROCKS) {
        sample_wave_rock(index, frame, release, impact, end, distance_in_units, out);
    } else if (index < NEMSIS_FAULT_WAVE_ROCKS + NEMSIS_FAULT_TARGET_SHARDS) {
        sample_burst_shard(index, index - NEMSIS_FAULT_WAVE_ROCKS,
            NEMSIS_FAULT_TARGET_SHARDS, frame, impact, distance_in_units, 1, out);
    } else {
        sample_burst_shard(index, index - NEMSIS_FAULT_WAVE_ROCKS - NEMSIS_FAULT_TARGET_SHARDS,
            NEMSIS_FAULT_SOURCE_SHARDS, frame, release, distance_in_units, 0, out);
    }
    return 1;
}
