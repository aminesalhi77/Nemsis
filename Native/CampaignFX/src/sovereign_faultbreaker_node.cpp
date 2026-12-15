#include "sovereign_faultbreaker_node.h"
#include "sovereign_faultbreaker.h"
#include "sovereign_faultbreaker_fragments.h"
#include "sovereign_faultbreaker_profiles.h"
#include <godot_cpp/core/class_db.hpp>
namespace godot {
void NemsisSovereignFaultbreaker::_bind_methods() {
    ClassDB::bind_method(D_METHOD("sample", "frame", "release", "impact", "end"), &NemsisSovereignFaultbreaker::sample);
    ClassDB::bind_method(D_METHOD("sample_fragments", "frame", "release", "impact", "end", "distance"), &NemsisSovereignFaultbreaker::sample_fragments);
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
PackedFloat32Array NemsisSovereignFaultbreaker::sample_fragments(double frame, double release, double impact, double end, double distance) const {
    PackedFloat32Array values;
    NemsisFaultFragment fragment;
    if (!nemsis_fault_fragment_sample(0, frame, release, impact, end, distance, &fragment)) return values;
    constexpr int stride = 14;
    values.resize(NEMSIS_FAULT_FRAGMENT_COUNT * stride);
    for (int index = 0; index < NEMSIS_FAULT_FRAGMENT_COUNT; ++index) {
        if (!nemsis_fault_fragment_sample(index, frame, release, impact, end, distance, &fragment)) return PackedFloat32Array();
        const int offset = index * stride;
        values.set(offset, fragment.x);
        values.set(offset + 1, fragment.y);
        values.set(offset + 2, fragment.width);
        values.set(offset + 3, fragment.height);
        values.set(offset + 4, fragment.rotation);
        values.set(offset + 5, fragment.opacity);
        values.set(offset + 6, fragment.heat);
        values.set(offset + 7, static_cast<float>(fragment.kind));
        NemsisFaultProfile profile;
        if (!nemsis_fault_profile_for_fragment(index, distance, &profile)) return PackedFloat32Array();
        values.set(offset + 8, profile.tip_lean);
        values.set(offset + 9, profile.left_shoulder);
        values.set(offset + 10, profile.right_shoulder);
        values.set(offset + 11, profile.facet_x);
        values.set(offset + 12, profile.facet_y);
        values.set(offset + 13, profile.facet_light);
    }
    return values;
}

}
