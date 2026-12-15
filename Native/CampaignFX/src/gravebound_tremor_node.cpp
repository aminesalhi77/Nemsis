#include "gravebound_tremor_node.h"
#include "gravebound_tremor.h"
#include <godot_cpp/core/class_db.hpp>
namespace godot {
void NemsisGraveboundTremor::_bind_methods() { ClassDB::bind_method(D_METHOD("sample", "frame", "release", "impact", "end"), &NemsisGraveboundTremor::sample); }
PackedFloat32Array NemsisGraveboundTremor::sample(double frame, double release, double impact, double end) const {
    NemsisGraveTremorPhase p; PackedFloat32Array values;
    if (!nemsis_grave_tremor_sample(frame,release,impact,end,&p)) return values;
    values.resize(5); values.set(0,p.gathering); values.set(1,p.reach); values.set(2,p.wave); values.set(3,p.contact); values.set(4,p.dust); return values;
}
}
