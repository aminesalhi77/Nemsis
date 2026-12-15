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

void NemsisKingSovereignDrive::_bind_methods() {
    ClassDB::bind_method(D_METHOD("sample", "frame", "fps", "travel_start", "impact", "recover", "trail_end", "return_end", "end"), &NemsisKingSovereignDrive::sample);
    ClassDB::bind_method(D_METHOD("sample_lance", "frame", "fps", "travel_start", "impact", "recover", "trail_end", "return_end", "end", "distance"), &NemsisKingSovereignDrive::sample_lance);
    ClassDB::bind_method(D_METHOD("sample_sparks", "frame", "fps", "travel_start", "impact", "recover", "trail_end", "return_end", "end", "distance"), &NemsisKingSovereignDrive::sample_sparks);
    ClassDB::bind_method(D_METHOD("sample_embers", "frame", "fps", "travel_start", "impact", "recover", "trail_end", "return_end", "end", "distance"), &NemsisKingSovereignDrive::sample_embers);
    ClassDB::bind_method(D_METHOD("sample_dust", "frame", "fps", "travel_start", "impact", "recover", "trail_end", "return_end", "end", "distance"), &NemsisKingSovereignDrive::sample_dust);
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

// Flattened as x, y, width, alpha per lance point.
PackedFloat32Array NemsisKingSovereignDrive::sample_lance(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const {
    NemsisDriveTiming t = make_timing(fps, travel_start, impact, recover, trail_end, return_end, end);
    NemsisDrivePoint points[NEMSIS_DRIVE_LANCE_POINTS];
    PackedFloat32Array values;
    if (!nemsis_drive_lance(&t, frame, distance, points, NEMSIS_DRIVE_LANCE_POINTS)) return values;
    values.resize(NEMSIS_DRIVE_LANCE_POINTS * 4);
    for (int i = 0; i < NEMSIS_DRIVE_LANCE_POINTS; ++i) {
        const int base = i * 4;
        values.set(base, points[i].x);
        values.set(base + 1, points[i].y);
        values.set(base + 2, points[i].width);
        values.set(base + 3, points[i].alpha);
    }
    return values;
}

// Flattened as x, y, alpha, size per spark.
PackedFloat32Array NemsisKingSovereignDrive::sample_sparks(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const {
    NemsisDriveTiming t = make_timing(fps, travel_start, impact, recover, trail_end, return_end, end);
    NemsisDriveParticle particles[NEMSIS_DRIVE_SPARKS];
    PackedFloat32Array values;
    if (!nemsis_drive_sparks(&t, frame, distance, particles, NEMSIS_DRIVE_SPARKS)) return values;
    values.resize(NEMSIS_DRIVE_SPARKS * 4);
    for (int i = 0; i < NEMSIS_DRIVE_SPARKS; ++i) {
        const int base = i * 4;
        values.set(base, particles[i].x);
        values.set(base + 1, particles[i].y);
        values.set(base + 2, particles[i].alpha);
        values.set(base + 3, particles[i].size);
    }
    return values;
}

// Flattened as x, y, alpha, size per ember.
PackedFloat32Array NemsisKingSovereignDrive::sample_embers(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const {
    NemsisDriveTiming t = make_timing(fps, travel_start, impact, recover, trail_end, return_end, end);
    NemsisDriveParticle particles[NEMSIS_DRIVE_EMBERS];
    PackedFloat32Array values;
    if (!nemsis_drive_embers(&t, frame, distance, particles, NEMSIS_DRIVE_EMBERS)) return values;
    values.resize(NEMSIS_DRIVE_EMBERS * 4);
    for (int i = 0; i < NEMSIS_DRIVE_EMBERS; ++i) {
        const int base = i * 4;
        values.set(base, particles[i].x);
        values.set(base + 1, particles[i].y);
        values.set(base + 2, particles[i].alpha);
        values.set(base + 3, particles[i].size);
    }
    return values;
}

// Flattened as x, y, alpha, size per dust puff.
PackedFloat32Array NemsisKingSovereignDrive::sample_dust(double frame, double fps, double travel_start, double impact, double recover, double trail_end, double return_end, double end, double distance) const {
    NemsisDriveTiming t = make_timing(fps, travel_start, impact, recover, trail_end, return_end, end);
    NemsisDriveParticle particles[NEMSIS_DRIVE_DUST];
    PackedFloat32Array values;
    if (!nemsis_drive_dust(&t, frame, distance, particles, NEMSIS_DRIVE_DUST)) return values;
    values.resize(NEMSIS_DRIVE_DUST * 4);
    for (int i = 0; i < NEMSIS_DRIVE_DUST; ++i) {
        const int base = i * 4;
        values.set(base, particles[i].x);
        values.set(base + 1, particles[i].y);
        values.set(base + 2, particles[i].alpha);
        values.set(base + 3, particles[i].size);
    }
    return values;
}

} // namespace godot
