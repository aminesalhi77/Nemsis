#ifndef NEMSIS_MECHA_REACTOR_BREAKER_H
#define NEMSIS_MECHA_REACTOR_BREAKER_H
#ifdef __cplusplus
extern "C" {
#endif

/* Mecha / attack_mecha (Reactor Breaker, PL8) presentation samplers.
 * Cosmetic only: no contact, damage, movement or save data is produced here.
 *
 * Coordinate spaces, chosen so GDScript only rotates one node per space:
 *   fist space    - origin at the fist socket, +x along the punch toward the target, +y
 *                   lateral. Distance is in the caller's unit (pixels/unit). Used by the
 *                   fist charge, bolts, trail, drive arcs and fist lights. The wrapper
 *                   moves this origin to the socket every frame.
 *   launch space  - origin at the home anchor, unrotated. Used by the launch rings only,
 *                   so they open on the ground while the fist moves.
 *   contact space - origin at the target contact point, +x along the punch. Used by the
 *                   contact rings, diamonds, impact arcs and sparks. The wrapper rotates
 *                   this space to the punch direction.
 *
 * Timing is in authored frames. The clip has four beats: the fist gathers, the launch
 * ring opens at `launch` (the authored travel_start), the fist trail runs from trail_start
 * to trail_end, and contact lands at `impact`. The authored release and impact frames are
 * the same for this attack, so the native clock uses `launch` for the strike start instead.
 * Every sampler is a pure function of the frame, so replaying or scrubbing the attack
 * always gives the same output. */

enum {
    NEMSIS_MECHA_CHARGE_ARCS = 3,
    NEMSIS_MECHA_CHARGE_POINTS = 24,
    NEMSIS_MECHA_BOLTS = 8,
    NEMSIS_MECHA_BOLT_POINTS = 6,
    NEMSIS_MECHA_LAUNCH_RINGS = 3,
    NEMSIS_MECHA_RING_POINTS = 33,
    NEMSIS_MECHA_TRAIL = 12,
    NEMSIS_MECHA_DRIVE_ARCS = 3,
    NEMSIS_MECHA_DRIVE_POINTS = 24,
    NEMSIS_MECHA_CONTACT_RINGS = 3,
    NEMSIS_MECHA_CONTACT_POINTS = 7,
    NEMSIS_MECHA_DIAMONDS = 16,
    NEMSIS_MECHA_IMPACT_ARCS = 3,
    NEMSIS_MECHA_IMPACT_POINTS = 24,
    NEMSIS_MECHA_SPARKS = 20,
    NEMSIS_MECHA_LIGHTS = 3
};

typedef struct {
    double fps;
    double launch;      /* frame the launch ring opens and the fist starts to travel (>= 1) */
    double trail_start; /* first frame of the fist trail (>= 0) */
    double trail_end;   /* last full-strength frame of the fist trail (> trail_start) */
    double impact;      /* single contact frame (> launch) */
    double end;         /* final authored frame (> impact) */
} NemsisMechaTiming;

/* Point layout: x, y, width, alpha. */
typedef struct { float x, y, width, alpha; } NemsisMechaPoint;
/* Shard layout: x, y, angle, length, alpha. Angle is in radians. */
typedef struct { float x, y, angle, length, alpha; } NemsisMechaShard;
/* Particle layout: x, y, alpha, size, hue (hue in 0..1). */
typedef struct { float x, y, alpha, size, hue; } NemsisMechaParticle;
/* Light layout: x, y, strength, diameter, hue. */
typedef struct { float x, y, strength, diameter, hue; } NemsisMechaLight;

/* Every sampler returns 1 on success and 0 for invalid timing, distance, frame,
 * pointer or count. A count must be at least 1 (2 for a polyline, 3 for a ring). */
int nemsis_mecha_charge(const NemsisMechaTiming *t, double frame, double distance,
    NemsisMechaPoint *out, int arcs, int points);
int nemsis_mecha_bolts(const NemsisMechaTiming *t, double frame, double distance,
    NemsisMechaPoint *out, int bolts, int points);
int nemsis_mecha_rings(const NemsisMechaTiming *t, double frame, double distance,
    NemsisMechaPoint *out, int rings, int points);
int nemsis_mecha_trail(const NemsisMechaTiming *t, double frame, double distance,
    NemsisMechaShard *out, int count);
int nemsis_mecha_drive(const NemsisMechaTiming *t, double frame, double distance,
    NemsisMechaPoint *out, int arcs, int points);
int nemsis_mecha_contact_rings(const NemsisMechaTiming *t, double frame, double distance,
    NemsisMechaPoint *out, int rings, int points);
int nemsis_mecha_diamonds(const NemsisMechaTiming *t, double frame, double distance,
    NemsisMechaParticle *out, int count);
int nemsis_mecha_impact_arcs(const NemsisMechaTiming *t, double frame, double distance,
    NemsisMechaPoint *out, int arcs, int points);
int nemsis_mecha_sparks(const NemsisMechaTiming *t, double frame, double distance,
    NemsisMechaShard *out, int count);
int nemsis_mecha_lights(const NemsisMechaTiming *t, double frame, double distance,
    NemsisMechaLight *out, int count);

#ifdef __cplusplus
}
#endif

#endif
