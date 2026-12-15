#ifndef NEMSIS_SOVEREIGN_AETHERFALL_H
#define NEMSIS_SOVEREIGN_AETHERFALL_H
#ifdef __cplusplus
extern "C" {
#endif
typedef struct { float charge, launch, flight, landing, motes; } NemsisAetherfallPhase;
int nemsis_aetherfall_sample(double frame, double launch, double apex, double impact, double end, NemsisAetherfallPhase *out);
#ifdef __cplusplus
}
#endif
#endif
