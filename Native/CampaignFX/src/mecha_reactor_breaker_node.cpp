#include "mecha_reactor_breaker_node.h"
#include "mecha_reactor_breaker.h"
#include <godot_cpp/core/class_db.hpp>

namespace godot {

// Build the timing struct from the authored clip. Fields are passed by name so
// GDScript cannot silently reorder them.
static NemsisMechaTiming make_timing(double fps, double launch, double trail_start, double trail_end, double impact, double end) {
    NemsisMechaTiming t;
    t.fps = fps;
    t.launch = launch;
    t.trail_start = trail_start;
    t.trail_end = trail_end;
    t.impact = impact;
    t.end = end;
    return t;
}

// Point layout: x, y, width, alpha.
static PackedFloat32Array points_to_array(const NemsisMechaPoint *items, int count) {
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
static PackedFloat32Array shards_to_array(const NemsisMechaShard *items, int count) {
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
static PackedFloat32Array particles_to_array(const NemsisMechaParticle *items, int count) {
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
static PackedFloat32Array lights_to_array(const NemsisMechaLight *items, int count) {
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

void NemsisMechaReactorBreaker::_bind_methods() {
    ClassDB::bind_method(D_METHOD("sample_charge", "frame", "fps", "launch", "trail_start", "trail_end", "impact", "end", "distance"), &NemsisMechaReactorBreaker::sample_charge);
    ClassDB::bind_method(D_METHOD("sample_bolts", "frame", "fps", "launch", "trail_start", "trail_end", "impact", "end", "distance"), &NemsisMechaReactorBreaker::sample_bolts);
    ClassDB::bind_method(D_METHOD("sample_rings", "frame", "fps", "launch", "trail_start", "trail_end", "impact", "end", "distance"), &NemsisMechaReactorBreaker::sample_rings);
    ClassDB::bind_method(D_METHOD("sample_trail", "frame", "fps", "launch", "trail_start", "trail_end", "impact", "end", "distance"), &NemsisMechaReactorBreaker::sample_trail);
    ClassDB::bind_method(D_METHOD("sample_drive", "frame", "fps", "launch", "trail_start", "trail_end", "impact", "end", "distance"), &NemsisMechaReactorBreaker::sample_drive);
    ClassDB::bind_method(D_METHOD("sample_contact_rings", "frame", "fps", "launch", "trail_start", "trail_end", "impact", "end", "distance"), &NemsisMechaReactorBreaker::sample_contact_rings);
    ClassDB::bind_method(D_METHOD("sample_diamonds", "frame", "fps", "launch", "trail_start", "trail_end", "impact", "end", "distance"), &NemsisMechaReactorBreaker::sample_diamonds);
    ClassDB::bind_method(D_METHOD("sample_impact_arcs", "frame", "fps", "launch", "trail_start", "trail_end", "impact", "end", "distance"), &NemsisMechaReactorBreaker::sample_impact_arcs);
    ClassDB::bind_method(D_METHOD("sample_sparks", "frame", "fps", "launch", "trail_start", "trail_end", "impact", "end", "distance"), &NemsisMechaReactorBreaker::sample_sparks);
    ClassDB::bind_method(D_METHOD("sample_lights", "frame", "fps", "launch", "trail_start", "trail_end", "impact", "end", "distance"), &NemsisMechaReactorBreaker::sample_lights);
}

PackedFloat32Array NemsisMechaReactorBreaker::sample_charge(double frame, double fps, double launch, double trail_start, double trail_end, double impact, double end, double distance) const {
    NemsisMechaTiming t = make_timing(fps, launch, trail_start, trail_end, impact, end);
    NemsisMechaPoint items[NEMSIS_MECHA_CHARGE_ARCS * NEMSIS_MECHA_CHARGE_POINTS];
    if (!nemsis_mecha_charge(&t, frame, distance, items, NEMSIS_MECHA_CHARGE_ARCS, NEMSIS_MECHA_CHARGE_POINTS)) return PackedFloat32Array();
    return points_to_array(items, NEMSIS_MECHA_CHARGE_ARCS * NEMSIS_MECHA_CHARGE_POINTS);
}

PackedFloat32Array NemsisMechaReactorBreaker::sample_bolts(double frame, double fps, double launch, double trail_start, double trail_end, double impact, double end, double distance) const {
    NemsisMechaTiming t = make_timing(fps, launch, trail_start, trail_end, impact, end);
    NemsisMechaPoint items[NEMSIS_MECHA_BOLTS * NEMSIS_MECHA_BOLT_POINTS];
    if (!nemsis_mecha_bolts(&t, frame, distance, items, NEMSIS_MECHA_BOLTS, NEMSIS_MECHA_BOLT_POINTS)) return PackedFloat32Array();
    return points_to_array(items, NEMSIS_MECHA_BOLTS * NEMSIS_MECHA_BOLT_POINTS);
}

PackedFloat32Array NemsisMechaReactorBreaker::sample_rings(double frame, double fps, double launch, double trail_start, double trail_end, double impact, double end, double distance) const {
    NemsisMechaTiming t = make_timing(fps, launch, trail_start, trail_end, impact, end);
    NemsisMechaPoint items[NEMSIS_MECHA_LAUNCH_RINGS * NEMSIS_MECHA_RING_POINTS];
    if (!nemsis_mecha_rings(&t, frame, distance, items, NEMSIS_MECHA_LAUNCH_RINGS, NEMSIS_MECHA_RING_POINTS)) return PackedFloat32Array();
    return points_to_array(items, NEMSIS_MECHA_LAUNCH_RINGS * NEMSIS_MECHA_RING_POINTS);
}

PackedFloat32Array NemsisMechaReactorBreaker::sample_trail(double frame, double fps, double launch, double trail_start, double trail_end, double impact, double end, double distance) const {
    NemsisMechaTiming t = make_timing(fps, launch, trail_start, trail_end, impact, end);
    NemsisMechaShard items[NEMSIS_MECHA_TRAIL];
    if (!nemsis_mecha_trail(&t, frame, distance, items, NEMSIS_MECHA_TRAIL)) return PackedFloat32Array();
    return shards_to_array(items, NEMSIS_MECHA_TRAIL);
}

PackedFloat32Array NemsisMechaReactorBreaker::sample_drive(double frame, double fps, double launch, double trail_start, double trail_end, double impact, double end, double distance) const {
    NemsisMechaTiming t = make_timing(fps, launch, trail_start, trail_end, impact, end);
    NemsisMechaPoint items[NEMSIS_MECHA_DRIVE_ARCS * NEMSIS_MECHA_DRIVE_POINTS];
    if (!nemsis_mecha_drive(&t, frame, distance, items, NEMSIS_MECHA_DRIVE_ARCS, NEMSIS_MECHA_DRIVE_POINTS)) return PackedFloat32Array();
    return points_to_array(items, NEMSIS_MECHA_DRIVE_ARCS * NEMSIS_MECHA_DRIVE_POINTS);
}

PackedFloat32Array NemsisMechaReactorBreaker::sample_contact_rings(double frame, double fps, double launch, double trail_start, double trail_end, double impact, double end, double distance) const {
    NemsisMechaTiming t = make_timing(fps, launch, trail_start, trail_end, impact, end);
    NemsisMechaPoint items[NEMSIS_MECHA_CONTACT_RINGS * NEMSIS_MECHA_CONTACT_POINTS];
    if (!nemsis_mecha_contact_rings(&t, frame, distance, items, NEMSIS_MECHA_CONTACT_RINGS, NEMSIS_MECHA_CONTACT_POINTS)) return PackedFloat32Array();
    return points_to_array(items, NEMSIS_MECHA_CONTACT_RINGS * NEMSIS_MECHA_CONTACT_POINTS);
}

PackedFloat32Array NemsisMechaReactorBreaker::sample_diamonds(double frame, double fps, double launch, double trail_start, double trail_end, double impact, double end, double distance) const {
    NemsisMechaTiming t = make_timing(fps, launch, trail_start, trail_end, impact, end);
    NemsisMechaParticle items[NEMSIS_MECHA_DIAMONDS];
    if (!nemsis_mecha_diamonds(&t, frame, distance, items, NEMSIS_MECHA_DIAMONDS)) return PackedFloat32Array();
    return particles_to_array(items, NEMSIS_MECHA_DIAMONDS);
}

PackedFloat32Array NemsisMechaReactorBreaker::sample_impact_arcs(double frame, double fps, double launch, double trail_start, double trail_end, double impact, double end, double distance) const {
    NemsisMechaTiming t = make_timing(fps, launch, trail_start, trail_end, impact, end);
    NemsisMechaPoint items[NEMSIS_MECHA_IMPACT_ARCS * NEMSIS_MECHA_IMPACT_POINTS];
    if (!nemsis_mecha_impact_arcs(&t, frame, distance, items, NEMSIS_MECHA_IMPACT_ARCS, NEMSIS_MECHA_IMPACT_POINTS)) return PackedFloat32Array();
    return points_to_array(items, NEMSIS_MECHA_IMPACT_ARCS * NEMSIS_MECHA_IMPACT_POINTS);
}

PackedFloat32Array NemsisMechaReactorBreaker::sample_sparks(double frame, double fps, double launch, double trail_start, double trail_end, double impact, double end, double distance) const {
    NemsisMechaTiming t = make_timing(fps, launch, trail_start, trail_end, impact, end);
    NemsisMechaShard items[NEMSIS_MECHA_SPARKS];
    if (!nemsis_mecha_sparks(&t, frame, distance, items, NEMSIS_MECHA_SPARKS)) return PackedFloat32Array();
    return shards_to_array(items, NEMSIS_MECHA_SPARKS);
}

PackedFloat32Array NemsisMechaReactorBreaker::sample_lights(double frame, double fps, double launch, double trail_start, double trail_end, double impact, double end, double distance) const {
    NemsisMechaTiming t = make_timing(fps, launch, trail_start, trail_end, impact, end);
    NemsisMechaLight items[NEMSIS_MECHA_LIGHTS];
    if (!nemsis_mecha_lights(&t, frame, distance, items, NEMSIS_MECHA_LIGHTS)) return PackedFloat32Array();
    return lights_to_array(items, NEMSIS_MECHA_LIGHTS);
}

} // namespace godot
