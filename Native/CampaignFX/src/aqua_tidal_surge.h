#ifndef NEMSIS_AQUA_TIDAL_SURGE_H
#define NEMSIS_AQUA_TIDAL_SURGE_H
#ifdef __cplusplus
extern "C" {
#endif

/* Aqua / attack_aqua (Tidal Surge, PL5) presentation samplers.
 * Cosmetic only: no contact, damage, movement or save data is produced here.
 *
 * Coordinate spaces, chosen so GDScript only rotates one node per space:
 *   surge space   - origin at the orb socket, +x along the torrent toward the target,
 *                   +y to the left. Distance is in the caller's unit (pixels/unit).
 *                   Used by the charge, orbit, body, crests, foam, droplets, bubbles
 *                   and the surge lights. The wrapper rotates this space.
 *   floor space   - origin under the Aqua's feet, unrotated. Used by the ripples.
 *   contact space - origin at the target contact point, unrotated. Used by the
 *                   splash and the impact rings. "Up" is always -y there.
 *
 * Timing is in authored frames. The torrent front moves at constant speed from
 * release to impact. Every sampler is a pure function of the frame, so replaying or
 * scrubbing the attack always gives the same output. */

enum {
    NEMSIS_AQUA_CHARGE_RINGS = 3,
    NEMSIS_AQUA_CHARGE_POINTS = 24,
    NEMSIS_AQUA_ORBIT = 8,
    NEMSIS_AQUA_BODY_COLUMNS = 25,
    NEMSIS_AQUA_CREST_LINES = 3,
    NEMSIS_AQUA_CREST_POINTS = 13,
    NEMSIS_AQUA_FOAM = 24,
    NEMSIS_AQUA_DROPLETS = 16,
    NEMSIS_AQUA_BUBBLES = 14,
    NEMSIS_AQUA_RIPPLE_RINGS = 3,
    NEMSIS_AQUA_RIPPLE_POINTS = 33,
    NEMSIS_AQUA_SPLASH = 22,
    NEMSIS_AQUA_IMPACT_RINGS = 2,
    NEMSIS_AQUA_IMPACT_POINTS = 32,
    NEMSIS_AQUA_LIGHTS = 3
};

typedef struct {
    double fps;
    double release; /* frame the torrent leaves the orb (>= 1) */
    double impact;  /* single contact frame (> release) */
    double end;     /* final authored frame (> impact) */
} NemsisAquaTiming;

/* Point layout: x, y, width, alpha. */
typedef struct { float x, y, width, alpha; } NemsisAquaPoint;
/* Shard layout: x, y, angle, length, alpha. Angle is in radians. */
typedef struct { float x, y, angle, length, alpha; } NemsisAquaShard;
/* Particle layout: x, y, alpha, size, hue (hue in 0..1). */
typedef struct { float x, y, alpha, size, hue; } NemsisAquaParticle;
/* Light layout: x, y, strength, diameter, hue. */
typedef struct { float x, y, strength, diameter, hue; } NemsisAquaLight;

/* Every sampler returns 1 on success and 0 for invalid timing, distance, frame,
 * pointer or count. A count must be at least 1. */
int nemsis_aqua_charge(const NemsisAquaTiming *t, double frame, double distance,
    NemsisAquaPoint *out, int rings, int points);
int nemsis_aqua_orbit(const NemsisAquaTiming *t, double frame, double distance,
    NemsisAquaParticle *out, int count);
int nemsis_aqua_body(const NemsisAquaTiming *t, double frame, double distance,
    NemsisAquaPoint *out, int columns);
int nemsis_aqua_crests(const NemsisAquaTiming *t, double frame, double distance,
    NemsisAquaPoint *out, int lines, int points);
int nemsis_aqua_foam(const NemsisAquaTiming *t, double frame, double distance,
    NemsisAquaParticle *out, int count);
int nemsis_aqua_droplets(const NemsisAquaTiming *t, double frame, double distance,
    NemsisAquaShard *out, int count);
int nemsis_aqua_bubbles(const NemsisAquaTiming *t, double frame, double distance,
    NemsisAquaParticle *out, int count);
int nemsis_aqua_ripples(const NemsisAquaTiming *t, double frame, double distance,
    NemsisAquaPoint *out, int rings, int points);
int nemsis_aqua_splash(const NemsisAquaTiming *t, double frame, double distance,
    NemsisAquaShard *out, int count);
int nemsis_aqua_rings(const NemsisAquaTiming *t, double frame, double distance,
    NemsisAquaPoint *out, int rings, int points);
int nemsis_aqua_lights(const NemsisAquaTiming *t, double frame, double distance,
    NemsisAquaLight *out, int count);

#ifdef __cplusplus
}
#endif

#endif
