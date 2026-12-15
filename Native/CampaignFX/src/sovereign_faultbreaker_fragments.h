#ifndef NEMSIS_SOVEREIGN_FAULTBREAKER_FRAGMENTS_H
#define NEMSIS_SOVEREIGN_FAULTBREAKER_FRAGMENTS_H

#ifdef __cplusplus
extern "C" {
#endif

/* Stable snapshot of one local-space fragment. No engine or gameplay state. */
typedef struct {
    float x;
    float y;
    float width;
    float height;
    float rotation;
    float opacity;
    float heat;
    int kind;
} NemsisFaultFragment;

enum {
    NEMSIS_FAULT_WAVE_ROCKS = 18,
    NEMSIS_FAULT_TARGET_SHARDS = 18,
    NEMSIS_FAULT_SOURCE_SHARDS = 10,
    NEMSIS_FAULT_FRAGMENT_COUNT = 46
};

/*
 * Samples a fixed identity at an absolute authored frame. Outputs are local to
 * the source-target axis in visual-height units, not pixels. The caller scales
 * and rotates the output. Return 0 for invalid input/index; otherwise 1.
 */
int nemsis_fault_fragment_sample(
    int index,
    double frame,
    double release,
    double impact,
    double end,
    double distance_in_units,
    NemsisFaultFragment *out
);

#ifdef __cplusplus
}
#endif
#endif
