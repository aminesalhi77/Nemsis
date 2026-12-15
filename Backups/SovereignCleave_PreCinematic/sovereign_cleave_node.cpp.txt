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
    // Three independently shaded, tapered moving ribbons, not a static sprite.
    if (phase.sweep_opacity > 0.001f && phase.sweep > 0.001f) {
        const int n=36; const double start=-2.48, head=start+2.90*phase.sweep;
        const double tail=std::max(start,head-1.70);
        for (int layer=0;layer<3;++layer) for (int i=0;i<n;++i) {
            const double t0=static_cast<double>(i)/n,t1=static_cast<double>(i+1)/n;
            const double a0=tail+(head-tail)*t0,a1=tail+(head-tail)*t1;
            const double radius=80.0+layer*2.0, width=layer==0?30.0:layer==1?16.0:5.0;
            const double w0=width*std::sin(PI*t0),w1=width*std::sin(PI*t1);
            Vector2 p0=pt(target,polar(a0,radius-w0)),p1=pt(target,polar(a0,radius+w0));
            Vector2 p2=pt(target,polar(a1,radius-w1)),p3=pt(target,polar(a1,radius+w1));
            float a=phase.sweep_opacity*static_cast<float>(0.35+0.65*t0);
            Color c=layer==0?ink(0.31f,0.12f,0.83f,a*0.38f):layer==1?ink(0.25f,0.72f,1.0f,a*0.48f):ink(0.95f,0.98f,1.0f,a*0.9f);
            if (i>0) tri(p0,p1,p2,c);
            if (i+1<n) tri(p1,p3,p2,c);
        }
        for (int i=0;i<4;++i) {
            double a=head-0.17-i*0.32; if (a<tail) continue;
            draw_line(pt(target,polar(a,65)),pt(target,polar(a+0.11,100)),ink(0.75f,0.91f,1.0f,phase.sweep_opacity*0.55f),1.2f*u,true);
        }
    }
    if (phase.impact > 0.001f) {
        float a=phase.impact;
        draw_circle(target,18*u,ink(0.48f,0.73f,1.0f,a*0.25f));
        for (int i=0;i<8;++i) {
            double angle=PI*i/4.0+0.18;
            draw_line(pt(target,polar(angle,4)),pt(target,polar(angle,(i%2?51:85)*a+8)),ink(0.92f,0.98f,1.0f,a*0.88f),(i%2?1.4f:2.3f)*u,true);
        }
    }
    if (phase.fracture > 0.001f) {
        double spread=std::min(1.0,std::max(0.0,age/0.6));
        for (int i=0;i<12;++i) {
            double a=2*PI*i/12.0,b=2*PI*(i+1)/12.0;
            Vector2 shift=polar((a+b)*0.5,spread*20);
            Vector2 c=pt(target,shift+polar((a+b)*0.5,10)),p=pt(target,shift+polar(a,66+(i%3)*8)),q=pt(target,shift+polar(b,66+((i+1)%3)*8));
            float alpha=phase.fracture;
            tri(c,p,q,ink(i%2?0.40f:0.18f,0.57f,0.95f,alpha*0.12f));
            draw_line(c,p,ink(0.67f,0.89f,1.0f,alpha*0.62f),1.1f*u,true);
            draw_line(p,q,ink(0.73f,0.79f,1.0f,alpha*0.32f),0.9f*u,true);
        }
    }
    if (phase.shards > 0.001f) for (int i=0;i<36;++i) {
        NemsisCleaveShard s; if (!nemsis_cleave_shard(i,age,&s)) continue;
        Vector2 p=pt(target,Vector2(s.x,s.y)),axis=polar(s.angle,s.length)*u,side=polar(s.angle+PI*0.5,s.width)*u;
        tri(p+axis,p+side,p-axis,ink(0.60f+0.35f*s.color,0.75f+0.2f*s.color,1.0f,s.alpha));
        tri(p+axis,p-axis,p-side,ink(0.36f,0.62f,1.0f,s.alpha*0.6f));
    }
}
}
