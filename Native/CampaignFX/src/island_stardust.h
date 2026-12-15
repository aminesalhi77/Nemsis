#ifndef NEMSIS_ISLAND_STARDUST_H
#define NEMSIS_ISLAND_STARDUST_H

/* A deterministic, continuously animated field. No allocation or Godot types. */
typedef struct NemsisStardustParticle {
    float x, y, radius, alpha, warmth, depth;
} NemsisStardustParticle;

int nemsis_island_stardust_particle(int index, double seconds,
                                    NemsisStardustParticle *out);
#endif
