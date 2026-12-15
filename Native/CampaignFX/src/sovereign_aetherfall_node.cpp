#include "sovereign_aetherfall_node.h"
#include "sovereign_aetherfall.h"
#include <godot_cpp/core/class_db.hpp>
namespace godot {
void NemsisSovereignAetherfall::_bind_methods() { ClassDB::bind_method(D_METHOD("sample", "frame", "launch", "apex", "impact", "end"), &NemsisSovereignAetherfall::sample); }
PackedFloat32Array NemsisSovereignAetherfall::sample(double frame, double launch, double apex, double impact, double end) const {
    NemsisAetherfallPhase p; PackedFloat32Array values;
    if (!nemsis_aetherfall_sample(frame,launch,apex,impact,end,&p)) return values;
    values.resize(5); values.set(0,p.charge); values.set(1,p.launch); values.set(2,p.flight); values.set(3,p.landing); values.set(4,p.motes); return values;
}
}
