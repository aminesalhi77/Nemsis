#include "terra_faultline_slam_node.h"
#include "terra_faultline_slam.h"
#include <godot_cpp/core/class_db.hpp>

namespace godot {

// Build the timing struct from the authored clip. Fields are passed by name so
// GDScript cannot silently reorder them.
static NemsisTerraTiming make_timing(double fps, double release, double impact, double end) {
    NemsisTerraTiming t;
    t.fps = fps;
    t.release = release;
    t.impact = impact;
    t.end = end;
    return t;
}

// Point layout: x, y, width, alpha.
static PackedFloat32Array points_to_array(const NemsisTerraPoint *items, int count) {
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
static PackedFloat32Array shards_to_array(const NemsisTerraShard *items, int count) {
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
static PackedFloat32Array particles_to_array(const NemsisTerraParticle *items, int count) {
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
static PackedFloat32Array lights_to_array(const NemsisTerraLight *items, int count) {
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

void NemsisTerraFaultlineSlam::_bind_methods() {
    ClassDB::bind_method(D_METHOD("sample_fissures", "frame", "fps", "release", "impact", "end", "distance"), &NemsisTerraFaultlineSlam::sample_fissures);
    ClassDB::bind_method(D_METHOD("sample_ridge", "frame", "fps", "release", "impact", "end", "distance"), &NemsisTerraFaultlineSlam::sample_ridge);
    ClassDB::bind_method(D_METHOD("sample_chunks", "frame", "fps", "release", "impact", "end", "distance"), &NemsisTerraFaultlineSlam::sample_chunks);
    ClassDB::bind_method(D_METHOD("sample_teeth", "frame", "fps", "release", "impact", "end", "distance"), &NemsisTerraFaultlineSlam::sample_teeth);
    ClassDB::bind_method(D_METHOD("sample_dust", "frame", "fps", "release", "impact", "end", "distance"), &NemsisTerraFaultlineSlam::sample_dust);
    ClassDB::bind_method(D_METHOD("sample_shock", "frame", "fps", "release", "impact", "end", "distance"), &NemsisTerraFaultlineSlam::sample_shock);
    ClassDB::bind_method(D_METHOD("sample_lights", "frame", "fps", "release", "impact", "end", "distance"), &NemsisTerraFaultlineSlam::sample_lights);
}

PackedFloat32Array NemsisTerraFaultlineSlam::sample_fissures(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisTerraTiming t = make_timing(fps, release, impact, end);
    const int total = NEMSIS_TERRA_FISSURE_LINES * NEMSIS_TERRA_FISSURE_POINTS;
    NemsisTerraPoint items[NEMSIS_TERRA_FISSURE_LINES * NEMSIS_TERRA_FISSURE_POINTS];
    if (!nemsis_terra_fissures(&t, frame, distance, items, NEMSIS_TERRA_FISSURE_LINES, NEMSIS_TERRA_FISSURE_POINTS)) return PackedFloat32Array();
    return points_to_array(items, total);
}

PackedFloat32Array NemsisTerraFaultlineSlam::sample_ridge(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisTerraTiming t = make_timing(fps, release, impact, end);
    NemsisTerraPoint items[NEMSIS_TERRA_RIDGE_POINTS];
    if (!nemsis_terra_ridge(&t, frame, distance, items, NEMSIS_TERRA_RIDGE_POINTS)) return PackedFloat32Array();
    return points_to_array(items, NEMSIS_TERRA_RIDGE_POINTS);
}

PackedFloat32Array NemsisTerraFaultlineSlam::sample_chunks(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisTerraTiming t = make_timing(fps, release, impact, end);
    NemsisTerraShard items[NEMSIS_TERRA_CHUNKS];
    if (!nemsis_terra_chunks(&t, frame, distance, items, NEMSIS_TERRA_CHUNKS)) return PackedFloat32Array();
    return shards_to_array(items, NEMSIS_TERRA_CHUNKS);
}

PackedFloat32Array NemsisTerraFaultlineSlam::sample_teeth(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisTerraTiming t = make_timing(fps, release, impact, end);
    NemsisTerraShard items[NEMSIS_TERRA_TEETH];
    if (!nemsis_terra_teeth(&t, frame, distance, items, NEMSIS_TERRA_TEETH)) return PackedFloat32Array();
    return shards_to_array(items, NEMSIS_TERRA_TEETH);
}

PackedFloat32Array NemsisTerraFaultlineSlam::sample_dust(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisTerraTiming t = make_timing(fps, release, impact, end);
    NemsisTerraParticle items[NEMSIS_TERRA_DUST];
    if (!nemsis_terra_dust(&t, frame, distance, items, NEMSIS_TERRA_DUST)) return PackedFloat32Array();
    return particles_to_array(items, NEMSIS_TERRA_DUST);
}

PackedFloat32Array NemsisTerraFaultlineSlam::sample_shock(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisTerraTiming t = make_timing(fps, release, impact, end);
    const int total = NEMSIS_TERRA_SHOCK_RINGS * NEMSIS_TERRA_SHOCK_POINTS;
    NemsisTerraPoint items[NEMSIS_TERRA_SHOCK_RINGS * NEMSIS_TERRA_SHOCK_POINTS];
    if (!nemsis_terra_shock(&t, frame, distance, items, NEMSIS_TERRA_SHOCK_RINGS, NEMSIS_TERRA_SHOCK_POINTS)) return PackedFloat32Array();
    return points_to_array(items, total);
}

PackedFloat32Array NemsisTerraFaultlineSlam::sample_lights(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisTerraTiming t = make_timing(fps, release, impact, end);
    NemsisTerraLight items[NEMSIS_TERRA_LIGHTS];
    if (!nemsis_terra_lights(&t, frame, distance, items, NEMSIS_TERRA_LIGHTS)) return PackedFloat32Array();
    return lights_to_array(items, NEMSIS_TERRA_LIGHTS);
}

} // namespace godot
