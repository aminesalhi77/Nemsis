#include "sovereign_cleave.h"
#include <math.h>
#include <stdint.h>

static double clamp01(double x) { return fmax(0.0, fmin(1.0, x)); }
static double smooth(double x) { x = clamp01(x); return x*x*(3.0-2.0*x); }
static double seed(int i, int salt) {
    uint32_t x = (uint32_t)(i + 1) * UINT32_C(747796405) + (uint32_t)salt * UINT32_C(2891336453);
    x = ((x >> ((x >> 28) + 4)) ^ x) * UINT32_C(277803737);
    x = (x >> 22) ^ x;
    return (double)(x & UINT32_C(0xffffff)) / 16777215.0;
}
int nemsis_cleave_phase(double age, NemsisCleavePhase *out) {
    if (!out || !isfinite(age) || fabs(age) > 10000.0) return 0;
    out->charge = (float)(smooth((age + 0.72) / 0.30) * (1.0 - smooth((age + 0.16) / 0.20)));
    out->sweep = (float)smooth((age + 0.23) / 0.35);
    out->sweep_opacity = (float)(smooth((age + 0.25) / 0.08) * (1.0 - smooth((age - 0.13) / 0.31)));
    out->impact = (float)(age >= 0 ? (1.0 - smooth(age / 0.17)) : 0);
    out->fracture = (float)(age >= 0 ? smooth(age / 0.09) * (1.0 - smooth((age - 0.25) / 0.42)) : 0);
    out->shards = (float)(age >= 0 ? (1.0 - smooth((age - 0.29) / 0.54)) : 0);
    return 1;
}
int nemsis_cleave_shard(int index, double age, NemsisCleaveShard *out) {
    if (!out || index < 0 || index >= 36 || !isfinite(age) || age < 0 || age > 0.85) return 0;
    NemsisCleavePhase phase;
    if (!nemsis_cleave_phase(age, &phase)) return 0;
    const double angle = seed(index, 1) * 6.283185307179586;
    const double speed = 50.0 + seed(index, 2) * 115.0;
    const double travel = (1.0 - exp(-age * 3.0)) * speed;
    out->x = (float)(cos(angle) * travel);
    out->y = (float)(sin(angle) * travel * 0.7 + age*age*28.0);
    out->angle = (float)(angle + age * (2.5 + seed(index, 3) * 6.0));
    out->length = (float)(4.0 + seed(index, 4) * 12.0);
    out->width = (float)(1.5 + seed(index, 5) * 4.0);
    out->alpha = phase.shards * (float)(0.4 + seed(index, 6)*0.5);
    out->color = (float)seed(index, 7);
    return 1;
}
