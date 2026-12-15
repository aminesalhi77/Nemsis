#ifndef NEMSIS_UMBRA_ABYSSAL_MAW_H
#define NEMSIS_UMBRA_ABYSSAL_MAW_H
#ifdef __cplusplus
extern "C" {
#endif

/* Umbra / attack_umbra (Abyssal Maw, PL9) presentation samplers.
 * Cosmetic only: no contact, damage, movement or save data is produced here.
 *
 * Coordinate spaces, chosen so GDScript only places a few nodes per frame:
 *   mouth space   - origin at the torso socket, +x along the attack toward the target, +y
 *                   lateral. Distance is in the caller's unit (pixels/unit). Used by the
 *                   charge, the motes, the surge strands, the jaws, the maw motes and the
 *                   charge and head lights. The wrapper moves this origin to the socket
 *                   and rotates it each frame.
 *   feet space    - origin at the attacker's feet. Used by the release floor rings only.
 *   contact space - origin at the target. Used by the impact arcs and rays only. These are
 *                   radial, so this space is not rotated.
 *
 * Timing is in authored frames: the charge gathers until release, the surge travels from
 * release to contact (impact), and the surge holds until sustain_end and then fades over
 * 0.18 s. The floor fades over 0.8 s after release, and the impact fades over 0.85 s after
 * contact. Every sampler is a pure function of the frame, so replaying or scrubbing the
 * attack always gives the same output. */

enum {
    NEMSIS_UMBRA_CHARGE_ARCS = 3,
    NEMSIS_UMBRA_CHARGE_POINTS = 24,
    NEMSIS_UMBRA_MOTES = 12,
    NEMSIS_UMBRA_FLOOR_RINGS = 3,
    NEMSIS_UMBRA_RING_POINTS = 33,
    NEMSIS_UMBRA_SURGE_STRANDS = 2,
    NEMSIS_UMBRA_SURGE_POINTS = 25,
    NEMSIS_UMBRA_JAWS = 2,
    NEMSIS_UMBRA_JAW_POINTS = 13,
    NEMSIS_UMBRA_MAW_MOTES = 14,
    NEMSIS_UMBRA_IMPACT_ARCS = 3,
    NEMSIS_UMBRA_IMPACT_POINTS = 24,
    NEMSIS_UMBRA_RAYS = 18,
    NEMSIS_UMBRA_LIGHTS = 3
};

typedef struct {
    double fps;
    double release;     /* frame the surge is released and the floor opens (>= 1) */
    double impact;      /* contact frame (> release) */
    double sustain_end; /* frame the surge stops holding (>= impact) */
    double end;         /* final authored frame (> impact) */
} NemsisUmbraTiming;

/* Point layout: x, y, width, alpha. */
typedef struct { float x, y, width, alpha; } NemsisUmbraPoint;
/* Shard layout: x, y, angle, length, alpha. Angle is in radians. */
typedef struct { float x, y, angle, length, alpha; } NemsisUmbraShard;
/* Particle layout: x, y, alpha, size, hue (hue in 0..1). */
typedef struct { float x, y, alpha, size, hue; } NemsisUmbraParticle;
/* Light layout: x, y, strength, diameter, hue. */
typedef struct { float x, y, strength, diameter, hue; } NemsisUmbraLight;

/* Every sampler returns 1 on success and 0 for invalid timing, distance, frame, pointer or
 * count. A count must be at least 1 (2 for a polyline, 3 for a ring). */
int nemsis_umbra_charge(const NemsisUmbraTiming *t, double frame, double distance,
    NemsisUmbraPoint *out, int arcs, int points);
int nemsis_umbra_motes(const NemsisUmbraTiming *t, double frame, double distance,
    NemsisUmbraShard *out, int count);
int nemsis_umbra_floor(const NemsisUmbraTiming *t, double frame, double distance,
    NemsisUmbraPoint *out, int rings, int points);
int nemsis_umbra_surge(const NemsisUmbraTiming *t, double frame, double distance,
    NemsisUmbraPoint *out, int strands, int points);
int nemsis_umbra_jaws(const NemsisUmbraTiming *t, double frame, double distance,
    NemsisUmbraPoint *out, int jaws, int points);
int nemsis_umbra_maw_motes(const NemsisUmbraTiming *t, double frame, double distance,
    NemsisUmbraParticle *out, int count);
int nemsis_umbra_impact_arcs(const NemsisUmbraTiming *t, double frame, double distance,
    NemsisUmbraPoint *out, int arcs, int points);
int nemsis_umbra_rays(const NemsisUmbraTiming *t, double frame, double distance,
    NemsisUmbraParticle *out, int count);
int nemsis_umbra_lights(const NemsisUmbraTiming *t, double frame, double distance,
    NemsisUmbraLight *out, int count);

#ifdef __cplusplus
}
#endif

#endif
