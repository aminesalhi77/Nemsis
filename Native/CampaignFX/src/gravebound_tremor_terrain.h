#ifndef NEMSIS_GRAVEBOUND_TREMOR_TERRAIN_H
#define NEMSIS_GRAVEBOUND_TREMOR_TERRAIN_H
#ifdef __cplusplus
extern "C" {
#endif
/* Local to the ground-wave axis, in visual-height units. */
typedef struct {
    float x, y, width, height, rotation, opacity, glow;
    int kind;
} NemsisGraveTremorObject;
enum {
    NEMSIS_GRAVE_MARKERS = 12,
    NEMSIS_GRAVE_CHIPS = 24,
    NEMSIS_GRAVE_TERRAIN_COUNT = NEMSIS_GRAVE_MARKERS + NEMSIS_GRAVE_CHIPS
};
int nemsis_grave_terrain_sample(int index, double frame, double release,
    double impact, double end, double distance, NemsisGraveTremorObject *out);
#ifdef __cplusplus
}
#endif
#endif
