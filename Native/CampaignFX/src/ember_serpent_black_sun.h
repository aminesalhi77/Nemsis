#ifndef NEMSIS_EMBER_SERPENT_BLACK_SUN_H
#define NEMSIS_EMBER_SERPENT_BLACK_SUN_H
#ifdef __cplusplus
extern "C" {
#endif
typedef struct { float charge, travel, orb, impact, embers; } NemsisBlackSunPhase;
int nemsis_black_sun_sample(double frame, double release, double impact, double end, NemsisBlackSunPhase *out);
#ifdef __cplusplus
}
#endif
#endif
