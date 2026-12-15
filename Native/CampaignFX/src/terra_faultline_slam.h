#ifndef NEMSIS_TERRA_FAULTLINE_SLAM_H
#define NEMSIS_TERRA_FAULTLINE_SLAM_H
#ifdef __cplusplus
extern "C" {
#endif

/* Terra / attack_terra (Faultline Slam, PL4) presentation samplers.
 * Cosmetic only: no contact, damage, movement or save data is produced here.
 *
 * Coordinate space, chosen so GDScript only mirrors one node:
 *   wave space - origin at the Terra's home point on the ground, +x toward the
 *                target along the ground, +y lateral (down the screen). "Up" is
 *                always -y, so the wrapper flips x for left-facing attacks and
 *                never rotates. Distance is in the caller's unit (pixels/unit).
 *
 * Timing is in authored frames. The ground wave moves at constant speed from
 * release to impact. Every sampler is a pure function of the frame, so replay
 * and scrubbing are deterministic. */

enum {
    NEMSIS_TERRA_FISSURE_LINES = 6,
    NEMSIS_TERRA_FISSURE_POINTS = 14,
    NEMSIS_TERRA_RIDGE_POINTS = 16,
    NEMSIS_TERRA_CHUNKS = 12,
    NEMSIS_TERRA_TEETH = 14,
    NEMSIS_TERRA_DUST = 24,
    NEMSIS_TERRA_SHOCK_RINGS = 2,
    NEMSIS_TERRA_SHOCK_POINTS = 32,
    NEMSIS_TERRA_LIGHTS = 3
};

typedef struct {
    double fps;
    double release; /* frame the wave leaves the Terra (>= 1) */
    double impact;  /* single contact frame (> release) */
    double end;     /* final authored frame (> impact) */
} NemsisTerraTiming;

/* Point layout: x, y, width, alpha. */
typedef struct { float x, y, width, alpha; } NemsisTerraPoint;
/* Shard layout: x, y, angle, length, alpha. Angle is in radians. */
typedef struct { float x, y, angle, length, alpha; } NemsisTerraShard;
/* Particle layout: x, y, alpha, size, hue (hue in 0..1). */
typedef struct { float x, y, alpha, size, hue; } NemsisTerraParticle;
/* Light layout: x, y, strength, diameter, hue. */
typedef struct { float x, y, strength, diameter, hue; } NemsisTerraLight;

/* Every sampler returns 1 on success and 0 for invalid timing, distance, frame,
 * pointer or count. A count must be at least 1. */
int nemsis_terra_fissures(const NemsisTerraTiming *t, double frame, double distance,
    NemsisTerraPoint *out, int lines, int points);
int nemsis_terra_ridge(const NemsisTerraTiming *t, double frame, double distance,
    NemsisTerraPoint *out, int points);
int nemsis_terra_chunks(const NemsisTerraTiming *t, double frame, double distance,
    NemsisTerraShard *out, int count);
int nemsis_terra_teeth(const NemsisTerraTiming *t, double frame, double distance,
    NemsisTerraShard *out, int count);
int nemsis_terra_dust(const NemsisTerraTiming *t, double frame, double distance,
    NemsisTerraParticle *out, int count);
int nemsis_terra_shock(const NemsisTerraTiming *t, double frame, double distance,
    NemsisTerraPoint *out, int rings, int points);
int nemsis_terra_lights(const NemsisTerraTiming *t, double frame, double distance,
    NemsisTerraLight *out, int count);

#ifdef __cplusplus
}
#endif

#endif
