#include "diver_hadal_grasp_node.h"
#include "diver_hadal_grasp.h"
#include <godot_cpp/core/class_db.hpp>
namespace godot {
void NemsisDiverHadalGrasp::_bind_methods() { ClassDB::bind_method(D_METHOD("sample", "frame", "release", "impact", "sustain"), &NemsisDiverHadalGrasp::sample); }
PackedFloat32Array NemsisDiverHadalGrasp::sample(double frame, double release, double impact, double sustain) const {
    NemsisDiverHadalPhase p; PackedFloat32Array values;
    if (!nemsis_diver_hadal_sample(frame,release,impact,sustain,&p)) return values;
    values.resize(5); values.set(0,p.charge); values.set(1,p.reach); values.set(2,p.tendrils); values.set(3,p.contact); values.set(4,p.motes); return values;
}
}
