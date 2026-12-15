#ifndef NEMSIS_SOVEREIGN_VOIDFLAME_H
#define NEMSIS_SOVEREIGN_VOIDFLAME_H
#ifdef __cplusplus
extern "C" {
#endif
/* Presentation phases only; inputs are authored animation frames. */
typedef struct NemsisVoidflamePhase {
    float charge, reach, stream, contact, embers;
} NemsisVoidflamePhase;
int nemsis_voidflame_sample(double frame, double release, double impact,
                            double sustain_end, NemsisVoidflamePhase *out);
#ifdef __cplusplus
}
#endif
#endif
