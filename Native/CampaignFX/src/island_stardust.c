#include "island_stardust.h"
#include <math.h>
#include <stdint.h>

static double random01(uint32_t n) {
    n ^= n >> 16; n *= UINT32_C(0x7feb352d);
    n ^= n >> 15; n *= UINT32_C(0x846ca68b); n ^= n >> 16;
    return (double)(n & UINT32_C(0x00ffffff)) / 16777215.0;
}
static double fract(double x) { return x - floor(x); }

int nemsis_island_stardust_particle(int index, double seconds, NemsisStardustParticle *out) {
    if (!out || index < 0 || index >= 96 || !isfinite(seconds)) return 0;
    const uint32_t seed = (uint32_t)index * UINT32_C(13) + UINT32_C(97);
    const double depth = random01(seed + 1);
    const double phase = random01(seed + 2) * 6.283185307179586;
    /* Horizontal wrapping is hidden in the offscreen overscan. Oscillation and
       twinkle use continuous time rather than a repeating two-second envelope. */
    const double drift = 0.0012 + depth * 0.0025;
    const double x = fract(random01(seed + 3) + seconds * drift) * 1.20 - 0.10;
    const double y = random01(seed + 4) + sin(seconds * (0.13 + depth * 0.08) + phase) * 0.008;
    const double slow = 0.5 + 0.5 * sin(seconds * (0.42 + random01(seed + 5) * 0.38) + phase);
    const double glint = pow(slow, 5.0);
    out->x = (float)x;
    out->y = (float)y;
    out->depth = (float)depth;
    out->radius = (float)(1.4 + depth * 2.0 + glint * (0.6 + depth));
    out->alpha = (float)((0.16 + depth * 0.22) * (0.52 + 0.48 * slow) + glint * 0.12);
    out->warmth = (float)random01(seed + 6);
    return 1;
}
