#ifndef NEMSIS_KING_ROYAL_ECLIPSE_NODE_H
#define NEMSIS_KING_ROYAL_ECLIPSE_NODE_H
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>

namespace godot {

class NemsisKingRoyalEclipse : public RefCounted {
    GDCLASS(NemsisKingRoyalEclipse, RefCounted)

protected:
    static void _bind_methods();

public:
    PackedFloat32Array sample(double frame, double fps, double release, double impact, double sustain, double end) const;
    PackedFloat32Array sample_stream(double frame, double fps, double release, double impact, double sustain, double end, double distance) const;
    PackedFloat32Array sample_shards(double frame, double fps, double release, double impact, double sustain, double end, double distance) const;
    PackedFloat32Array sample_motes(double frame, double fps, double release, double impact, double sustain, double end, double distance) const;
};

} // namespace godot

#endif
