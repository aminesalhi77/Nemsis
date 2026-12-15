#ifndef NEMSIS_KING_ROYAL_ECLIPSE_H
#define NEMSIS_KING_ROYAL_ECLIPSE_H
#ifdef __cplusplus
extern "C" {
#endif

/* Skeleton King / attack_umbra (Royal Eclipse) presentation samplers.
 * Cosmetic only: no damage, targeting, timing or save data is produced here.
 * Units: frames for timing, pixels divided by the caller's unit for space. */

enum {
    NEMSIS_KING_MAX_STREAM = 48,
    NEMSIS_KING_MAX_SHARDS = 24,
    NEMSIS_KING_MAX_MOTES = 48
};

typedef struct {
    float charge;   /* staff gathers energy before release */
    float seal;     /* cracked violet seal at the feet anchor */
    float reach;    /* stream head travel, 0..1 */
    float contact;  /* eclipse bloom at the torso contact */
    float body;     /* stream thickness and presence */
    float fade;     /* dissolve after the sustain window */
    float pulse;    /* corona pulse during sustain */
} NemsisKingPhase;

typedef struct { float x, y, width, alpha; } NemsisKingPoint;
typedef struct { float x, y, angle, size, alpha; } NemsisKingShard;
typedef struct { float x, y, alpha, size; } NemsisKingMote;

int nemsis_king_phase(double frame, double fps, double release, double impact,
    double sustain, double end, NemsisKingPhase *out);
int nemsis_king_stream(double frame, double fps, double release, double impact,
    double sustain, double end, double distance, NemsisKingPoint *out, int count);
int nemsis_king_shards(double frame, double fps, double release, double impact,
    double sustain, double end, double distance, NemsisKingShard *out, int count);
int nemsis_king_motes(double frame, double fps, double release, double impact,
    double sustain, double end, double distance, NemsisKingMote *out, int count);

#ifdef __cplusplus
}
#endif
#endif
