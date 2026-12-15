#ifndef NEMSIS_DIVER_HADAL_GRASP_H
#define NEMSIS_DIVER_HADAL_GRASP_H
#ifdef __cplusplus
extern "C" {
#endif
typedef struct { float charge, reach, tendrils, contact, motes; } NemsisDiverHadalPhase;
int nemsis_diver_hadal_sample(double frame, double release, double impact, double sustain, NemsisDiverHadalPhase *out);
#ifdef __cplusplus
}
#endif
#endif
