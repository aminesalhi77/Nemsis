#include "sovereign_voidflame_node.h"
#include "sovereign_voidflame.h"
#include <godot_cpp/core/class_db.hpp>
namespace godot {
void NemsisSovereignVoidflame::_bind_methods() {
    ClassDB::bind_method(D_METHOD("sample", "frame", "release", "impact", "sustain_end"), &NemsisSovereignVoidflame::sample);
}
PackedFloat32Array NemsisSovereignVoidflame::sample(double frame, double release, double impact, double sustain_end) const {
    NemsisVoidflamePhase p;
    PackedFloat32Array values;
    if (!nemsis_voidflame_sample(frame, release, impact, sustain_end, &p)) return values;
    values.resize(5);
    values.set(0,p.charge); values.set(1,p.reach); values.set(2,p.stream);
    values.set(3,p.contact); values.set(4,p.embers);
    return values;
}
}
