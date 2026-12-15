#include "gravebound_tremor_spirits.h"
#include <math.h>
#include <stdint.h>

/* All motion derives from the director's frame, never wall time or global RNG. */
static double clamp01(double value) {
    return fmax(0.0, fmin(1.0, value));
}
static double smooth01(double value) {
    value=clamp01(value);
    return value*value*(3.0-2.0*value);
}
static double hash_channel(int index, uint32_t salt) {
    uint32_t x=(uint32_t)(index+1)*UINT32_C(0x9e3779b9)+salt;
    x^=x>>16; x*=UINT32_C(0x7feb352d);
    x^=x>>15; x*=UINT32_C(0x846ca68b);
    x^=x>>16;
    return (double)x/4294967295.0;
}
static void clear_spirit(NemsisGraveSpirit *out) {
    out->x=0.0f; out->y=0.0f; out->size=0.0f; out->opacity=0.0f;
    out->stretch=1.0f; out->rotation=0.0f; out->hue=0.0f; out->kind=0;
}
/* The wave's leading edge releases wisps at uneven, deterministic intervals. */
static void trail_wisp(int index, double frame, double release, double impact,
                       double distance, NemsisGraveSpirit *out) {
    double fraction=(index+0.5)/(double)NEMSIS_GRAVE_TRAIL_WISPS;
    double spawn=release+fraction*(impact-release);
    double age=fmax(0.0,frame-spawn);
    double life=15.0+hash_channel(index,10)*8.0;
    double progress=clamp01(age/life);
    double appear=smooth01((frame-spawn)/2.2);
    double fade=1.0-smooth01((progress-0.44)/0.56);
    double drift=sin(age*0.30+index*1.77)*(4.0+hash_channel(index,11)*6.0);
    double height=(2.0+hash_channel(index,12)*1.8)*age;
    out->x=(float)(distance*fraction+drift);
    out->y=(float)(-height);
    out->size=(float)(9.0+hash_channel(index,13)*9.0+progress*5.0);
    out->opacity=(float)(appear*fade*0.65);
    out->stretch=(float)(1.15+0.55*progress);
    out->rotation=(float)(sin(age*0.17+index)*0.24);
    out->hue=(float)hash_channel(index,14);
    out->kind=0;
}
/* Contact spirits have a deliberate post-hit start and diverging arcs. */
static void contact_wisp(int index, int local, double frame, double impact,
                         double distance, NemsisGraveSpirit *out) {
    double spawn=impact+hash_channel(index,20)*2.0;
    double age=fmax(0.0,frame-spawn);
    double life=17.0+hash_channel(index,21)*10.0;
    double progress=clamp01(age/life);
    double appear=smooth01((frame-spawn)/2.0);
    double fade=1.0-smooth01((progress-0.45)/0.55);
    double direction=((double)local/(NEMSIS_GRAVE_CONTACT_WISPS-1)-0.5)*2.0;
    double outward=direction*(2.2+hash_channel(index,22)*2.1)*age;
    double sway=sin(age*0.27+index)*(3.0+hash_channel(index,23)*3.0);
    out->x=(float)(distance+outward+sway);
    out->y=(float)(-(2.4+hash_channel(index,24)*2.0)*age);
    out->size=(float)(12.0+hash_channel(index,25)*9.0+progress*7.0);
    out->opacity=(float)(appear*fade*0.70);
    out->stretch=(float)(1.1+progress*0.8);
    out->rotation=(float)(direction*0.32+sin(age*0.19+index)*0.15);
    out->hue=(float)hash_channel(index,26);
    out->kind=1;
}
/* The smallest motes move faster and use independent jitter from the wisps. */
static void spirit_mote(int index, int local, double frame, double release,
                        double impact, double distance, NemsisGraveSpirit *out) {
    double fraction=(local+0.35)/(double)NEMSIS_GRAVE_SPIRIT_MOTES;
    double spawn=release+fraction*(impact-release)+hash_channel(index,30)*2.0;
    double age=fmax(0.0,frame-spawn);
    double life=10.0+hash_channel(index,31)*12.0;
    double progress=clamp01(age/life);
    double appear=smooth01((frame-spawn)/1.2);
    double fade=1.0-smooth01((progress-0.42)/0.58);
    double side=(hash_channel(index,32)-0.5)*2.0;
    double velocity=(1.0+hash_channel(index,33)*3.0)*side;
    out->x=(float)(distance*fraction+velocity*age+sin(age*0.45+index)*2.0);
    out->y=(float)(-(1.5+hash_channel(index,34)*3.0)*age);
    out->size=(float)(1.2+hash_channel(index,35)*2.7);
    out->opacity=(float)(appear*fade*0.85);
    out->stretch=(float)(1.0+hash_channel(index,36)*1.5);
    out->rotation=(float)(side*0.7);
    out->hue=(float)hash_channel(index,37);
    out->kind=2;
}
int nemsis_grave_spirit_sample(int index, double frame, double release,
    double impact, double end, double distance, NemsisGraveSpirit *out) {
    if (!out || index<0 || index>=NEMSIS_GRAVE_SPIRIT_COUNT ||
        !isfinite(frame) || !isfinite(release) || !isfinite(impact) ||
        !isfinite(end) || !isfinite(distance) || frame<0.0 || frame>100000.0 ||
        release<=4.0 || impact<=release || end<=impact+2.0 || end>100000.0 ||
        distance<=0.0 || distance>15000.0) return 0;
    clear_spirit(out);
    if (index<NEMSIS_GRAVE_TRAIL_WISPS) {
        trail_wisp(index,frame,release,impact,distance,out);
    } else if (index<NEMSIS_GRAVE_TRAIL_WISPS+NEMSIS_GRAVE_CONTACT_WISPS) {
        contact_wisp(index,index-NEMSIS_GRAVE_TRAIL_WISPS,frame,impact,distance,out);
    } else {
        spirit_mote(index,index-NEMSIS_GRAVE_TRAIL_WISPS-NEMSIS_GRAVE_CONTACT_WISPS,frame,release,impact,distance,out);
    }
    /* Finish with the director; no lingering state survives cancellation. */
    out->opacity*=(float)(1.0-smooth01((frame-(end-5.0))/5.0));
    return 1;
}
