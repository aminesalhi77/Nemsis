#include "sovereign_faultbreaker_node.h"
#include "sovereign_faultbreaker.h"
#include <godot_cpp/core/class_db.hpp>
namespace godot {
void NemsisSovereignFaultbreaker::_bind_methods() {
    ClassDB::bind_method(D_METHOD("sample", "frame", "release", "impact", "end"), &NemsisSovereignFaultbreaker::sample);
}
PackedFloat32Array NemsisSovereignFaultbreaker::sample(double frame, double release, double impact, double end) const {
    NemsisFaultbreakerPhase p;
    PackedFloat32Array values;
    if (!nemsis_faultbreaker_sample(frame, release, impact, end, &p)) return values;
    values.resize(6);
    values.set(0,p.charge); values.set(1,p.origin); values.set(2,p.reach);
    values.set(3,p.fissure); values.set(4,p.impact); values.set(5,p.debris);
    return values;
}
}
