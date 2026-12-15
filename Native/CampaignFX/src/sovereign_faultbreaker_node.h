#ifndef NEMSIS_SOVEREIGN_FAULTBREAKER_NODE_H
#define NEMSIS_SOVEREIGN_FAULTBREAKER_NODE_H
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
namespace godot {
class NemsisSovereignFaultbreaker : public RefCounted {
    GDCLASS(NemsisSovereignFaultbreaker, RefCounted)
protected:
    static void _bind_methods();
public:
    PackedFloat32Array sample(double frame, double release, double impact, double end) const;
    PackedFloat32Array sample_fragments(double frame, double release, double impact, double end, double distance) const;
};
}
#endif
