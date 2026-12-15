#include "ember_serpent_breath_node.h"
#include "ember_serpent_breath.h"
#include <godot_cpp/core/class_db.hpp>
namespace godot {
void NemsisSerpentBreath::_bind_methods() { ClassDB::bind_method(D_METHOD("sample", "frame", "release", "impact", "sustain"), &NemsisSerpentBreath::sample); }
PackedFloat32Array NemsisSerpentBreath::sample(double frame, double release, double impact, double sustain) const {
    NemsisSerpentBreathPhase p; PackedFloat32Array values;
    if (!nemsis_serpent_breath_sample(frame,release,impact,sustain,&p)) return values;
    values.resize(5); values.set(0,p.pressure); values.set(1,p.reach); values.set(2,p.flame); values.set(3,p.contact); values.set(4,p.sparks); return values;
}
}
