#ifndef NEMSIS_GRAVEBOUND_TREMOR_NODE_H
#define NEMSIS_GRAVEBOUND_TREMOR_NODE_H
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
namespace godot {
class NemsisGraveboundTremor : public RefCounted {
    GDCLASS(NemsisGraveboundTremor, RefCounted)
protected: static void _bind_methods();
public:
    PackedFloat32Array sample(double frame, double release, double impact, double end) const;
    PackedFloat32Array sample_terrain(double frame, double release, double impact, double end, double distance) const;
    PackedFloat32Array sample_spirits(double frame, double release, double impact, double end, double distance) const;
};
}
#endif
