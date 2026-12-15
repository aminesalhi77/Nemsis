#ifndef NEMSIS_SOVEREIGN_VOIDFLAME_NODE_H
#define NEMSIS_SOVEREIGN_VOIDFLAME_NODE_H
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
namespace godot {
class NemsisSovereignVoidflame : public RefCounted {
    GDCLASS(NemsisSovereignVoidflame, RefCounted)
protected:
    static void _bind_methods();
public:
    PackedFloat32Array sample(double frame, double release, double impact, double sustain_end) const;
};
}
#endif
