#ifndef NEMSIS_SOVEREIGN_FAULTBREAKER_PROFILES_H
#define NEMSIS_SOVEREIGN_FAULTBREAKER_PROFILES_H
#ifdef __cplusplus
extern "C" {
#endif
/* Six dimensionless, bounded parameters for the visible rock silhouette. */
typedef struct {
    float tip_lean;
    float left_shoulder;
    float right_shoulder;
    float facet_x;
    float facet_y;
    float facet_light;
} NemsisFaultProfile;
enum { NEMSIS_FAULT_PROFILE_COUNT = 256 };
int nemsis_fault_profile_get(int profile_index, NemsisFaultProfile *out);
int nemsis_fault_profile_for_fragment(int fragment_index, double distance, NemsisFaultProfile *out);
#ifdef __cplusplus
}
#endif
#endif
