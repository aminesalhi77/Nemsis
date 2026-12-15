#include "sovereign_cleave_node.h"
#include "sovereign_cleave.h"
#include <godot_cpp/core/class_db.hpp>
#include <cmath>
namespace godot {
void NemsisSovereignCleave::_bind_methods() {
    ClassDB::bind_method(D_METHOD("sample", "age", "sword", "target", "unit", "facing"), &NemsisSovereignCleave::sample);
    ClassDB::bind_method(D_METHOD("get_phase_values"), &NemsisSovereignCleave::get_phase_values);
}
void NemsisSovereignCleave::sample(double t, Vector2 blade, Vector2 victim, double size, double dir) {
    if (!std::isfinite(t) || !std::isfinite(blade.x) || !std::isfinite(blade.y) ||
        !std::isfinite(victim.x) || !std::isfinite(victim.y) || !std::isfinite(size) || !std::isfinite(dir)) {
        age = -10.0;
        return;
    }
    age = t;
}
PackedFloat32Array NemsisSovereignCleave::get_phase_values() const {
    NemsisCleavePhase p;
    PackedFloat32Array values;
    if (!nemsis_cleave_phase(age, &p)) return values;
    values.resize(6);
    values.set(0,p.charge); values.set(1,p.sweep); values.set(2,p.sweep_opacity);
    values.set(3,p.impact); values.set(4,p.fracture); values.set(5,p.shards);
    return values;
}
}
