#include "umbra_abyssal_maw_node.h"
#include "umbra_abyssal_maw.h"
#include <godot_cpp/core/class_db.hpp>

namespace godot {

// Build the timing struct from the authored clip. Fields are passed by name so
// GDScript cannot silently reorder them.
static NemsisUmbraTiming make_timing(double fps, double release, double impact, double sustain_end, double end) {
    NemsisUmbraTiming t;
    t.fps = fps;
    t.release = release;
    t.impact = impact;
    t.sustain_end = sustain_end;
    t.end = end;
    return t;
}

// Point layout: x, y, width, alpha.
static PackedFloat32Array points_to_array(const NemsisUmbraPoint *items, int count) {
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
static PackedFloat32Array shards_to_array(const NemsisUmbraShard *items, int count) {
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
static PackedFloat32Array particles_to_array(const NemsisUmbraParticle *items, int count) {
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
static PackedFloat32Array lights_to_array(const NemsisUmbraLight *items, int count) {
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

void NemsisUmbraAbyssalMaw::_bind_methods() {
    ClassDB::bind_method(D_METHOD("sample_charge", "frame", "fps", "release", "impact", "sustain_end", "end", "distance"), &NemsisUmbraAbyssalMaw::sample_charge);
    ClassDB::bind_method(D_METHOD("sample_motes", "frame", "fps", "release", "impact", "sustain_end", "end", "distance"), &NemsisUmbraAbyssalMaw::sample_motes);
    ClassDB::bind_method(D_METHOD("sample_floor", "frame", "fps", "release", "impact", "sustain_end", "end", "distance"), &NemsisUmbraAbyssalMaw::sample_floor);
    ClassDB::bind_method(D_METHOD("sample_surge", "frame", "fps", "release", "impact", "sustain_end", "end", "distance"), &NemsisUmbraAbyssalMaw::sample_surge);
    ClassDB::bind_method(D_METHOD("sample_jaws", "frame", "fps", "release", "impact", "sustain_end", "end", "distance"), &NemsisUmbraAbyssalMaw::sample_jaws);
    ClassDB::bind_method(D_METHOD("sample_maw_motes", "frame", "fps", "release", "impact", "sustain_end", "end", "distance"), &NemsisUmbraAbyssalMaw::sample_maw_motes);
    ClassDB::bind_method(D_METHOD("sample_impact_arcs", "frame", "fps", "release", "impact", "sustain_end", "end", "distance"), &NemsisUmbraAbyssalMaw::sample_impact_arcs);
    ClassDB::bind_method(D_METHOD("sample_rays", "frame", "fps", "release", "impact", "sustain_end", "end", "distance"), &NemsisUmbraAbyssalMaw::sample_rays);
    ClassDB::bind_method(D_METHOD("sample_lights", "frame", "fps", "release", "impact", "sustain_end", "end", "distance"), &NemsisUmbraAbyssalMaw::sample_lights);
}

PackedFloat32Array NemsisUmbraAbyssalMaw::sample_charge(double frame, double fps, double release, double impact, double sustain_end, double end, double distance) const {
    NemsisUmbraTiming t = make_timing(fps, release, impact, sustain_end, end);
    NemsisUmbraPoint items[NEMSIS_UMBRA_CHARGE_ARCS * NEMSIS_UMBRA_CHARGE_POINTS];
    if (!nemsis_umbra_charge(&t, frame, distance, items, NEMSIS_UMBRA_CHARGE_ARCS, NEMSIS_UMBRA_CHARGE_POINTS)) return PackedFloat32Array();
    return points_to_array(items, NEMSIS_UMBRA_CHARGE_ARCS * NEMSIS_UMBRA_CHARGE_POINTS);
}

PackedFloat32Array NemsisUmbraAbyssalMaw::sample_motes(double frame, double fps, double release, double impact, double sustain_end, double end, double distance) const {
    NemsisUmbraTiming t = make_timing(fps, release, impact, sustain_end, end);
    NemsisUmbraShard items[NEMSIS_UMBRA_MOTES];
    if (!nemsis_umbra_motes(&t, frame, distance, items, NEMSIS_UMBRA_MOTES)) return PackedFloat32Array();
    return shards_to_array(items, NEMSIS_UMBRA_MOTES);
}

PackedFloat32Array NemsisUmbraAbyssalMaw::sample_floor(double frame, double fps, double release, double impact, double sustain_end, double end, double distance) const {
    NemsisUmbraTiming t = make_timing(fps, release, impact, sustain_end, end);
    NemsisUmbraPoint items[NEMSIS_UMBRA_FLOOR_RINGS * NEMSIS_UMBRA_RING_POINTS];
    if (!nemsis_umbra_floor(&t, frame, distance, items, NEMSIS_UMBRA_FLOOR_RINGS, NEMSIS_UMBRA_RING_POINTS)) return PackedFloat32Array();
    return points_to_array(items, NEMSIS_UMBRA_FLOOR_RINGS * NEMSIS_UMBRA_RING_POINTS);
}

PackedFloat32Array NemsisUmbraAbyssalMaw::sample_surge(double frame, double fps, double release, double impact, double sustain_end, double end, double distance) const {
    NemsisUmbraTiming t = make_timing(fps, release, impact, sustain_end, end);
    NemsisUmbraPoint items[NEMSIS_UMBRA_SURGE_STRANDS * NEMSIS_UMBRA_SURGE_POINTS];
    if (!nemsis_umbra_surge(&t, frame, distance, items, NEMSIS_UMBRA_SURGE_STRANDS, NEMSIS_UMBRA_SURGE_POINTS)) return PackedFloat32Array();
    return points_to_array(items, NEMSIS_UMBRA_SURGE_STRANDS * NEMSIS_UMBRA_SURGE_POINTS);
}

PackedFloat32Array NemsisUmbraAbyssalMaw::sample_jaws(double frame, double fps, double release, double impact, double sustain_end, double end, double distance) const {
    NemsisUmbraTiming t = make_timing(fps, release, impact, sustain_end, end);
    NemsisUmbraPoint items[NEMSIS_UMBRA_JAWS * NEMSIS_UMBRA_JAW_POINTS];
    if (!nemsis_umbra_jaws(&t, frame, distance, items, NEMSIS_UMBRA_JAWS, NEMSIS_UMBRA_JAW_POINTS)) return PackedFloat32Array();
    return points_to_array(items, NEMSIS_UMBRA_JAWS * NEMSIS_UMBRA_JAW_POINTS);
}

PackedFloat32Array NemsisUmbraAbyssalMaw::sample_maw_motes(double frame, double fps, double release, double impact, double sustain_end, double end, double distance) const {
    NemsisUmbraTiming t = make_timing(fps, release, impact, sustain_end, end);
    NemsisUmbraParticle items[NEMSIS_UMBRA_MAW_MOTES];
    if (!nemsis_umbra_maw_motes(&t, frame, distance, items, NEMSIS_UMBRA_MAW_MOTES)) return PackedFloat32Array();
    return particles_to_array(items, NEMSIS_UMBRA_MAW_MOTES);
}

PackedFloat32Array NemsisUmbraAbyssalMaw::sample_impact_arcs(double frame, double fps, double release, double impact, double sustain_end, double end, double distance) const {
    NemsisUmbraTiming t = make_timing(fps, release, impact, sustain_end, end);
    NemsisUmbraPoint items[NEMSIS_UMBRA_IMPACT_ARCS * NEMSIS_UMBRA_IMPACT_POINTS];
    if (!nemsis_umbra_impact_arcs(&t, frame, distance, items, NEMSIS_UMBRA_IMPACT_ARCS, NEMSIS_UMBRA_IMPACT_POINTS)) return PackedFloat32Array();
    return points_to_array(items, NEMSIS_UMBRA_IMPACT_ARCS * NEMSIS_UMBRA_IMPACT_POINTS);
}

PackedFloat32Array NemsisUmbraAbyssalMaw::sample_rays(double frame, double fps, double release, double impact, double sustain_end, double end, double distance) const {
    NemsisUmbraTiming t = make_timing(fps, release, impact, sustain_end, end);
    NemsisUmbraParticle items[NEMSIS_UMBRA_RAYS];
    if (!nemsis_umbra_rays(&t, frame, distance, items, NEMSIS_UMBRA_RAYS)) return PackedFloat32Array();
    return particles_to_array(items, NEMSIS_UMBRA_RAYS);
}

PackedFloat32Array NemsisUmbraAbyssalMaw::sample_lights(double frame, double fps, double release, double impact, double sustain_end, double end, double distance) const {
    NemsisUmbraTiming t = make_timing(fps, release, impact, sustain_end, end);
    NemsisUmbraLight items[NEMSIS_UMBRA_LIGHTS];
    if (!nemsis_umbra_lights(&t, frame, distance, items, NEMSIS_UMBRA_LIGHTS)) return PackedFloat32Array();
    return lights_to_array(items, NEMSIS_UMBRA_LIGHTS);
}

} // namespace godot
