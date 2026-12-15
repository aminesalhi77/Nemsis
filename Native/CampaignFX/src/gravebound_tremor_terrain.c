#include "gravebound_tremor_terrain.h"
#include <math.h>
#include <stdint.h>

static double clamp01(double x) { return fmax(0.0, fmin(1.0, x)); }
static double ease(double x) { x=clamp01(x); return x*x*(3.0-2.0*x); }
static double random01(uint32_t x) {
    x ^= x >> 16;
    x *= UINT32_C(0x7feb352d);
    x ^= x >> 15;
    x *= UINT32_C(0x846ca68b);
    x ^= x >> 16;
    return (double)x / 4294967295.0;
}
static double channel(int index, uint32_t salt) {
    return random01((uint32_t)(index+1)*UINT32_C(0x9e3779b9)+salt);
}
static void clear_object(NemsisGraveTremorObject *out) {
    out->x=0.0f; out->y=0.0f; out->width=0.0f; out->height=0.0f;
    out->rotation=0.0f; out->opacity=0.0f; out->glow=0.0f; out->kind=0;
}
/* Grave markers rise in alternating, uneven intervals and settle slowly. */
static void sample_marker(int index, double frame, double release, double impact,
                          double end, double distance, NemsisGraveTremorObject *out) {
    double fraction=(index+0.65)/(NEMSIS_GRAVE_MARKERS+0.4);
    double spawn=release+fraction*(impact-release);
    double age=frame-spawn;
    double rise=ease(age/3.5);
    double settle=ease((frame-(end-15.0))/15.0);
    double side=(index%2==0) ? -1.0 : 1.0;
    double lean=(channel(index, 18)-0.5)*0.34;
    double rumble=sin(age*0.8+index)*exp(-fmax(age,0.0)*0.2);
    out->x=(float)(distance*fraction+side*(2.0+channel(index, 19)*5.0));
    out->y=(float)(side*4.0+8.0*(1.0-rise)+5.0*settle);
    out->width=(float)(15.0+channel(index,20)*12.0);
    out->height=(float)((28.0+channel(index,21)*30.0)*rise);
    out->rotation=(float)(lean+rumble*0.07);
    out->opacity=(float)(rise*(1.0-settle));
    out->glow=(float)(rise*(1.0-ease(age/17.0))*(1.0-settle));
    out->kind=0;
}
/* Stone chips have their own deterministic ballistic trajectory and cooling. */
static void sample_chip(int index, double frame, double release, double impact,
                        double distance, NemsisGraveTremorObject *out) {
    int local=index-NEMSIS_GRAVE_MARKERS;
    int target_burst=local >= NEMSIS_GRAVE_CHIPS/2;
    int slot=local % (NEMSIS_GRAVE_CHIPS/2);
    double fraction=target_burst ? 1.0 : (slot+0.5)/(NEMSIS_GRAVE_CHIPS/2);
    double spawn=target_burst ? impact : release+fraction*(impact-release);
    double age=fmax(0.0,frame-spawn);
    double lifetime=13.0+channel(index,30)*13.0;
    double normalized=clamp01(age/lifetime);
    double visible=ease((frame-spawn)/1.5)*(1.0-ease((normalized-0.55)/0.45));
    double direction=(channel(index,31)-0.5)*2.0;
    double horizontal=(2.0+channel(index,32)*4.0)*direction;
    double vertical=2.0+channel(index,33)*3.4;
    out->x=(float)(distance*fraction+horizontal*age);
    out->y=(float)(-fmax(0.0,vertical*age-0.15*age*age));
    out->width=(float)(3.0+channel(index,34)*6.0);
    out->height=(float)(5.0+channel(index,35)*10.0);
    out->rotation=(float)((channel(index,36)-0.5)*2.0+age*(channel(index,37)-0.5)*0.16);
    out->opacity=(float)visible;
    out->glow=(float)(visible*(1.0-ease(normalized*1.4)));
    out->kind=target_burst ? 2 : 1;
}
int nemsis_grave_terrain_sample(int index, double frame, double release,
    double impact, double end, double distance, NemsisGraveTremorObject *out) {
    if (!out || index<0 || index>=NEMSIS_GRAVE_TERRAIN_COUNT ||
        !isfinite(frame) || !isfinite(release) || !isfinite(impact) ||
        !isfinite(end) || !isfinite(distance) || frame<0.0 || frame>100000.0 ||
        release<=4.0 || impact<=release || end<=impact+2.0 || end>100000.0 ||
        distance<=0.0 || distance>15000.0) return 0;
    clear_object(out);
    if (index<NEMSIS_GRAVE_MARKERS) sample_marker(index,frame,release,impact,end,distance,out);
    else sample_chip(index,frame,release,impact,distance,out);
    return 1;
}
