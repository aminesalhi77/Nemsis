#include "pyro_cinder_cast_node.h"
#include "pyro_cinder_cast.h"
#include <godot_cpp/core/class_db.hpp>

namespace godot {

// Build the timing struct from the authored clip. Fields are passed by name so
// GDScript cannot silently reorder them.
static NemsisPyroTiming make_timing(double fps, double release, double impact, double end) {
    NemsisPyroTiming t;
    t.fps = fps;
    t.release = release;
    t.impact = impact;
    t.end = end;
    return t;
}

// Point layout: x, y, width, alpha.
static PackedFloat32Array points_to_array(const NemsisPyroPoint *items, int count) {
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
static PackedFloat32Array shards_to_array(const NemsisPyroShard *items, int count) {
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
static PackedFloat32Array particles_to_array(const NemsisPyroParticle *items, int count) {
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
static PackedFloat32Array lights_to_array(const NemsisPyroLight *items, int count) {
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

void NemsisPyroCinderCast::_bind_methods() {
    ClassDB::bind_method(D_METHOD("sample_charge", "frame", "fps", "release", "impact", "end", "distance"), &NemsisPyroCinderCast::sample_charge);
    ClassDB::bind_method(D_METHOD("sample_motes", "frame", "fps", "release", "impact", "end", "distance"), &NemsisPyroCinderCast::sample_motes);
    ClassDB::bind_method(D_METHOD("sample_bolt", "frame", "fps", "release", "impact", "end", "distance"), &NemsisPyroCinderCast::sample_bolt);
    ClassDB::bind_method(D_METHOD("sample_wisps", "frame", "fps", "release", "impact", "end", "distance"), &NemsisPyroCinderCast::sample_wisps);
    ClassDB::bind_method(D_METHOD("sample_embers", "frame", "fps", "release", "impact", "end", "distance"), &NemsisPyroCinderCast::sample_embers);
    ClassDB::bind_method(D_METHOD("sample_smoke", "frame", "fps", "release", "impact", "end", "distance"), &NemsisPyroCinderCast::sample_smoke);
    ClassDB::bind_method(D_METHOD("sample_launch", "frame", "fps", "release", "impact", "end", "distance"), &NemsisPyroCinderCast::sample_launch);
    ClassDB::bind_method(D_METHOD("sample_floor", "frame", "fps", "release", "impact", "end", "distance"), &NemsisPyroCinderCast::sample_floor);
    ClassDB::bind_method(D_METHOD("sample_rings", "frame", "fps", "release", "impact", "end", "distance"), &NemsisPyroCinderCast::sample_rings);
    ClassDB::bind_method(D_METHOD("sample_scorch", "frame", "fps", "release", "impact", "end", "distance"), &NemsisPyroCinderCast::sample_scorch);
    ClassDB::bind_method(D_METHOD("sample_sparks", "frame", "fps", "release", "impact", "end", "distance"), &NemsisPyroCinderCast::sample_sparks);
    ClassDB::bind_method(D_METHOD("sample_lights", "frame", "fps", "release", "impact", "end", "distance"), &NemsisPyroCinderCast::sample_lights);
}

PackedFloat32Array NemsisPyroCinderCast::sample_charge(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisPyroTiming t = make_timing(fps, release, impact, end);
    const int total = NEMSIS_PYRO_CHARGE_RINGS * NEMSIS_PYRO_CHARGE_POINTS;
    NemsisPyroPoint items[NEMSIS_PYRO_CHARGE_RINGS * NEMSIS_PYRO_CHARGE_POINTS];
    if (!nemsis_pyro_charge(&t, frame, distance, items, NEMSIS_PYRO_CHARGE_RINGS, NEMSIS_PYRO_CHARGE_POINTS)) return PackedFloat32Array();
    return points_to_array(items, total);
}

PackedFloat32Array NemsisPyroCinderCast::sample_motes(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisPyroTiming t = make_timing(fps, release, impact, end);
    NemsisPyroParticle items[NEMSIS_PYRO_MOTES];
    if (!nemsis_pyro_motes(&t, frame, distance, items, NEMSIS_PYRO_MOTES)) return PackedFloat32Array();
    return particles_to_array(items, NEMSIS_PYRO_MOTES);
}

PackedFloat32Array NemsisPyroCinderCast::sample_bolt(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisPyroTiming t = make_timing(fps, release, impact, end);
    const int total = 2 * NEMSIS_PYRO_BOLT_COLUMNS;
    NemsisPyroPoint items[2 * NEMSIS_PYRO_BOLT_COLUMNS];
    if (!nemsis_pyro_bolt(&t, frame, distance, items, NEMSIS_PYRO_BOLT_COLUMNS)) return PackedFloat32Array();
    return points_to_array(items, total);
}

PackedFloat32Array NemsisPyroCinderCast::sample_wisps(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisPyroTiming t = make_timing(fps, release, impact, end);
    NemsisPyroParticle items[NEMSIS_PYRO_WISPS];
    if (!nemsis_pyro_wisps(&t, frame, distance, items, NEMSIS_PYRO_WISPS)) return PackedFloat32Array();
    return particles_to_array(items, NEMSIS_PYRO_WISPS);
}

PackedFloat32Array NemsisPyroCinderCast::sample_embers(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisPyroTiming t = make_timing(fps, release, impact, end);
    NemsisPyroParticle items[NEMSIS_PYRO_EMBERS];
    if (!nemsis_pyro_embers(&t, frame, distance, items, NEMSIS_PYRO_EMBERS)) return PackedFloat32Array();
    return particles_to_array(items, NEMSIS_PYRO_EMBERS);
}

PackedFloat32Array NemsisPyroCinderCast::sample_smoke(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisPyroTiming t = make_timing(fps, release, impact, end);
    NemsisPyroParticle items[NEMSIS_PYRO_SMOKE];
    if (!nemsis_pyro_smoke(&t, frame, distance, items, NEMSIS_PYRO_SMOKE)) return PackedFloat32Array();
    return particles_to_array(items, NEMSIS_PYRO_SMOKE);
}

PackedFloat32Array NemsisPyroCinderCast::sample_launch(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisPyroTiming t = make_timing(fps, release, impact, end);
    NemsisPyroShard items[NEMSIS_PYRO_LAUNCH];
    if (!nemsis_pyro_launch(&t, frame, distance, items, NEMSIS_PYRO_LAUNCH)) return PackedFloat32Array();
    return shards_to_array(items, NEMSIS_PYRO_LAUNCH);
}

PackedFloat32Array NemsisPyroCinderCast::sample_floor(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisPyroTiming t = make_timing(fps, release, impact, end);
    const int total = NEMSIS_PYRO_FLOOR_RINGS * NEMSIS_PYRO_FLOOR_POINTS;
    NemsisPyroPoint items[NEMSIS_PYRO_FLOOR_RINGS * NEMSIS_PYRO_FLOOR_POINTS];
    if (!nemsis_pyro_floor(&t, frame, distance, items, NEMSIS_PYRO_FLOOR_RINGS, NEMSIS_PYRO_FLOOR_POINTS)) return PackedFloat32Array();
    return points_to_array(items, total);
}

PackedFloat32Array NemsisPyroCinderCast::sample_rings(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisPyroTiming t = make_timing(fps, release, impact, end);
    const int total = NEMSIS_PYRO_IMPACT_RINGS * NEMSIS_PYRO_IMPACT_POINTS;
    NemsisPyroPoint items[NEMSIS_PYRO_IMPACT_RINGS * NEMSIS_PYRO_IMPACT_POINTS];
    if (!nemsis_pyro_rings(&t, frame, distance, items, NEMSIS_PYRO_IMPACT_RINGS, NEMSIS_PYRO_IMPACT_POINTS)) return PackedFloat32Array();
    return points_to_array(items, total);
}

PackedFloat32Array NemsisPyroCinderCast::sample_scorch(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisPyroTiming t = make_timing(fps, release, impact, end);
    NemsisPyroPoint items[NEMSIS_PYRO_SCORCH_POINTS];
    if (!nemsis_pyro_scorch(&t, frame, distance, items, NEMSIS_PYRO_SCORCH_POINTS)) return PackedFloat32Array();
    return points_to_array(items, NEMSIS_PYRO_SCORCH_POINTS);
}

PackedFloat32Array NemsisPyroCinderCast::sample_sparks(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisPyroTiming t = make_timing(fps, release, impact, end);
    NemsisPyroShard items[NEMSIS_PYRO_SPARKS];
    if (!nemsis_pyro_sparks(&t, frame, distance, items, NEMSIS_PYRO_SPARKS)) return PackedFloat32Array();
    return shards_to_array(items, NEMSIS_PYRO_SPARKS);
}

PackedFloat32Array NemsisPyroCinderCast::sample_lights(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisPyroTiming t = make_timing(fps, release, impact, end);
    NemsisPyroLight items[NEMSIS_PYRO_LIGHTS];
    if (!nemsis_pyro_lights(&t, frame, distance, items, NEMSIS_PYRO_LIGHTS)) return PackedFloat32Array();
    return lights_to_array(items, NEMSIS_PYRO_LIGHTS);
}

} // namespace godot
