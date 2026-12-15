#ifndef NEMSIS_GRAVEBOUND_TREMOR_H
#define NEMSIS_GRAVEBOUND_TREMOR_H
#ifdef __cplusplus
extern "C" {
#endif
typedef struct { float gathering, reach, wave, contact, dust; } NemsisGraveTremorPhase;
int nemsis_grave_tremor_sample(double frame, double release, double impact, double end, NemsisGraveTremorPhase *out);
#ifdef __cplusplus
}
#endif
#endif
