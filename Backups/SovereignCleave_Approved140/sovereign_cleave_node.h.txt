#ifndef NEMSIS_SOVEREIGN_CLEAVE_NODE_H
#define NEMSIS_SOVEREIGN_CLEAVE_NODE_H
#include <godot_cpp/classes/node2d.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
namespace godot {
// Native deterministic phase controller. GPU shaders perform the rendering.
class NemsisSovereignCleave : public Node2D {
    GDCLASS(NemsisSovereignCleave, Node2D)
    double age = -10.0;
protected:
    static void _bind_methods();
public:
    void sample(double p_age, Vector2 p_sword, Vector2 p_target, double p_unit, double p_facing);
    PackedFloat32Array get_phase_values() const;
};
}
#endif
