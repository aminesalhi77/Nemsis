#ifndef NEMSIS_PYRO_CINDER_CAST_H
#define NEMSIS_PYRO_CINDER_CAST_H
#ifdef __cplusplus
extern "C" {
#endif

/* Pyro / attack_pyro (Cinder Cast, PL6) presentation samplers.
 * Cosmetic only: no contact, damage, movement or save data is produced here.
 *
 * Coordinate spaces, chosen so GDScript only rotates one node per space:
 *   bolt space    - origin at the orb socket, +x along the cinder bolt toward the target,
 *                   +y lateral. Distance is in the caller's unit (pixels/unit). Used by the
 *                   charge, motes, bolt, wisps, embers, smoke, launch and bolt lights.
 *                   The wrapper rotates this space toward the target.
 *   floor space   - origin under the Pyro's feet, unrotated. Used by the floor rings.
 *   contact space - origin at the target contact point, unrotated. Used by the impact
 *                   rings, the scorch mark and the falling sparks. "Up" is -y there.
 *
 * Timing is in authored frames. The bolt head moves at constant speed from release to
 * impact. Every sampler is a pure function of the frame, so replaying or scrubbing the
 * attack always gives the same output. */

enum {
    NEMSIS_PYRO_CHARGE_RINGS = 3,
    NEMSIS_PYRO_CHARGE_POINTS = 20,
    NEMSIS_PYRO_MOTES = 10,
    NEMSIS_PYRO_BOLT_COLUMNS = 25,
    NEMSIS_PYRO_WISPS = 12,
    NEMSIS_PYRO_EMBERS = 20,
    NEMSIS_PYRO_SMOKE = 12,
    NEMSIS_PYRO_LAUNCH = 14,
    NEMSIS_PYRO_FLOOR_RINGS = 3,
    NEMSIS_PYRO_FLOOR_POINTS = 33,
    NEMSIS_PYRO_IMPACT_RINGS = 2,
    NEMSIS_PYRO_IMPACT_POINTS = 32,
    NEMSIS_PYRO_SCORCH_POINTS = 28,
    NEMSIS_PYRO_SPARKS = 18,
    NEMSIS_PYRO_LIGHTS = 3
};

typedef struct {
    double fps;
    double release; /* frame the bolt leaves the orb (>= 1) */
    double impact;  /* single contact frame (> release) */
    double end;     /* final authored frame (> impact) */
} NemsisPyroTiming;

/* Point layout: x, y, width, alpha. */
typedef struct { float x, y, width, alpha; } NemsisPyroPoint;
/* Shard layout: x, y, angle, length, alpha. Angle is in radians. */
typedef struct { float x, y, angle, length, alpha; } NemsisPyroShard;
/* Particle layout: x, y, alpha, size, hue (hue in 0..1). */
typedef struct { float x, y, alpha, size, hue; } NemsisPyroParticle;
/* Light layout: x, y, strength, diameter, hue. */
typedef struct { float x, y, strength, diameter, hue; } NemsisPyroLight;

/* Every sampler returns 1 on success and 0 for invalid timing, distance, frame,
 * pointer or count. A count must be at least 1 (2 for a polyline). */
int nemsis_pyro_charge(const NemsisPyroTiming *t, double frame, double distance,
    NemsisPyroPoint *out, int rings, int points);
int nemsis_pyro_motes(const NemsisPyroTiming *t, double frame, double distance,
    NemsisPyroParticle *out, int count);
int nemsis_pyro_bolt(const NemsisPyroTiming *t, double frame, double distance,
    NemsisPyroPoint *out, int columns);
int nemsis_pyro_wisps(const NemsisPyroTiming *t, double frame, double distance,
    NemsisPyroParticle *out, int count);
int nemsis_pyro_embers(const NemsisPyroTiming *t, double frame, double distance,
    NemsisPyroParticle *out, int count);
int nemsis_pyro_smoke(const NemsisPyroTiming *t, double frame, double distance,
    NemsisPyroParticle *out, int count);
int nemsis_pyro_launch(const NemsisPyroTiming *t, double frame, double distance,
    NemsisPyroShard *out, int count);
int nemsis_pyro_floor(const NemsisPyroTiming *t, double frame, double distance,
    NemsisPyroPoint *out, int rings, int points);
int nemsis_pyro_rings(const NemsisPyroTiming *t, double frame, double distance,
    NemsisPyroPoint *out, int rings, int points);
int nemsis_pyro_scorch(const NemsisPyroTiming *t, double frame, double distance,
    NemsisPyroPoint *out, int points);
int nemsis_pyro_sparks(const NemsisPyroTiming *t, double frame, double distance,
    NemsisPyroShard *out, int count);
int nemsis_pyro_lights(const NemsisPyroTiming *t, double frame, double distance,
    NemsisPyroLight *out, int count);

#ifdef __cplusplus
}
#endif

#endif
