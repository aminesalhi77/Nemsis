#ifndef NEMSIS_PRISM_SPECTRUM_FRACTURE_H
#define NEMSIS_PRISM_SPECTRUM_FRACTURE_H
#ifdef __cplusplus
extern "C" {
#endif

/* Prism / attack_prism (Spectrum Fracture, PL3) presentation samplers.
 * Cosmetic only: no contact, damage, movement or save data is produced here.
 *
 * Coordinate spaces, chosen so GDScript only rotates one node:
 *   beam space  - origin at the torso socket, +x along the beam, +y to its left.
 *                 Used by the charge, crystal, bands, core, riders, glints and
 *                 the beam light. Distance is in the caller's unit (pixels/unit).
 *   contact     - origin at the target contact point, unrotated (burst, rings,
 *                 shafts, flares).
 *   floor       - origin under the Prism's feet, unrotated (caustic lines).
 *
 * Timing is in authored frames. Every sampler is a pure function of the frame,
 * so scrubbing or replaying the attack always gives the same output. */

enum {
    NEMSIS_PRISM_MOTES = 24,
    NEMSIS_PRISM_CRYSTAL_VERTS = 9,   /* three facets, three vertices each */
    NEMSIS_PRISM_BANDS = 5,
    NEMSIS_PRISM_BAND_POINTS = 24,
    NEMSIS_PRISM_CORE_POINTS = 24,
    NEMSIS_PRISM_SHAFTS = 8,
    NEMSIS_PRISM_RIDERS = 10,
    NEMSIS_PRISM_BURST = 16,
    NEMSIS_PRISM_RINGS = 3,
    NEMSIS_PRISM_RING_POINTS = 32,
    NEMSIS_PRISM_FLARES = 6,
    NEMSIS_PRISM_CAUSTIC_LINES = 6,
    NEMSIS_PRISM_CAUSTIC_POINTS = 20,
    NEMSIS_PRISM_GLINTS = 10,
    NEMSIS_PRISM_LIGHTS = 3
};

typedef struct {
    double fps;
    double release; /* frame the beam leaves the socket (>= 1) */
    double impact;  /* single contact frame (> release) */
    double end;     /* final authored frame (> impact) */
} NemsisPrismTiming;

/* Particle layout: x, y, alpha, size, hue (hue in 0..1 selects the spectrum). */
typedef struct { float x, y, alpha, size, hue; } NemsisPrismParticle;
/* Point layout: x, y, width, alpha. */
typedef struct { float x, y, width, alpha; } NemsisPrismPoint;
/* Shard layout: x, y, angle, length, alpha. */
typedef struct { float x, y, angle, length, alpha; } NemsisPrismShard;
/* Light layout: x, y (beam space), strength, diameter, hue. */
typedef struct { float x, y, strength, diameter, hue; } NemsisPrismLight;

/* Every sampler returns 1 on success and 0 for invalid timing, distance, pointer
 * or count. A count must equal the matching NEMSIS_PRISM_* constant. */
int nemsis_prism_crystal(const NemsisPrismTiming *t, double frame, double distance,
    NemsisPrismPoint *out, int verts);
int nemsis_prism_motes(const NemsisPrismTiming *t, double frame, double distance,
    NemsisPrismParticle *out, int count);
int nemsis_prism_bands(const NemsisPrismTiming *t, double frame, double distance,
    NemsisPrismPoint *out, int bands, int points);
int nemsis_prism_core(const NemsisPrismTiming *t, double frame, double distance,
    NemsisPrismPoint *out, int points);
int nemsis_prism_riders(const NemsisPrismTiming *t, double frame, double distance,
    NemsisPrismShard *out, int count);
int nemsis_prism_glints(const NemsisPrismTiming *t, double frame, double distance,
    NemsisPrismParticle *out, int count);
int nemsis_prism_shafts(const NemsisPrismTiming *t, double frame, double distance,
    NemsisPrismShard *out, int count);
int nemsis_prism_burst(const NemsisPrismTiming *t, double frame, double distance,
    NemsisPrismParticle *out, int count);
int nemsis_prism_rings(const NemsisPrismTiming *t, double frame, double distance,
    NemsisPrismPoint *out, int rings, int points);
int nemsis_prism_flares(const NemsisPrismTiming *t, double frame, double distance,
    NemsisPrismShard *out, int count);
int nemsis_prism_caustic(const NemsisPrismTiming *t, double frame, double distance,
    NemsisPrismPoint *out, int lines, int points);
int nemsis_prism_lights(const NemsisPrismTiming *t, double frame, double distance,
    NemsisPrismLight *out, int count);

#ifdef __cplusplus
}
#endif

#endif
