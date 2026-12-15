#include "sovereign_cleave_node.h"
#include "sovereign_cleave.h"
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>
#include <algorithm>
#include <cmath>

namespace godot {
namespace {
constexpr double PI = 3.14159265358979323846;
Color ink(float r,float g,float b,float a) { return Color(r,g,b,std::max(0.0f,std::min(1.0f,a))); }
Vector2 polar(double a,double r) { return Vector2(static_cast<float>(std::cos(a)*r),static_cast<float>(std::sin(a)*r)); }
}
void NemsisSovereignCleave::_bind_methods() {
    ClassDB::bind_method(D_METHOD("sample", "age", "sword", "target", "unit", "facing"), &NemsisSovereignCleave::sample);
}
void NemsisSovereignCleave::sample(double t, Vector2 blade, Vector2 victim, double size, double dir) {
    if (!std::isfinite(t) || !std::isfinite(blade.x) || !std::isfinite(blade.y) ||
        !std::isfinite(victim.x) || !std::isfinite(victim.y) || !std::isfinite(size) || !std::isfinite(dir)) { hide(); return; }
    age=t; sword=blade; target=victim; unit=std::max(0.2,std::min(4.0,size)); facing=dir<0 ? -1.0 : 1.0;
    queue_redraw();
}
void NemsisSovereignCleave::_draw() {
    NemsisCleavePhase phase;
    if (!nemsis_cleave_phase(age,&phase) || age < -0.75 || age > 0.85) return;
    const float u=static_cast<float>(unit), f=static_cast<float>(facing);
    auto pt=[&](Vector2 center, Vector2 v) { return center+Vector2(v.x*f,v.y)*u; };
    auto tri=[&](Vector2 a, Vector2 b, Vector2 c, Color color) {
        PackedVector2Array v; v.push_back(a); v.push_back(b); v.push_back(c);
        draw_colored_polygon(v,color);
    };
    // Facets and converging rays follow the animated sword socket.
    if (phase.charge > 0.001f) {
        const float alpha=phase.charge;
        for (int i=0;i<8;++i) {
            double a=2.0*PI*i/8.0+age*2.1;
            Vector2 p=pt(sword,polar(a,23.0-8.0*alpha));
            draw_line(p,pt(sword,polar(a,10)),ink(0.45f,0.80f,1.0f,alpha*0.65f),1.5f*u,true);
            Vector2 side=polar(a+PI*0.5,3.8);
            tri(p,pt(sword,polar(a,15)+side),pt(sword,polar(a,15)-side),ink(0.5f,0.75f,1.0f,alpha*0.45f));
        }
        draw_circle(sword,6.0f*u,ink(0.72f,0.88f,1.0f,alpha*0.65f));
    }
    // The soft, flowing energy is drawn by the bounded GPU shader layer.
    // Native geometry is reserved for crisp moving sparks and crystal shards.
    if (phase.impact > 0.001f) {
        float intensity = phase.impact;
        for (int i=0; i<12; ++i) {
            double a=PI*i/6.0+0.18;
            float length=(i%3==0 ? 105.0f : 58.0f)*intensity+7.0f;
            draw_line(pt(target,polar(a,6)), pt(target,polar(a,length)),
                      ink(0.78f,0.92f,1.0f,intensity*0.68f), (i%3==0?1.8f:0.8f)*u, true);
        }
    }
    if (phase.shards > 0.001f) for (int i=0;i<36;++i) {
        NemsisCleaveShard s; if (!nemsis_cleave_shard(i,age,&s)) continue;
        Vector2 p=pt(target,Vector2(s.x,s.y)),axis=polar(s.angle,s.length)*u,side=polar(s.angle+PI*0.5,s.width)*u;
        const Vector2 trail=Vector2(s.x*f,s.y).normalized()*u*(5.0f+s.length);
        draw_line(p-trail,p,ink(0.35f,0.65f,1.0f,s.alpha*0.36f),0.8f*u,true);
        tri(p+axis,p+side,p-axis,ink(0.60f+0.35f*s.color,0.75f+0.2f*s.color,1.0f,s.alpha));
        tri(p+axis,p-axis,p-side,ink(0.36f,0.62f,1.0f,s.alpha*0.6f));
    }
}
}
