#ifndef NEMSIS_EMBER_SERPENT_BREATH_H
#define NEMSIS_EMBER_SERPENT_BREATH_H
#ifdef __cplusplus
extern "C" {
#endif
typedef struct { float pressure, reach, flame, contact, sparks; } NemsisSerpentBreathPhase;
int nemsis_serpent_breath_sample(double frame, double release, double impact, double sustain, NemsisSerpentBreathPhase *out);
#ifdef __cplusplus
}
#endif
#endif
