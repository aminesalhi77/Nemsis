#ifndef NEMSIS_GRAVEBOUND_GRASP_H
#define NEMSIS_GRAVEBOUND_GRASP_H
#ifdef __cplusplus
extern "C" {
#endif

enum { NEMSIS_GRASP_FINGERS = 5, NEMSIS_GRASP_JOINTS = 6 };
typedef struct { float charge, reach, body, contact, curl, fade; } NemsisGraveGraspPhase;
typedef struct { float x, y, width, opacity; } NemsisGraveGraspJoint;

/* Presentation-only samples; frame is the authored animation frame. */
int nemsis_grave_grasp_phase(double frame, double release, double impact,
    double sustain, double end, NemsisGraveGraspPhase *out);
int nemsis_grave_grasp_joint(int finger, int joint, double frame, double release,
    double impact, double sustain, double end, double distance, NemsisGraveGraspJoint *out);
#ifdef __cplusplus
}
#endif
#endif
