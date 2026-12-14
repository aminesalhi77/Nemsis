#ifndef NEMSIS_EMBER_KERNEL_H
#define NEMSIS_EMBER_KERNEL_H

#ifdef __cplusplus
extern "C" {
#endif

/* Fills x, y, alpha, radius per ember. Returns number of floats written.
 * No allocation, engine API, global state, RNG or gameplay side effects. */
int nemsis_sample_embers(float *out, int float_capacity, int count,
                         double width, double height, double phase, double power);
int nemsis_sample_ring(float *out, int float_capacity, int count,
                       double width, double height, double phase, double power, int boss);
/* One-shot boss sparks: x/y relative to center, alpha, radius. progress is 0..1. */
int nemsis_sample_boss_burst(float *out, int float_capacity, int count,
                             double radius, double progress, double power);
/* Fire plume: x, y, width, height, opacity per plume, deterministic. */
int nemsis_sample_fire_plumes(float *out, int float_capacity, int count,
                              double width, double height, double phase, double strength);

/* Impact debris: x, y, streak half-length, alpha per fragment, in local
 * coordinates. progress and power are 0..1; radius is a nonnegative scale. */
int nemsis_sample_impact_fragments(float *out, int float_capacity, int count,
                                   double radius, double progress, double power);

/* Projectile trail samples: normalized x/y, opacity, relative size. style:
 * 0 fire, 1 water, 2 lightning, 3 frost, 4 earth, 5 Aether,
 * 6 Umbra, 7 Mecha, 8 Prism, 9 Gravebound. progress 0..1, count 2..64. */
int nemsis_sample_projectile_trail(float *out, int float_capacity, int count,
                                   double progress, int style);

/* Status motes: local normalized x, y, opacity, size. style: 0 healing,
 * 1 shield formation, 2 shield break, 3 damage buff, 4 defense buff,
 * 5 poison, 6 burning, 7 freeze, 8 stun. progress is 0..1. */
int nemsis_sample_status_motes(float *out, int float_capacity, int count,
                               double progress, int style);

/* Secondary status accents: x, y, opacity, scale; style 0..8; no gameplay. */
int nemsis_sample_status_details(float *out, int float_capacity, int count,
                                 double progress, int style);

/* Melee path: x, y, opacity, thickness at each point. normalized coordinates.
 * style 0 claw, 1 crescent, 2 cross-cut, 3 thrust, 4 heavy blow,
 * 5 ground wave, 6 deflection, 7 armored punch, 8 spin sweep, 9 falling
 * strike; stroke 0..2. */
int nemsis_sample_melee_path(float *out, int float_capacity, int count,
                             double progress, int style, int stroke);

/* Reward motes: normalized x, y, opacity, size; 0 gold, 1 DNA, 2 XP,
 * 3 level-up, 4 unlock, 5 common, 6 rare, 7 epic, 8 boss victory, 9 daily offer reveal.
 * progress 0..1. Deterministic, allocation-free and engine-agnostic. */
int nemsis_sample_reward_motes(float *out, int float_capacity, int count,
                               double progress, int style);

/* Secondary reward accents: x, y, opacity, scale; style 0..9 matches
 * reward studies. progress 0..1, count 2..64; does not grant rewards. */
int nemsis_sample_reward_details(float *out, int float_capacity, int count,
                                 double progress, int style);

/* Building motes: normalized x, y, opacity, size. styles 0..9: construction,
 * upgrade, repair, town signal, mine, vault deposit, vault full, habitat,
 * resource ready, builder dispatch. progress 0..1, deterministic. */
int nemsis_sample_building_motes(float *out, int float_capacity, int count,
                                 double progress, int style);

/* Breeding motes: normalized x, y, opacity, size. style 0 parent transfer,
 * 1 gene mixing, 2 incubation pulse, 3 activation, 4 progress, 5 cancellation,
 * 6 larva arrival, 7 hatch light, 8 rarity reveal, 9 breeding complete. progress 0..1; visual only. */
int nemsis_sample_breeding_motes(float *out, int float_capacity, int count,
                                 double progress, int style);

/* Secondary breeding accents: x, y, opacity, scale; style 0..9 mirrors
 * the lab breeding studies. progress 0..1, count 2..64; visual only. */
int nemsis_sample_breeding_details(float *out, int float_capacity, int count,
                                   double progress, int style);

/* UI interaction motes: normalized x, y, opacity, size. style 0 hover,
 * 1 press, 2 confirm, 3 tab selection, 4 panel arrival, 5 panel dismissal,
 * 6 unavailable, 7 tooltip, 8 pickup, 9 placement; progress 0..1. */
int nemsis_sample_ui_motes(float *out, int float_capacity, int count,
                           double progress, int style);

/* Secondary UI accents: x, y, opacity, scale; style 0..9 matches lab UI
 * studies. progress 0..1, count 2..64; no input or game state. */
int nemsis_sample_ui_details(float *out, int float_capacity, int count,
                             double progress, int style);

/* Elemental impact fragments: local normalized x, y, opacity, size.
 * styles 0..9: fire, water, ice, lightning, earth, Aether, Umbra,
 * Mecha, Prism, Gravebound. progress 0..1; deterministic and allocation-free. */
int nemsis_sample_elemental_impact(float *out, int float_capacity, int count,
                                   double progress, int style);

/* Elemental area motion: normalized x, y, opacity, size. style 0..9:
 * flame wave, tide, ice field, storm, fault, Aetherfall, Umbra vortex,
 * Mecha salvo, Prism sweep, Grave eruption. progress 0..1. */
int nemsis_sample_elemental_area(float *out, int float_capacity, int count,
                                 double progress, int style);

/* Ambient/transition motes: normalized x, y, alpha, size. Styles 0..9:
 * embers, stardust, selection, node, boss warning, fight, victory, defeat,
 * loading, arrival. progress 0..1; visual-only deterministic sampling. */
int nemsis_sample_ambient_motes(float *out, int float_capacity, int count,
                                double progress, int style);

/* Secondary ambient accents, x/y/opacity/size, styles 0..9; finite playback. */
int nemsis_sample_ambient_details(float *out, int float_capacity, int count,
                                  double progress, int style);

#ifdef __cplusplus
}
#endif
#endif
