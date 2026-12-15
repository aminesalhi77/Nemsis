#include "aqua_tidal_surge_node.h"
#include "aqua_tidal_surge.h"
#include <godot_cpp/core/class_db.hpp>

namespace godot {

// Build the timing struct from the authored clip. Fields are passed by name so
// GDScript cannot silently reorder them.
static NemsisAquaTiming make_timing(double fps, double release, double impact, double end) {
    NemsisAquaTiming t;
    t.fps = fps;
    t.release = release;
    t.impact = impact;
    t.end = end;
    return t;
}

// Point layout: x, y, width, alpha.
static PackedFloat32Array points_to_array(const NemsisAquaPoint *items, int count) {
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
static PackedFloat32Array shards_to_array(const NemsisAquaShard *items, int count) {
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
static PackedFloat32Array particles_to_array(const NemsisAquaParticle *items, int count) {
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
static PackedFloat32Array lights_to_array(const NemsisAquaLight *items, int count) {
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

void NemsisAquaTidalSurge::_bind_methods() {
    ClassDB::bind_method(D_METHOD("sample_charge", "frame", "fps", "release", "impact", "end", "distance"), &NemsisAquaTidalSurge::sample_charge);
    ClassDB::bind_method(D_METHOD("sample_orbit", "frame", "fps", "release", "impact", "end", "distance"), &NemsisAquaTidalSurge::sample_orbit);
    ClassDB::bind_method(D_METHOD("sample_body", "frame", "fps", "release", "impact", "end", "distance"), &NemsisAquaTidalSurge::sample_body);
    ClassDB::bind_method(D_METHOD("sample_crests", "frame", "fps", "release", "impact", "end", "distance"), &NemsisAquaTidalSurge::sample_crests);
    ClassDB::bind_method(D_METHOD("sample_foam", "frame", "fps", "release", "impact", "end", "distance"), &NemsisAquaTidalSurge::sample_foam);
    ClassDB::bind_method(D_METHOD("sample_droplets", "frame", "fps", "release", "impact", "end", "distance"), &NemsisAquaTidalSurge::sample_droplets);
    ClassDB::bind_method(D_METHOD("sample_bubbles", "frame", "fps", "release", "impact", "end", "distance"), &NemsisAquaTidalSurge::sample_bubbles);
    ClassDB::bind_method(D_METHOD("sample_ripples", "frame", "fps", "release", "impact", "end", "distance"), &NemsisAquaTidalSurge::sample_ripples);
    ClassDB::bind_method(D_METHOD("sample_splash", "frame", "fps", "release", "impact", "end", "distance"), &NemsisAquaTidalSurge::sample_splash);
    ClassDB::bind_method(D_METHOD("sample_rings", "frame", "fps", "release", "impact", "end", "distance"), &NemsisAquaTidalSurge::sample_rings);
    ClassDB::bind_method(D_METHOD("sample_lights", "frame", "fps", "release", "impact", "end", "distance"), &NemsisAquaTidalSurge::sample_lights);
}

PackedFloat32Array NemsisAquaTidalSurge::sample_charge(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisAquaTiming t = make_timing(fps, release, impact, end);
    const int total = NEMSIS_AQUA_CHARGE_RINGS * NEMSIS_AQUA_CHARGE_POINTS;
    NemsisAquaPoint items[NEMSIS_AQUA_CHARGE_RINGS * NEMSIS_AQUA_CHARGE_POINTS];
    if (!nemsis_aqua_charge(&t, frame, distance, items, NEMSIS_AQUA_CHARGE_RINGS, NEMSIS_AQUA_CHARGE_POINTS)) return PackedFloat32Array();
    return points_to_array(items, total);
}

PackedFloat32Array NemsisAquaTidalSurge::sample_orbit(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisAquaTiming t = make_timing(fps, release, impact, end);
    NemsisAquaParticle items[NEMSIS_AQUA_ORBIT];
    if (!nemsis_aqua_orbit(&t, frame, distance, items, NEMSIS_AQUA_ORBIT)) return PackedFloat32Array();
    return particles_to_array(items, NEMSIS_AQUA_ORBIT);
}

PackedFloat32Array NemsisAquaTidalSurge::sample_body(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisAquaTiming t = make_timing(fps, release, impact, end);
    const int total = 2 * NEMSIS_AQUA_BODY_COLUMNS;
    NemsisAquaPoint items[2 * NEMSIS_AQUA_BODY_COLUMNS];
    if (!nemsis_aqua_body(&t, frame, distance, items, NEMSIS_AQUA_BODY_COLUMNS)) return PackedFloat32Array();
    return points_to_array(items, total);
}

PackedFloat32Array NemsisAquaTidalSurge::sample_crests(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisAquaTiming t = make_timing(fps, release, impact, end);
    const int total = NEMSIS_AQUA_CREST_LINES * NEMSIS_AQUA_CREST_POINTS;
    NemsisAquaPoint items[NEMSIS_AQUA_CREST_LINES * NEMSIS_AQUA_CREST_POINTS];
    if (!nemsis_aqua_crests(&t, frame, distance, items, NEMSIS_AQUA_CREST_LINES, NEMSIS_AQUA_CREST_POINTS)) return PackedFloat32Array();
    return points_to_array(items, total);
}

PackedFloat32Array NemsisAquaTidalSurge::sample_foam(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisAquaTiming t = make_timing(fps, release, impact, end);
    NemsisAquaParticle items[NEMSIS_AQUA_FOAM];
    if (!nemsis_aqua_foam(&t, frame, distance, items, NEMSIS_AQUA_FOAM)) return PackedFloat32Array();
    return particles_to_array(items, NEMSIS_AQUA_FOAM);
}

PackedFloat32Array NemsisAquaTidalSurge::sample_droplets(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisAquaTiming t = make_timing(fps, release, impact, end);
    NemsisAquaShard items[NEMSIS_AQUA_DROPLETS];
    if (!nemsis_aqua_droplets(&t, frame, distance, items, NEMSIS_AQUA_DROPLETS)) return PackedFloat32Array();
    return shards_to_array(items, NEMSIS_AQUA_DROPLETS);
}

PackedFloat32Array NemsisAquaTidalSurge::sample_bubbles(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisAquaTiming t = make_timing(fps, release, impact, end);
    NemsisAquaParticle items[NEMSIS_AQUA_BUBBLES];
    if (!nemsis_aqua_bubbles(&t, frame, distance, items, NEMSIS_AQUA_BUBBLES)) return PackedFloat32Array();
    return particles_to_array(items, NEMSIS_AQUA_BUBBLES);
}

PackedFloat32Array NemsisAquaTidalSurge::sample_ripples(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisAquaTiming t = make_timing(fps, release, impact, end);
    const int total = NEMSIS_AQUA_RIPPLE_RINGS * NEMSIS_AQUA_RIPPLE_POINTS;
    NemsisAquaPoint items[NEMSIS_AQUA_RIPPLE_RINGS * NEMSIS_AQUA_RIPPLE_POINTS];
    if (!nemsis_aqua_ripples(&t, frame, distance, items, NEMSIS_AQUA_RIPPLE_RINGS, NEMSIS_AQUA_RIPPLE_POINTS)) return PackedFloat32Array();
    return points_to_array(items, total);
}

PackedFloat32Array NemsisAquaTidalSurge::sample_splash(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisAquaTiming t = make_timing(fps, release, impact, end);
    NemsisAquaShard items[NEMSIS_AQUA_SPLASH];
    if (!nemsis_aqua_splash(&t, frame, distance, items, NEMSIS_AQUA_SPLASH)) return PackedFloat32Array();
    return shards_to_array(items, NEMSIS_AQUA_SPLASH);
}

PackedFloat32Array NemsisAquaTidalSurge::sample_rings(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisAquaTiming t = make_timing(fps, release, impact, end);
    const int total = NEMSIS_AQUA_IMPACT_RINGS * NEMSIS_AQUA_IMPACT_POINTS;
    NemsisAquaPoint items[NEMSIS_AQUA_IMPACT_RINGS * NEMSIS_AQUA_IMPACT_POINTS];
    if (!nemsis_aqua_rings(&t, frame, distance, items, NEMSIS_AQUA_IMPACT_RINGS, NEMSIS_AQUA_IMPACT_POINTS)) return PackedFloat32Array();
    return points_to_array(items, total);
}

PackedFloat32Array NemsisAquaTidalSurge::sample_lights(double frame, double fps, double release, double impact, double end, double distance) const {
    NemsisAquaTiming t = make_timing(fps, release, impact, end);
    NemsisAquaLight items[NEMSIS_AQUA_LIGHTS];
    if (!nemsis_aqua_lights(&t, frame, distance, items, NEMSIS_AQUA_LIGHTS)) return PackedFloat32Array();
    return lights_to_array(items, NEMSIS_AQUA_LIGHTS);
}

} // namespace godot
