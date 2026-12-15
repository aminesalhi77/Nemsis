#include "king_royal_eclipse_node.h"
#include "king_royal_eclipse.h"
#include <godot_cpp/core/class_db.hpp>

namespace godot {

// Counts are fixed so GDScript can index the flattened arrays without guessing.
static constexpr int KING_STREAM_COUNT = 36;
static constexpr int KING_SHARD_COUNT = 24;
static constexpr int KING_MOTE_COUNT = 40;

void NemsisKingRoyalEclipse::_bind_methods() {
    ClassDB::bind_method(D_METHOD("sample", "frame", "fps", "release", "impact", "sustain", "end"), &NemsisKingRoyalEclipse::sample);
    ClassDB::bind_method(D_METHOD("sample_stream", "frame", "fps", "release", "impact", "sustain", "end", "distance"), &NemsisKingRoyalEclipse::sample_stream);
    ClassDB::bind_method(D_METHOD("sample_shards", "frame", "fps", "release", "impact", "sustain", "end", "distance"), &NemsisKingRoyalEclipse::sample_shards);
    ClassDB::bind_method(D_METHOD("sample_motes", "frame", "fps", "release", "impact", "sustain", "end", "distance"), &NemsisKingRoyalEclipse::sample_motes);
}

PackedFloat32Array NemsisKingRoyalEclipse::sample(double frame, double fps, double release, double impact, double sustain, double end) const {
    NemsisKingPhase p;
    PackedFloat32Array values;
    if (!nemsis_king_phase(frame, fps, release, impact, sustain, end, &p)) return values;
    values.resize(7);
    values.set(0, p.charge);
    values.set(1, p.seal);
    values.set(2, p.reach);
    values.set(3, p.contact);
    values.set(4, p.body);
    values.set(5, p.fade);
    values.set(6, p.pulse);
    return values;
}

// Flattened as x, y, width, alpha per point.
PackedFloat32Array NemsisKingRoyalEclipse::sample_stream(double frame, double fps, double release, double impact, double sustain, double end, double distance) const {
    NemsisKingPoint points[KING_STREAM_COUNT];
    PackedFloat32Array values;
    if (!nemsis_king_stream(frame, fps, release, impact, sustain, end, distance, points, KING_STREAM_COUNT)) return values;
    values.resize(KING_STREAM_COUNT * 4);
    for (int i = 0; i < KING_STREAM_COUNT; ++i) {
        const int base = i * 4;
        values.set(base, points[i].x);
        values.set(base + 1, points[i].y);
        values.set(base + 2, points[i].width);
        values.set(base + 3, points[i].alpha);
    }
    return values;
}

// Flattened as x, y, angle, size, alpha per shard.
PackedFloat32Array NemsisKingRoyalEclipse::sample_shards(double frame, double fps, double release, double impact, double sustain, double end, double distance) const {
    NemsisKingShard shards[KING_SHARD_COUNT];
    PackedFloat32Array values;
    if (!nemsis_king_shards(frame, fps, release, impact, sustain, end, distance, shards, KING_SHARD_COUNT)) return values;
    values.resize(KING_SHARD_COUNT * 5);
    for (int i = 0; i < KING_SHARD_COUNT; ++i) {
        const int base = i * 5;
        values.set(base, shards[i].x);
        values.set(base + 1, shards[i].y);
        values.set(base + 2, shards[i].angle);
        values.set(base + 3, shards[i].size);
        values.set(base + 4, shards[i].alpha);
    }
    return values;
}

// Flattened as x, y, alpha, size per mote.
PackedFloat32Array NemsisKingRoyalEclipse::sample_motes(double frame, double fps, double release, double impact, double sustain, double end, double distance) const {
    NemsisKingMote motes[KING_MOTE_COUNT];
    PackedFloat32Array values;
    if (!nemsis_king_motes(frame, fps, release, impact, sustain, end, distance, motes, KING_MOTE_COUNT)) return values;
    values.resize(KING_MOTE_COUNT * 4);
    for (int i = 0; i < KING_MOTE_COUNT; ++i) {
        const int base = i * 4;
        values.set(base, motes[i].x);
        values.set(base + 1, motes[i].y);
        values.set(base + 2, motes[i].alpha);
        values.set(base + 3, motes[i].size);
    }
    return values;
}

} // namespace godot
