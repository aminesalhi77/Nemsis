#ifndef NEMSIS_GRAVEBOUND_GRASP_NODE_H
#define NEMSIS_GRAVEBOUND_GRASP_NODE_H
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
namespace godot {
class NemsisGraveboundGrasp : public RefCounted {
    GDCLASS(NemsisGraveboundGrasp, RefCounted)
protected: static void _bind_methods();
public:
    PackedFloat32Array sample(double frame, double release, double impact, double sustain, double end) const;
    PackedFloat32Array sample_hand(double frame, double release, double impact, double sustain, double end, double distance) const;
};
}
#endif
