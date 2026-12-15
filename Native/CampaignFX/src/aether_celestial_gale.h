#ifndef NEMSIS_AETHER_CELESTIAL_GALE_H
#define NEMSIS_AETHER_CELESTIAL_GALE_H
#ifdef __cplusplus
extern "C" {
#endif

/* Aether / attack_aether (Celestial Gale, PL7) presentation samplers.
 * Cosmetic only: no contact, damage, movement or save data is produced here.
 *
 * Coordinate spaces, chosen so GDScript only rotates one node per space:
 *   gale space    - origin at the torso socket, +x along the gale toward the target,
 *                   +y lateral. Distance is in the caller's unit (pixels/unit). Used by the
 *                   charge, motes, ribbons, stars, flares, launch and the gale lights.
 *                   The wrapper rotates this space toward the target.
 *   floor space   - origin under the Aether's feet, unrotated. Used by the floor halo.
 *   contact space - origin at the target contact point, unrotated. Used by the impact arcs
 *                   and the contact burst. "Up" is -y there.
 *
 * Timing is in authored frames. The gale head moves at constant speed from release to
 * impact. Every sampler is a pure function of the frame, so replaying or scrubbing the
 * attack always gives the same output. */

enum {
    NEMSIS_AETHER_CHARGE_ARCS = 3,
    NEMSIS_AETHER_CHARGE_POINTS = 24,
    NEMSIS_AETHER_MOTES = 12,
    NEMSIS_AETHER_RIBBONS = 3,
    NEMSIS_AETHER_RIBBON_POINTS = 25,
    NEMSIS_AETHER_STARS = 14,
    NEMSIS_AETHER_FLARES = 18,
    NEMSIS_AETHER_LAUNCH = 12,
    NEMSIS_AETHER_FLOOR_RINGS = 3,
    NEMSIS_AETHER_FLOOR_POINTS = 33,
    NEMSIS_AETHER_IMPACT_ARCS = 3,
    NEMSIS_AETHER_IMPACT_POINTS = 32,
    NEMSIS_AETHER_BURST = 20,
    NEMSIS_AETHER_LIGHTS = 3
};

typedef struct {
    double fps;
    double release; /* frame the gale leaves the torso (>= 1) */
    double impact;  /* single contact frame (> release) */
    double end;     /* final authored frame (> impact) */
} NemsisAetherTiming;

/* Point layout: x, y, width, alpha. */
typedef struct { float x, y, width, alpha; } NemsisAetherPoint;
/* Shard layout: x, y, angle, length, alpha. Angle is in radians. */
typedef struct { float x, y, angle, length, alpha; } NemsisAetherShard;
/* Particle layout: x, y, alpha, size, hue (hue in 0..1). */
typedef struct { float x, y, alpha, size, hue; } NemsisAetherParticle;
/* Light layout: x, y, strength, diameter, hue. */
typedef struct { float x, y, strength, diameter, hue; } NemsisAetherLight;

/* Every sampler returns 1 on success and 0 for invalid timing, distance, frame,
 * pointer or count. A count must be at least 1 (2 for a polyline, 3 for a ribbon). */
int nemsis_aether_charge(const NemsisAetherTiming *t, double frame, double distance,
    NemsisAetherPoint *out, int arcs, int points);
int nemsis_aether_motes(const NemsisAetherTiming *t, double frame, double distance,
    NemsisAetherParticle *out, int count);
int nemsis_aether_ribbons(const NemsisAetherTiming *t, double frame, double distance,
    NemsisAetherPoint *out, int ribbons, int points);
int nemsis_aether_stars(const NemsisAetherTiming *t, double frame, double distance,
    NemsisAetherParticle *out, int count);
int nemsis_aether_flares(const NemsisAetherTiming *t, double frame, double distance,
    NemsisAetherParticle *out, int count);
int nemsis_aether_launch(const NemsisAetherTiming *t, double frame, double distance,
    NemsisAetherShard *out, int count);
int nemsis_aether_floor(const NemsisAetherTiming *t, double frame, double distance,
    NemsisAetherPoint *out, int rings, int points);
int nemsis_aether_arcs(const NemsisAetherTiming *t, double frame, double distance,
    NemsisAetherPoint *out, int arcs, int points);
int nemsis_aether_burst(const NemsisAetherTiming *t, double frame, double distance,
    NemsisAetherParticle *out, int count);
int nemsis_aether_lights(const NemsisAetherTiming *t, double frame, double distance,
    NemsisAetherLight *out, int count);

#ifdef __cplusplus
}
#endif

#endif
