#ifndef NEMSIS_SOVEREIGN_CLEAVE_H
#define NEMSIS_SOVEREIGN_CLEAVE_H
#ifdef __cplusplus
extern "C" {
#endif

typedef struct NemsisCleavePhase {
    float charge, sweep, sweep_opacity, impact, fracture, shards;
} NemsisCleavePhase;
typedef struct NemsisCleaveShard {
    float x, y, angle, length, width, alpha, color;
} NemsisCleaveShard;
/* age is seconds relative to the authored contact, deterministic and bounded. */
int nemsis_cleave_phase(double age, NemsisCleavePhase *out);
int nemsis_cleave_shard(int index, double age, NemsisCleaveShard *out);
#ifdef __cplusplus
}
#endif
#endif
