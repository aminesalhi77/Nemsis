#include "gravebound_tremor_node.h"
#include "gravebound_tremor.h"
#include "gravebound_tremor_terrain.h"
#include "gravebound_tremor_spirits.h"
#include <godot_cpp/core/class_db.hpp>
namespace godot {
void NemsisGraveboundTremor::_bind_methods() {
    ClassDB::bind_method(D_METHOD("sample", "frame", "release", "impact", "end"), &NemsisGraveboundTremor::sample);
    ClassDB::bind_method(D_METHOD("sample_terrain", "frame", "release", "impact", "end", "distance"), &NemsisGraveboundTremor::sample_terrain);
    ClassDB::bind_method(D_METHOD("sample_spirits", "frame", "release", "impact", "end", "distance"), &NemsisGraveboundTremor::sample_spirits);
}
PackedFloat32Array NemsisGraveboundTremor::sample(double frame, double release, double impact, double end) const {
    NemsisGraveTremorPhase p; PackedFloat32Array values;
    if (!nemsis_grave_tremor_sample(frame,release,impact,end,&p)) return values;
    values.resize(5); values.set(0,p.gathering); values.set(1,p.reach); values.set(2,p.wave); values.set(3,p.contact); values.set(4,p.dust); return values;
}
PackedFloat32Array NemsisGraveboundTremor::sample_terrain(double frame, double release, double impact, double end, double distance) const {
    NemsisGraveTremorObject object;
    PackedFloat32Array values;
    if (!nemsis_grave_terrain_sample(0,frame,release,impact,end,distance,&object)) return values;
    constexpr int stride=8;
    values.resize(NEMSIS_GRAVE_TERRAIN_COUNT*stride);
    for (int index=0; index<NEMSIS_GRAVE_TERRAIN_COUNT; ++index) {
        if (!nemsis_grave_terrain_sample(index,frame,release,impact,end,distance,&object)) return PackedFloat32Array();
        const int offset=index*stride;
        values.set(offset,object.x); values.set(offset+1,object.y);
        values.set(offset+2,object.width); values.set(offset+3,object.height);
        values.set(offset+4,object.rotation); values.set(offset+5,object.opacity);
        values.set(offset+6,object.glow); values.set(offset+7,static_cast<float>(object.kind));
    }
    return values;
}

PackedFloat32Array NemsisGraveboundTremor::sample_spirits(double frame, double release, double impact, double end, double distance) const {
    NemsisGraveSpirit spirit;
    PackedFloat32Array values;
    if (!nemsis_grave_spirit_sample(0,frame,release,impact,end,distance,&spirit)) return values;
    constexpr int stride=8;
    values.resize(NEMSIS_GRAVE_SPIRIT_COUNT*stride);
    for (int index=0; index<NEMSIS_GRAVE_SPIRIT_COUNT; ++index) {
        if (!nemsis_grave_spirit_sample(index,frame,release,impact,end,distance,&spirit)) return PackedFloat32Array();
        const int offset=index*stride;
        values.set(offset,spirit.x); values.set(offset+1,spirit.y);
        values.set(offset+2,spirit.size); values.set(offset+3,spirit.opacity);
        values.set(offset+4,spirit.stretch); values.set(offset+5,spirit.rotation);
        values.set(offset+6,spirit.hue); values.set(offset+7,static_cast<float>(spirit.kind));
    }
    return values;
}

}
