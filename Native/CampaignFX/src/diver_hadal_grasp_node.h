#ifndef NEMSIS_DIVER_HADAL_GRASP_NODE_H
#define NEMSIS_DIVER_HADAL_GRASP_NODE_H
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
namespace godot {
class NemsisDiverHadalGrasp : public RefCounted {
    GDCLASS(NemsisDiverHadalGrasp, RefCounted)
protected: static void _bind_methods();
public: PackedFloat32Array sample(double frame, double release, double impact, double sustain) const;
};
}
#endif
