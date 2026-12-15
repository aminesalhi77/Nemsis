#ifndef NEMSIS_KING_SOVEREIGN_DRIVE_H
#define NEMSIS_KING_SOVEREIGN_DRIVE_H
#ifdef __cplusplus
extern "C" {
#endif

/* Skeleton King / attack_mecha (Sovereign Drive) presentation samplers.
 * Cosmetic only: no contact, damage, movement or save data is produced here.
 * Timing is in authored frames; space is in the caller's unit (pixels / unit). */

enum {
    NEMSIS_DRIVE_LANCE_POINTS = 40,
    NEMSIS_DRIVE_SPARKS = 24,
    NEMSIS_DRIVE_EMBERS = 16,
    NEMSIS_DRIVE_DUST = 12,
    NEMSIS_DRIVE_MOTES = 20,
    NEMSIS_DRIVE_RING_POINTS = 32,
    NEMSIS_DRIVE_STRANDS = 3,
    NEMSIS_DRIVE_STRAND_POINTS = 24,
    NEMSIS_DRIVE_SHARDS = 14,
    NEMSIS_DRIVE_RAYS = 12,
    NEMSIS_DRIVE_WHIP_POINTS = 16,
    NEMSIS_DRIVE_AFTERGLOW = 10,
    NEMSIS_DRIVE_ARCS = 4,
    NEMSIS_DRIVE_ARC_SEGMENTS = 8,
    NEMSIS_DRIVE_BEADS = 6,
    NEMSIS_DRIVE_SCORCH_POINTS = 24,
    NEMSIS_DRIVE_FLARES = 8,
    NEMSIS_DRIVE_SHOCK_POINTS = 32,
    NEMSIS_DRIVE_EMBER_TRAIL = 3,
    NEMSIS_DRIVE_KICKUP = 10,
    NEMSIS_DRIVE_RESIDUE = 6,
    NEMSIS_DRIVE_GLINTS = 8,
    NEMSIS_DRIVE_WIND = 6,
    NEMSIS_DRIVE_CRACKS = 6,
    NEMSIS_DRIVE_CRACK_SEGMENTS = 6,
    NEMSIS_DRIVE_CONTACT_DUST = 12,
    NEMSIS_DRIVE_HEAT_STRANDS = 2,
    NEMSIS_DRIVE_HEAT_POINTS = 20,
    NEMSIS_DRIVE_PULSE_RINGS = 3,
    NEMSIS_DRIVE_PULSE_POINTS = 24,
    NEMSIS_DRIVE_SHED = 10,
    NEMSIS_DRIVE_DUST_STREAKS = 8,
    NEMSIS_DRIVE_DEBRIS = 8,
    NEMSIS_DRIVE_ECHOES = 6,
    NEMSIS_DRIVE_SIGIL_POINTS = 12,
    NEMSIS_DRIVE_AFTERSHOCK_POINTS = 32
};

typedef struct {
    double fps;
    double travel_start; /* melee advance begins */
    double impact;       /* single contact frame */
    double recover;      /* lance begins to withdraw */
    double trail_end;    /* authored weapon trail end */
    double return_end;   /* actor reaches home; afterglow continues */
    double end;          /* final authored frame */
} NemsisDriveTiming;

typedef struct {
    float gather;   /* energy gathers at the staff before the advance */
    float drive;    /* lance extends from the staff toward the contact */
    float contact;  /* contact shock at the target */
    float retract;  /* lance withdraws after contact */
    float ember;    /* embers drift along the return path */
    float fade;     /* final dissolve */
    float flash;    /* brief contact flash */
} NemsisDrivePhase;

typedef struct { float x, y, width, alpha; } NemsisDrivePoint;
typedef struct { float x, y, alpha, size; } NemsisDriveParticle;
typedef struct { float x, y, angle, length, alpha; } NemsisDriveShard;

int nemsis_drive_phase(const NemsisDriveTiming *timing, double frame, NemsisDrivePhase *out);
int nemsis_drive_reach(const NemsisDriveTiming *timing, double frame, double *out);
int nemsis_drive_lance(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDrivePoint *out, int count);
int nemsis_drive_sparks(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDriveParticle *out, int count);
int nemsis_drive_embers(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDriveParticle *out, int count);
int nemsis_drive_dust(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDriveParticle *out, int count);
int nemsis_drive_motes(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDriveParticle *out, int count);
int nemsis_drive_ring(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDrivePoint *out, int count);
int nemsis_drive_filaments(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDrivePoint *out, int strands, int points);
int nemsis_drive_whip(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDrivePoint *out, int count);
int nemsis_drive_afterglow(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDriveParticle *out, int count);
int nemsis_drive_shards(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDriveShard *out, int count);
int nemsis_drive_rays(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDrivePoint *out, int count);

int nemsis_drive_arcs(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDrivePoint *out, int arcs, int segments);
int nemsis_drive_beads(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDriveParticle *out, int count);
int nemsis_drive_scorch(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDrivePoint *out, int count);

int nemsis_drive_flares(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDrivePoint *out, int count);
int nemsis_drive_shockwave(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDrivePoint *out, int count);
int nemsis_drive_spark_streaks(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDrivePoint *out, int count);
int nemsis_drive_ember_trails(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDriveParticle *out, int count);
int nemsis_drive_kickup(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDriveParticle *out, int count);
int nemsis_drive_residue(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDriveParticle *out, int count);
int nemsis_drive_glints(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDriveParticle *out, int count);
int nemsis_drive_wind(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDrivePoint *out, int count);
int nemsis_drive_contact_dust(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDriveParticle *out, int count);
int nemsis_drive_cracks(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDrivePoint *out, int cracks, int segments);

int nemsis_drive_heat(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDrivePoint *out, int strands, int points);
int nemsis_drive_pulses(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDrivePoint *out, int rings, int points);
int nemsis_drive_shed(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDriveParticle *out, int count);
int nemsis_drive_dust_streaks(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDrivePoint *out, int count);
int nemsis_drive_debris(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDriveParticle *out, int count);
int nemsis_drive_echoes(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDrivePoint *out, int count);
int nemsis_drive_sigil(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDrivePoint *out, int count);
int nemsis_drive_judder(const NemsisDriveTiming *timing, double frame, double distance,
    double *out);
int nemsis_drive_aftershock(const NemsisDriveTiming *timing, double frame, double distance,
    NemsisDrivePoint *out, int count);

#ifdef __cplusplus
}
#endif
#endif
