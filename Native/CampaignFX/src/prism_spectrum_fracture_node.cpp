#include "prism_spectrum_fracture_node.h"
#include "prism_spectrum_fracture.h"
#include <godot_cpp/core/class_db.hpp>

namespace godot {

// Build the timing struct from the authored clip. Fields are passed by name so
// GDScript cannot silently reorder them.
static NemsisPrismTiming make_timing(double fps, double release, double impact, double end) {
    NemsisPrismTiming t;
    t.fps = fps;
    t.release = release;
    t.impact = impact;
    t.end = end;
    return t;
}

// Point layout: x, y, width, alpha.
static PackedFloat32Array points_to_array(const NemsisPrismPoint *items, int count) {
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

// Particle layout: x, y, alpha, size, hue.
static PackedFloat32Array particles_to_array(const NemsisPrismParticle *items, int count) {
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

// Shard layout: x, y, angle, length, alpha.
static PackedFloat32Array shards_to_array(const NemsisPrismShard *items, int count) {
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

// Light layout: x, y, strength, diameter, hue.
static PackedFloat32Array lights_to_array(const NemsisPrismLight *items, int count) {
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

void NemsisPrismSpectrumFracture::_bind_methods() {
    ClassDB::bind_method(D_METHOD("sample_crystal", "frame", "fps", "release", "impact", "end", "distance"), &NemsisPrismSpectrumFracture::sample_crystal);
    ClassDB::bind_method(D_METHOD("sample_motes", "frame", "fps", "release", "impact", "end", "distance"), &NemsisPrismSpectrumFracture::sample_motes);
    ClassDB::bind_method(D_METHOD("sample_bands", "frame", "fps", "release", "impact", "end", "distance"), &NemsisPrismSpectrumFracture::sample_bands);
    ClassDB::bind_method(D_METHOD("sample_core", "frame", "fps", "release", "impact", "end", "distance"), &NemsisPrismSpectrumFracture::sample_core);
    ClassDB::bind_method(D_METHOD("sample_riders", "frame", "fps", "release", "impact", "end", "distance"), &NemsisPrismSpectrumFracture::sample_riders);
    ClassDB::bind_method(D_METHOD("sample_glints", "frame", "fps", "release", "impact", "end", "distance"), &NemsisPrismSpectrumFracture::sample_glints);
    ClassDB::bind_method(D_METHOD("sample_shafts", "frame", "fps", "release", "impact", "end", "distance"), &NemsisPrismSpectrumFracture::sample_shafts);
    ClassDB::bind_method(D_METHOD("sample_burst", "frame", "fps", "release", "impact", "end", "distance"), &NemsisPrismSpectrumFracture::sample_burst);
    ClassDB::bind_method(D_METHOD("sample_rings", "frame", "fps", "release", "impact", "end", "distance"), &NemsisPrismSpectrumFracture::sample_rings);
    ClassDB::bind_method(D_METHOD("sample_flares", "frame", "fps", "release", "impact", "end", "distance"), &NemsisPrismSpectrumFracture::sample_flares);
    ClassDB::bind_method(D_METHOD("sample_caustic", "frame", "fps", "release", "impact", "end", "distance"), &NemsisPrismSpectrumFracture::sample_caustic);
    ClassDB::bind_method(D_METHOD("sample_lights", "frame", "fps", "release", "impact", "end", "distance"), &NemsisPrismSpectrumFracture::sample_lights);
}

PackedFloat32Array NemsisPrismSpectrumFracture::sample_crystal(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisPrismTiming t = make_timing(fps, release, impact, end);
    NemsisPrismPoint items[NEMSIS_PRISM_CRYSTAL_VERTS];
    if (!nemsis_prism_crystal(&t, frame, distance, items, NEMSIS_PRISM_CRYSTAL_VERTS)) return PackedFloat32Array();
    return points_to_array(items, NEMSIS_PRISM_CRYSTAL_VERTS);
}

PackedFloat32Array NemsisPrismSpectrumFracture::sample_motes(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisPrismTiming t = make_timing(fps, release, impact, end);
    NemsisPrismParticle items[NEMSIS_PRISM_MOTES];
    if (!nemsis_prism_motes(&t, frame, distance, items, NEMSIS_PRISM_MOTES)) return PackedFloat32Array();
    return particles_to_array(items, NEMSIS_PRISM_MOTES);
}

PackedFloat32Array NemsisPrismSpectrumFracture::sample_bands(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisPrismTiming t = make_timing(fps, release, impact, end);
    const int total = NEMSIS_PRISM_BANDS * NEMSIS_PRISM_BAND_POINTS;
    NemsisPrismPoint items[NEMSIS_PRISM_BANDS * NEMSIS_PRISM_BAND_POINTS];
    if (!nemsis_prism_bands(&t, frame, distance, items, NEMSIS_PRISM_BANDS, NEMSIS_PRISM_BAND_POINTS)) return PackedFloat32Array();
    return points_to_array(items, total);
}

PackedFloat32Array NemsisPrismSpectrumFracture::sample_core(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisPrismTiming t = make_timing(fps, release, impact, end);
    NemsisPrismPoint items[NEMSIS_PRISM_CORE_POINTS];
    if (!nemsis_prism_core(&t, frame, distance, items, NEMSIS_PRISM_CORE_POINTS)) return PackedFloat32Array();
    return points_to_array(items, NEMSIS_PRISM_CORE_POINTS);
}

PackedFloat32Array NemsisPrismSpectrumFracture::sample_riders(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisPrismTiming t = make_timing(fps, release, impact, end);
    NemsisPrismShard items[NEMSIS_PRISM_RIDERS];
    if (!nemsis_prism_riders(&t, frame, distance, items, NEMSIS_PRISM_RIDERS)) return PackedFloat32Array();
    return shards_to_array(items, NEMSIS_PRISM_RIDERS);
}

PackedFloat32Array NemsisPrismSpectrumFracture::sample_glints(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisPrismTiming t = make_timing(fps, release, impact, end);
    NemsisPrismParticle items[NEMSIS_PRISM_GLINTS];
    if (!nemsis_prism_glints(&t, frame, distance, items, NEMSIS_PRISM_GLINTS)) return PackedFloat32Array();
    return particles_to_array(items, NEMSIS_PRISM_GLINTS);
}

PackedFloat32Array NemsisPrismSpectrumFracture::sample_shafts(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisPrismTiming t = make_timing(fps, release, impact, end);
    NemsisPrismShard items[NEMSIS_PRISM_SHAFTS];
    if (!nemsis_prism_shafts(&t, frame, distance, items, NEMSIS_PRISM_SHAFTS)) return PackedFloat32Array();
    return shards_to_array(items, NEMSIS_PRISM_SHAFTS);
}

PackedFloat32Array NemsisPrismSpectrumFracture::sample_burst(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisPrismTiming t = make_timing(fps, release, impact, end);
    NemsisPrismParticle items[NEMSIS_PRISM_BURST];
    if (!nemsis_prism_burst(&t, frame, distance, items, NEMSIS_PRISM_BURST)) return PackedFloat32Array();
    return particles_to_array(items, NEMSIS_PRISM_BURST);
}

PackedFloat32Array NemsisPrismSpectrumFracture::sample_rings(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisPrismTiming t = make_timing(fps, release, impact, end);
    const int total = NEMSIS_PRISM_RINGS * NEMSIS_PRISM_RING_POINTS;
    NemsisPrismPoint items[NEMSIS_PRISM_RINGS * NEMSIS_PRISM_RING_POINTS];
    if (!nemsis_prism_rings(&t, frame, distance, items, NEMSIS_PRISM_RINGS, NEMSIS_PRISM_RING_POINTS)) return PackedFloat32Array();
    return points_to_array(items, total);
}

PackedFloat32Array NemsisPrismSpectrumFracture::sample_flares(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisPrismTiming t = make_timing(fps, release, impact, end);
    NemsisPrismShard items[NEMSIS_PRISM_FLARES];
    if (!nemsis_prism_flares(&t, frame, distance, items, NEMSIS_PRISM_FLARES)) return PackedFloat32Array();
    return shards_to_array(items, NEMSIS_PRISM_FLARES);
}

PackedFloat32Array NemsisPrismSpectrumFracture::sample_caustic(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisPrismTiming t = make_timing(fps, release, impact, end);
    const int total = NEMSIS_PRISM_CAUSTIC_LINES * NEMSIS_PRISM_CAUSTIC_POINTS;
    NemsisPrismPoint items[NEMSIS_PRISM_CAUSTIC_LINES * NEMSIS_PRISM_CAUSTIC_POINTS];
    if (!nemsis_prism_caustic(&t, frame, distance, items, NEMSIS_PRISM_CAUSTIC_LINES, NEMSIS_PRISM_CAUSTIC_POINTS)) return PackedFloat32Array();
    return points_to_array(items, total);
}

PackedFloat32Array NemsisPrismSpectrumFracture::sample_lights(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisPrismTiming t = make_timing(fps, release, impact, end);
    NemsisPrismLight items[NEMSIS_PRISM_LIGHTS];
    if (!nemsis_prism_lights(&t, frame, distance, items, NEMSIS_PRISM_LIGHTS)) return PackedFloat32Array();
    return lights_to_array(items, NEMSIS_PRISM_LIGHTS);
}

} // namespace godot
