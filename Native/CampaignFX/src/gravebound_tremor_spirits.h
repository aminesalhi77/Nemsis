#ifndef NEMSIS_GRAVEBOUND_TREMOR_SPIRITS_H
#define NEMSIS_GRAVEBOUND_TREMOR_SPIRITS_H
#ifdef __cplusplus
extern "C" {
#endif
/* A bounded, seekable non-gameplay wisp or mote. Positions use wave units. */
typedef struct {
    float x;
    float y;
    float size;
    float opacity;
    float stretch;
    float rotation;
    float hue;
    int kind;
} NemsisGraveSpirit;
enum {
    NEMSIS_GRAVE_TRAIL_WISPS = 12,
    NEMSIS_GRAVE_CONTACT_WISPS = 8,
    NEMSIS_GRAVE_SPIRIT_MOTES = 16,
    NEMSIS_GRAVE_SPIRIT_COUNT = 36
};
int nemsis_grave_spirit_sample(int index, double frame, double release,
    double impact, double end, double distance, NemsisGraveSpirit *out);
#ifdef __cplusplus
}
#endif
#endif
