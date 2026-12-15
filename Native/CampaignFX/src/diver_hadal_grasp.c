#include "diver_hadal_grasp.h"
#include <math.h>
static double smooth(double x) { x=fmax(0.0,fmin(1.0,x)); return x*x*(3.0-2.0*x); }
int nemsis_diver_hadal_sample(double frame, double release, double impact, double sustain, NemsisDiverHadalPhase *out) {
    if (!out || !isfinite(frame) || !isfinite(release) || !isfinite(impact) || !isfinite(sustain) || frame<0 || frame>100000 || release<=5 || impact<=release || sustain<impact || sustain>100000) return 0;
    double fade=1.0-smooth((frame-sustain)/11.0);
    out->charge=(float)(smooth((frame-2.0)/(release-5.0))*(1.0-smooth((frame-release+2.0)/5.0)));
    out->reach=(float)smooth((frame-release)/(impact-release));
    out->tendrils=(float)(smooth((frame-release)/3.0)*fade);
    out->contact=(float)(frame>=impact ? (0.65+0.35*smooth((frame-impact)/2.0))*fade : 0.0);
    out->motes=(float)(frame>=release ? smooth((frame-release)/4.0)*fade : 0.0);
    return 1;
}
