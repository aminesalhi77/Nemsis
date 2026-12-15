#include "aether_celestial_gale_node.h"
#include "aether_celestial_gale.h"
#include <godot_cpp/core/class_db.hpp>

namespace godot {

// Build the timing struct from the authored clip. Fields are passed by name so
// GDScript cannot silently reorder them.
static NemsisAetherTiming make_timing(double fps, double release, double impact, double end) {
    NemsisAetherTiming t;
    t.fps = fps;
    t.release = release;
    t.impact = impact;
    t.end = end;
    return t;
}

// Point layout: x, y, width, alpha.
static PackedFloat32Array points_to_array(const NemsisAetherPoint *items, int count) {
    PackedFloat32Array values;
    values.resize(count * 4);
    for (int i = 0; i < count; ++i) {
        const int base = i * 4;
        values.set(base, items[i].x);
        values.set(base + 1, items[i].y);
        values.set(base + 2, items[i].width);
        values.set(base + 3, items[i].alpha);
    }
    return values;
}

// Shard layout: x, y, angle, length, alpha.
static PackedFloat32Array shards_to_array(const NemsisAetherShard *items, int count) {
    PackedFloat32Array values;
    values.resize(count * 5);
    for (int i = 0; i < count; ++i) {
        const int base = i * 5;
        values.set(base, items[i].x);
        values.set(base + 1, items[i].y);
        values.set(base + 2, items[i].angle);
        values.set(base + 3, items[i].length);
        values.set(base + 4, items[i].alpha);
    }
    return values;
}

// Particle layout: x, y, alpha, size, hue.
static PackedFloat32Array particles_to_array(const NemsisAetherParticle *items, int count) {
    PackedFloat32Array values;
    values.resize(count * 5);
    for (int i = 0; i < count; ++i) {
        const int base = i * 5;
        values.set(base, items[i].x);
        values.set(base + 1, items[i].y);
        values.set(base + 2, items[i].alpha);
        values.set(base + 3, items[i].size);
        values.set(base + 4, items[i].hue);
    }
    return values;
}

// Light layout: x, y, strength, diameter, hue.
static PackedFloat32Array lights_to_array(const NemsisAetherLight *items, int count) {
    PackedFloat32Array values;
    values.resize(count * 5);
    for (int i = 0; i < count; ++i) {
        const int base = i * 5;
        values.set(base, items[i].x);
        values.set(base + 1, items[i].y);
        values.set(base + 2, items[i].strength);
        values.set(base + 3, items[i].diameter);
        values.set(base + 4, items[i].hue);
    }
    return values;
}

void NemsisAetherCelestialGale::_bind_methods() {
    ClassDB::bind_method(D_METHOD("sample_charge", "frame", "fps", "release", "impact", "end", "distance"), &NemsisAetherCelestialGale::sample_charge);
    ClassDB::bind_method(D_METHOD("sample_motes", "frame", "fps", "release", "impact", "end", "distance"), &NemsisAetherCelestialGale::sample_motes);
    ClassDB::bind_method(D_METHOD("sample_ribbons", "frame", "fps", "release", "impact", "end", "distance"), &NemsisAetherCelestialGale::sample_ribbons);
    ClassDB::bind_method(D_METHOD("sample_stars", "frame", "fps", "release", "impact", "end", "distance"), &NemsisAetherCelestialGale::sample_stars);
    ClassDB::bind_method(D_METHOD("sample_flares", "frame", "fps", "release", "impact", "end", "distance"), &NemsisAetherCelestialGale::sample_flares);
    ClassDB::bind_method(D_METHOD("sample_launch", "frame", "fps", "release", "impact", "end", "distance"), &NemsisAetherCelestialGale::sample_launch);
    ClassDB::bind_method(D_METHOD("sample_floor", "frame", "fps", "release", "impact", "end", "distance"), &NemsisAetherCelestialGale::sample_floor);
    ClassDB::bind_method(D_METHOD("sample_arcs", "frame", "fps", "release", "impact", "end", "distance"), &NemsisAetherCelestialGale::sample_arcs);
    ClassDB::bind_method(D_METHOD("sample_burst", "frame", "fps", "release", "impact", "end", "distance"), &NemsisAetherCelestialGale::sample_burst);
    ClassDB::bind_method(D_METHOD("sample_lights", "frame", "fps", "release", "impact", "end", "distance"), &NemsisAetherCelestialGale::sample_lights);
}

PackedFloat32Array NemsisAetherCelestialGale::sample_charge(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisAetherTiming t = make_timing(fps, release, impact, end);
    const int total = NEMSIS_AETHER_CHARGE_ARCS * NEMSIS_AETHER_CHARGE_POINTS;
    NemsisAetherPoint items[NEMSIS_AETHER_CHARGE_ARCS * NEMSIS_AETHER_CHARGE_POINTS];
    if (!nemsis_aether_charge(&t, frame, distance, items, NEMSIS_AETHER_CHARGE_ARCS, NEMSIS_AETHER_CHARGE_POINTS)) return PackedFloat32Array();
    return points_to_array(items, total);
}

PackedFloat32Array NemsisAetherCelestialGale::sample_motes(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisAetherTiming t = make_timing(fps, release, impact, end);
    NemsisAetherParticle items[NEMSIS_AETHER_MOTES];
    if (!nemsis_aether_motes(&t, frame, distance, items, NEMSIS_AETHER_MOTES)) return PackedFloat32Array();
    return particles_to_array(items, NEMSIS_AETHER_MOTES);
}

PackedFloat32Array NemsisAetherCelestialGale::sample_ribbons(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisAetherTiming t = make_timing(fps, release, impact, end);
    const int total = NEMSIS_AETHER_RIBBONS * NEMSIS_AETHER_RIBBON_POINTS;
    NemsisAetherPoint items[NEMSIS_AETHER_RIBBONS * NEMSIS_AETHER_RIBBON_POINTS];
    if (!nemsis_aether_ribbons(&t, frame, distance, items, NEMSIS_AETHER_RIBBONS, NEMSIS_AETHER_RIBBON_POINTS)) return PackedFloat32Array();
    return points_to_array(items, total);
}

PackedFloat32Array NemsisAetherCelestialGale::sample_stars(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisAetherTiming t = make_timing(fps, release, impact, end);
    NemsisAetherParticle items[NEMSIS_AETHER_STARS];
    if (!nemsis_aether_stars(&t, frame, distance, items, NEMSIS_AETHER_STARS)) return PackedFloat32Array();
    return particles_to_array(items, NEMSIS_AETHER_STARS);
}

PackedFloat32Array NemsisAetherCelestialGale::sample_flares(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisAetherTiming t = make_timing(fps, release, impact, end);
    NemsisAetherParticle items[NEMSIS_AETHER_FLARES];
    if (!nemsis_aether_flares(&t, frame, distance, items, NEMSIS_AETHER_FLARES)) return PackedFloat32Array();
    return particles_to_array(items, NEMSIS_AETHER_FLARES);
}

PackedFloat32Array NemsisAetherCelestialGale::sample_launch(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisAetherTiming t = make_timing(fps, release, impact, end);
    NemsisAetherShard items[NEMSIS_AETHER_LAUNCH];
    if (!nemsis_aether_launch(&t, frame, distance, items, NEMSIS_AETHER_LAUNCH)) return PackedFloat32Array();
    return shards_to_array(items, NEMSIS_AETHER_LAUNCH);
}

PackedFloat32Array NemsisAetherCelestialGale::sample_floor(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisAetherTiming t = make_timing(fps, release, impact, end);
    const int total = NEMSIS_AETHER_FLOOR_RINGS * NEMSIS_AETHER_FLOOR_POINTS;
    NemsisAetherPoint items[NEMSIS_AETHER_FLOOR_RINGS * NEMSIS_AETHER_FLOOR_POINTS];
    if (!nemsis_aether_floor(&t, frame, distance, items, NEMSIS_AETHER_FLOOR_RINGS, NEMSIS_AETHER_FLOOR_POINTS)) return PackedFloat32Array();
    return points_to_array(items, total);
}

PackedFloat32Array NemsisAetherCelestialGale::sample_arcs(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisAetherTiming t = make_timing(fps, release, impact, end);
    const int total = NEMSIS_AETHER_IMPACT_ARCS * NEMSIS_AETHER_IMPACT_POINTS;
    NemsisAetherPoint items[NEMSIS_AETHER_IMPACT_ARCS * NEMSIS_AETHER_IMPACT_POINTS];
    if (!nemsis_aether_arcs(&t, frame, distance, items, NEMSIS_AETHER_IMPACT_ARCS, NEMSIS_AETHER_IMPACT_POINTS)) return PackedFloat32Array();
    return points_to_array(items, total);
}

PackedFloat32Array NemsisAetherCelestialGale::sample_burst(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisAetherTiming t = make_timing(fps, release, impact, end);
    NemsisAetherParticle items[NEMSIS_AETHER_BURST];
    if (!nemsis_aether_burst(&t, frame, distance, items, NEMSIS_AETHER_BURST)) return PackedFloat32Array();
    return particles_to_array(items, NEMSIS_AETHER_BURST);
}

PackedFloat32Array NemsisAetherCelestialGale::sample_lights(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisAetherTiming t = make_timing(fps, release, impact, end);
    NemsisAetherLight items[NEMSIS_AETHER_LIGHTS];
    if (!nemsis_aether_lights(&t, frame, distance, items, NEMSIS_AETHER_LIGHTS)) return PackedFloat32Array();
    return lights_to_array(items, NEMSIS_AETHER_LIGHTS);
}

} // namespace godot
