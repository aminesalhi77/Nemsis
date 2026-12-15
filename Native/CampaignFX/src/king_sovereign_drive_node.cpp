#include "king_sovereign_drive_node.h"
#include "king_sovereign_drive.h"
#include <godot_cpp/core/class_db.hpp>

namespace godot {

// Build the timing struct from the authored clip. Fields are passed by name so
// GDScript cannot silently reorder them.
static NemsisDriveTiming make_timing(double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end) {
    NemsisDriveTiming t;
    t.fps = fps;
    t.travel_start = travel_start;
    t.impact = impact;
    t.recover = recover;
    t.trail_end = trail_end;
    t.return_end = return_end;
    t.end = end;
    return t;
}

// Layouts: points are x, y, width, alpha; particles are x, y, alpha, size;
// shards are x, y, angle, length, alpha.
static PackedFloat32Array points_to_array(const NemsisDrivePoint *items, int count) {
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

static PackedFloat32Array particles_to_array(const NemsisDriveParticle *items, int count) {
    PackedFloat32Array values;
    values.resize(count * 4);
    for (int i = 0; i < count; ++i) {
        const int base = i * 4;
        values.set(base, items[i].x);
        values.set(base + 1, items[i].y);
        values.set(base + 2, items[i].alpha);
        values.set(base + 3, items[i].size);
    }
    return values;
}

static PackedFloat32Array shards_to_array(const NemsisDriveShard *items, int count) {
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

void NemsisKingSovereignDrive::_bind_methods() {
    ClassDB::bind_method(D_METHOD("sample", "frame", "fps", "travel_start", "impact", "recover", "trail_end", "return_end", "end"), &NemsisKingSovereignDrive::sample);
    ClassDB::bind_method(D_METHOD("sample_reach", "frame", "fps", "travel_start", "impact", "recover", "trail_end", "return_end", "end"), &NemsisKingSovereignDrive::sample_reach);
    ClassDB::bind_method(D_METHOD("sample_lance", "frame", "fps", "travel_start", "impact", "recover", "trail_end", "return_end", "end", "distance"), &NemsisKingSovereignDrive::sample_lance);
    ClassDB::bind_method(D_METHOD("sample_sparks", "frame", "fps", "travel_start", "impact", "recover", "trail_end", "return_end", "end", "distance"), &NemsisKingSovereignDrive::sample_sparks);
    ClassDB::bind_method(D_METHOD("sample_embers", "frame", "fps", "travel_start", "impact", "recover", "trail_end", "return_end", "end", "distance"), &NemsisKingSovereignDrive::sample_embers);
    ClassDB::bind_method(D_METHOD("sample_dust", "frame", "fps", "travel_start", "impact", "recover", "trail_end", "return_end", "end", "distance"), &NemsisKingSovereignDrive::sample_dust);
    ClassDB::bind_method(D_METHOD("sample_motes", "frame", "fps", "travel_start", "impact", "recover", "trail_end", "return_end", "end", "distance"), &NemsisKingSovereignDrive::sample_motes);
    ClassDB::bind_method(D_METHOD("sample_ring", "frame", "fps", "travel_start", "impact", "recover", "trail_end", "return_end", "end", "distance"), &NemsisKingSovereignDrive::sample_ring);
    ClassDB::bind_method(D_METHOD("sample_filaments", "frame", "fps", "travel_start", "impact", "recover", "trail_end", "return_end", "end", "distance"), &NemsisKingSovereignDrive::sample_filaments);
    ClassDB::bind_method(D_METHOD("sample_whip", "frame", "fps", "travel_start", "impact", "recover", "trail_end", "return_end", "end", "distance"), &NemsisKingSovereignDrive::sample_whip);
    ClassDB::bind_method(D_METHOD("sample_afterglow", "frame", "fps", "travel_start", "impact", "recover", "trail_end", "return_end", "end", "distance"), &NemsisKingSovereignDrive::sample_afterglow);
    ClassDB::bind_method(D_METHOD("sample_shards", "frame", "fps", "travel_start", "impact", "recover", "trail_end", "return_end", "end", "distance"), &NemsisKingSovereignDrive::sample_shards);
    ClassDB::bind_method(D_METHOD("sample_arcs", "frame", "fps", "travel_start", "impact", "recover", "trail_end", "return_end", "end", "distance"), &NemsisKingSovereignDrive::sample_arcs);
    ClassDB::bind_method(D_METHOD("sample_beads", "frame", "fps", "travel_start", "impact", "recover", "trail_end", "return_end", "end", "distance"), &NemsisKingSovereignDrive::sample_beads);
    ClassDB::bind_method(D_METHOD("sample_scorch", "frame", "fps", "travel_start", "impact", "recover", "trail_end", "return_end", "end", "distance"), &NemsisKingSovereignDrive::sample_scorch);
    ClassDB::bind_method(D_METHOD("sample_rays", "frame", "fps", "travel_start", "impact", "recover", "trail_end", "return_end", "end", "distance"), &NemsisKingSovereignDrive::sample_rays);
}

// Order: gather, drive, contact, retract, ember, fade, flash.
PackedFloat32Array NemsisKingSovereignDrive::sample(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end) const {
    NemsisDriveTiming t = make_timing(fps, travel_start, impact, recover, trail_end, return_end, end);
    NemsisDrivePhase p;
    PackedFloat32Array values;
    if (!nemsis_drive_phase(&t, frame, &p)) return values;
    values.resize(7);
    values.set(0, p.gather);
    values.set(1, p.drive);
    values.set(2, p.contact);
    values.set(3, p.retract);
    values.set(4, p.ember);
    values.set(5, p.fade);
    values.set(6, p.flash);
    return values;
}

double NemsisKingSovereignDrive::sample_reach(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end) const {
    NemsisDriveTiming t = make_timing(fps, travel_start, impact, recover, trail_end, return_end, end);
    double reach = 0.0;
    if (!nemsis_drive_reach(&t, frame, &reach)) return 0.0;
    return reach;
}

PackedFloat32Array NemsisKingSovereignDrive::sample_lance(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const {
    NemsisDriveTiming t = make_timing(fps, travel_start, impact, recover, trail_end, return_end, end);
    NemsisDrivePoint points[NEMSIS_DRIVE_LANCE_POINTS];
    if (!nemsis_drive_lance(&t, frame, distance, points, NEMSIS_DRIVE_LANCE_POINTS)) return PackedFloat32Array();
    return points_to_array(points, NEMSIS_DRIVE_LANCE_POINTS);
}

PackedFloat32Array NemsisKingSovereignDrive::sample_sparks(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const {
    NemsisDriveTiming t = make_timing(fps, travel_start, impact, recover, trail_end, return_end, end);
    NemsisDriveParticle particles[NEMSIS_DRIVE_SPARKS];
    if (!nemsis_drive_sparks(&t, frame, distance, particles, NEMSIS_DRIVE_SPARKS)) return PackedFloat32Array();
    return particles_to_array(particles, NEMSIS_DRIVE_SPARKS);
}

PackedFloat32Array NemsisKingSovereignDrive::sample_embers(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const {
    NemsisDriveTiming t = make_timing(fps, travel_start, impact, recover, trail_end, return_end, end);
    NemsisDriveParticle particles[NEMSIS_DRIVE_EMBERS];
    if (!nemsis_drive_embers(&t, frame, distance, particles, NEMSIS_DRIVE_EMBERS)) return PackedFloat32Array();
    return particles_to_array(particles, NEMSIS_DRIVE_EMBERS);
}

PackedFloat32Array NemsisKingSovereignDrive::sample_dust(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const {
    NemsisDriveTiming t = make_timing(fps, travel_start, impact, recover, trail_end, return_end, end);
    NemsisDriveParticle particles[NEMSIS_DRIVE_DUST];
    if (!nemsis_drive_dust(&t, frame, distance, particles, NEMSIS_DRIVE_DUST)) return PackedFloat32Array();
    return particles_to_array(particles, NEMSIS_DRIVE_DUST);
}

PackedFloat32Array NemsisKingSovereignDrive::sample_motes(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const {
    NemsisDriveTiming t = make_timing(fps, travel_start, impact, recover, trail_end, return_end, end);
    NemsisDriveParticle particles[NEMSIS_DRIVE_MOTES];
    if (!nemsis_drive_motes(&t, frame, distance, particles, NEMSIS_DRIVE_MOTES)) return PackedFloat32Array();
    return particles_to_array(particles, NEMSIS_DRIVE_MOTES);
}

PackedFloat32Array NemsisKingSovereignDrive::sample_ring(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const {
    NemsisDriveTiming t = make_timing(fps, travel_start, impact, recover, trail_end, return_end, end);
    NemsisDrivePoint points[NEMSIS_DRIVE_RING_POINTS];
    if (!nemsis_drive_ring(&t, frame, distance, points, NEMSIS_DRIVE_RING_POINTS)) return PackedFloat32Array();
    return points_to_array(points, NEMSIS_DRIVE_RING_POINTS);
}

PackedFloat32Array NemsisKingSovereignDrive::sample_filaments(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const {
    NemsisDriveTiming t = make_timing(fps, travel_start, impact, recover, trail_end, return_end, end);
    const int count = NEMSIS_DRIVE_STRANDS * NEMSIS_DRIVE_STRAND_POINTS;
    NemsisDrivePoint points[NEMSIS_DRIVE_STRANDS * NEMSIS_DRIVE_STRAND_POINTS];
    if (!nemsis_drive_filaments(&t, frame, distance, points, NEMSIS_DRIVE_STRANDS, NEMSIS_DRIVE_STRAND_POINTS)) return PackedFloat32Array();
    return points_to_array(points, count);
}

PackedFloat32Array NemsisKingSovereignDrive::sample_whip(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const {
    NemsisDriveTiming t = make_timing(fps, travel_start, impact, recover, trail_end, return_end, end);
    NemsisDrivePoint points[NEMSIS_DRIVE_WHIP_POINTS];
    if (!nemsis_drive_whip(&t, frame, distance, points, NEMSIS_DRIVE_WHIP_POINTS)) return PackedFloat32Array();
    return points_to_array(points, NEMSIS_DRIVE_WHIP_POINTS);
}

PackedFloat32Array NemsisKingSovereignDrive::sample_afterglow(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const {
    NemsisDriveTiming t = make_timing(fps, travel_start, impact, recover, trail_end, return_end, end);
    NemsisDriveParticle particles[NEMSIS_DRIVE_AFTERGLOW];
    if (!nemsis_drive_afterglow(&t, frame, distance, particles, NEMSIS_DRIVE_AFTERGLOW)) return PackedFloat32Array();
    return particles_to_array(particles, NEMSIS_DRIVE_AFTERGLOW);
}

PackedFloat32Array NemsisKingSovereignDrive::sample_shards(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const {
    NemsisDriveTiming t = make_timing(fps, travel_start, impact, recover, trail_end, return_end, end);
    NemsisDriveShard shards[NEMSIS_DRIVE_SHARDS];
    if (!nemsis_drive_shards(&t, frame, distance, shards, NEMSIS_DRIVE_SHARDS)) return PackedFloat32Array();
    return shards_to_array(shards, NEMSIS_DRIVE_SHARDS);
}

PackedFloat32Array NemsisKingSovereignDrive::sample_rays(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const {
    NemsisDriveTiming t = make_timing(fps, travel_start, impact, recover, trail_end, return_end, end);
    NemsisDrivePoint points[NEMSIS_DRIVE_RAYS];
    if (!nemsis_drive_rays(&t, frame, distance, points, NEMSIS_DRIVE_RAYS)) return PackedFloat32Array();
    return points_to_array(points, NEMSIS_DRIVE_RAYS);
}

PackedFloat32Array NemsisKingSovereignDrive::sample_arcs(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const {
    NemsisDriveTiming t = make_timing(fps, travel_start, impact, recover, trail_end, return_end, end);
    const int count = NEMSIS_DRIVE_ARCS * NEMSIS_DRIVE_ARC_SEGMENTS;
    NemsisDrivePoint points[NEMSIS_DRIVE_ARCS * NEMSIS_DRIVE_ARC_SEGMENTS];
    if (!nemsis_drive_arcs(&t, frame, distance, points, NEMSIS_DRIVE_ARCS, NEMSIS_DRIVE_ARC_SEGMENTS)) return PackedFloat32Array();
    return points_to_array(points, count);
}

PackedFloat32Array NemsisKingSovereignDrive::sample_beads(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const {
    NemsisDriveTiming t = make_timing(fps, travel_start, impact, recover, trail_end, return_end, end);
    NemsisDriveParticle particles[NEMSIS_DRIVE_BEADS];
    if (!nemsis_drive_beads(&t, frame, distance, particles, NEMSIS_DRIVE_BEADS)) return PackedFloat32Array();
    return particles_to_array(particles, NEMSIS_DRIVE_BEADS);
}

PackedFloat32Array NemsisKingSovereignDrive::sample_scorch(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const {
    NemsisDriveTiming t = make_timing(fps, travel_start, impact, recover, trail_end, return_end, end);
    NemsisDrivePoint points[NEMSIS_DRIVE_SCORCH_POINTS];
    if (!nemsis_drive_scorch(&t, frame, distance, points, NEMSIS_DRIVE_SCORCH_POINTS)) return PackedFloat32Array();
    return points_to_array(points, NEMSIS_DRIVE_SCORCH_POINTS);
}

} // namespace godot
