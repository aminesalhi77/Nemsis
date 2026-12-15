#ifndef NEMSIS_EMBER_SERPENT_BREATH_NODE_H
#define NEMSIS_EMBER_SERPENT_BREATH_NODE_H
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
namespace godot {
class NemsisSerpentBreath : public RefCounted {
    GDCLASS(NemsisSerpentBreath, RefCounted)
protected: static void _bind_methods();
public: PackedFloat32Array sample(double frame, double release, double impact, double sustain) const;
};
}
#endif
