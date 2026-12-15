#ifndef NEMSIS_SOVEREIGN_FAULTBREAKER_H
#define NEMSIS_SOVEREIGN_FAULTBREAKER_H
#ifdef __cplusplus
extern "C" {
#endif
typedef struct { float charge, origin, reach, fissure, impact, debris; } NemsisFaultbreakerPhase;
int nemsis_faultbreaker_sample(double frame, double release, double impact, double end, NemsisFaultbreakerPhase *out);
#ifdef __cplusplus
}
#endif
#endif
