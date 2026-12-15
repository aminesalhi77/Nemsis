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
    NEMSIS_DRIVE_SCORCH_POINTS = 24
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

#ifdef __cplusplus
}
#endif
#endif
