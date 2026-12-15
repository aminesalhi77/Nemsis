#include "gravebound_grasp_node.h"
#include "gravebound_grasp.h"
#include <godot_cpp/core/class_db.hpp>
namespace godot {
void NemsisGraveboundGrasp::_bind_methods() {
    ClassDB::bind_method(D_METHOD("sample", "frame", "release", "impact", "sustain", "end"), &NemsisGraveboundGrasp::sample);
    ClassDB::bind_method(D_METHOD("sample_hand", "frame", "release", "impact", "sustain", "end", "distance"), &NemsisGraveboundGrasp::sample_hand);
}
PackedFloat32Array NemsisGraveboundGrasp::sample(double frame, double release, double impact, double sustain, double end) const {
    NemsisGraveGraspPhase p; PackedFloat32Array values;
    if (!nemsis_grave_grasp_phase(frame,release,impact,sustain,end,&p)) return values;
    values.resize(6); values.set(0,p.charge); values.set(1,p.reach); values.set(2,p.body);
    values.set(3,p.contact); values.set(4,p.curl); values.set(5,p.fade);
    return values;
}
PackedFloat32Array NemsisGraveboundGrasp::sample_hand(double frame, double release, double impact, double sustain, double end, double distance) const {
    NemsisGraveGraspJoint joint; PackedFloat32Array values;
    if (!nemsis_grave_grasp_joint(0,0,frame,release,impact,sustain,end,distance,&joint)) return values;
    constexpr int stride=4;
    values.resize(NEMSIS_GRASP_FINGERS*NEMSIS_GRASP_JOINTS*stride);
    for (int f=0; f<NEMSIS_GRASP_FINGERS; ++f) {
        for (int j=0; j<NEMSIS_GRASP_JOINTS; ++j) {
            if (!nemsis_grave_grasp_joint(f,j,frame,release,impact,sustain,end,distance,&joint)) return PackedFloat32Array();
            int i=(f*NEMSIS_GRASP_JOINTS+j)*stride;
            values.set(i,joint.x); values.set(i+1,joint.y); values.set(i+2,joint.width); values.set(i+3,joint.opacity);
        }
    }
    return values;
}
}
