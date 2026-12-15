#ifndef NEMSIS_SOVEREIGN_CLEAVE_NODE_H
#define NEMSIS_SOVEREIGN_CLEAVE_NODE_H
#include <godot_cpp/classes/node2d.hpp>
namespace godot {
class NemsisSovereignCleave : public Node2D {
    GDCLASS(NemsisSovereignCleave, Node2D)
    double age = -10.0;
    Vector2 sword, target;
    double unit = 1.0, facing = 1.0;
protected:
    static void _bind_methods();
public:
    void sample(double p_age, Vector2 p_sword, Vector2 p_target, double p_unit, double p_facing);
    void _draw() override;
};
}
#endif
