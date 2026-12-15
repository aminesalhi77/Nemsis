#include "ember_serpent_black_sun_node.h"
#include "ember_serpent_black_sun.h"
#include <godot_cpp/core/class_db.hpp>
namespace godot {
void NemsisSerpentBlackSun::_bind_methods() { ClassDB::bind_method(D_METHOD("sample", "frame", "release", "impact", "end"), &NemsisSerpentBlackSun::sample); }
PackedFloat32Array NemsisSerpentBlackSun::sample(double frame, double release, double impact, double end) const {
    NemsisBlackSunPhase p; PackedFloat32Array values;
    if (!nemsis_black_sun_sample(frame,release,impact,end,&p)) return values;
    values.resize(5); values.set(0,p.charge); values.set(1,p.travel); values.set(2,p.orb); values.set(3,p.impact); values.set(4,p.embers); return values;
}
}
