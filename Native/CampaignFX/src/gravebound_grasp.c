#include "gravebound_grasp.h"
#include <math.h>

static double clamp01(double v) { return fmax(0.0,fmin(1.0,v)); }
static double smooth(double v) { v=clamp01(v); return v*v*(3.0-2.0*v); }
static int valid_clock(double frame, double release, double impact, double sustain, double end) {
    return isfinite(frame) && isfinite(release) && isfinite(impact) &&
        isfinite(sustain) && isfinite(end) && frame>=0.0 && frame<=100000.0 &&
        release>5.0 && impact>release && sustain>=impact && end>sustain && end<=100000.0;
}
int nemsis_grave_grasp_phase(double frame, double release, double impact,
    double sustain, double end, NemsisGraveGraspPhase *out) {
    if (!out || !valid_clock(frame,release,impact,sustain,end)) return 0;
    const double fade=1.0-smooth((frame-sustain)/(end-sustain));
    out->charge=(float)(smooth((frame-2.0)/(release-4.0))*(1.0-smooth((frame-release+2.0)/4.0)));
    out->reach=(float)smooth((frame-release)/(impact-release));
    out->body=(float)(smooth((frame-release)/2.5)*fade);
    out->contact=(float)(frame>=impact ? (1.0-smooth((frame-impact)/10.0))*fade : 0.0);
    out->curl=(float)(frame>=impact ? smooth((frame-impact)/4.0)*fade : 0.0);
    out->fade=(float)fade;
    return 1;
}

/*
 * Five independently bending fingers follow one moving leading point. The
 * original claw-to-target socket and presentation clock are the only inputs.
 * The hand is visual geometry, never a collider or a source of damage.
 */
int nemsis_grave_grasp_joint(int finger, int joint, double frame, double release,
    double impact, double sustain, double end, double distance, NemsisGraveGraspJoint *out) {
    if (!out || finger<0 || finger>=NEMSIS_GRASP_FINGERS || joint<0 ||
        joint>=NEMSIS_GRASP_JOINTS || !isfinite(distance) || distance<=0.0 || distance>15000.0) return 0;
    NemsisGraveGraspPhase phase;
    if (!nemsis_grave_grasp_phase(frame,release,impact,sustain,end,&phase)) return 0;
    const double t=(double)joint/(NEMSIS_GRASP_JOINTS-1);
    const double side=(finger-2.0)/2.0;
    const double spread=side*(22.0+fabs(side)*9.0);
    const double jaw=phase.curl;
    const double breathing=sin(frame*0.32+finger*1.27+t*2.0)*2.5;
    const double tip_extent=24.0+((finger==2) ? 12.0 : 5.0*(2.0-fabs(finger-2.0)));
    const double grow=smooth((frame-release-(double)finger*0.35)/4.0);
    const double leading=distance*(double)phase.reach;
    const double bend=(1.0-jaw*0.75)*spread*t + breathing*t;
    const double claw_bend=jaw*side*18.0*t*t;
    out->x=(float)(leading-tip_extent*(1.0-t)*grow-jaw*12.0*t*t);
    out->y=(float)(bend-claw_bend);
    out->width=(float)((6.0-4.6*t)*grow);
    out->opacity=(float)(phase.body*grow);
    return 1;
}
