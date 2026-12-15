#include "ember_serpent_breath.h"
#include <math.h>
static double smooth(double x) { x=fmax(0.0,fmin(1.0,x)); return x*x*(3.0-2.0*x); }
int nemsis_serpent_breath_sample(double frame, double release, double impact, double sustain, NemsisSerpentBreathPhase *out) {
    if (!out || !isfinite(frame) || !isfinite(release) || !isfinite(impact) || !isfinite(sustain) || frame<0 || frame>100000 || release<=6 || impact<=release || sustain<impact || sustain>100000) return 0;
    double fade=1.0-smooth((frame-sustain)/11.0);
    out->pressure=(float)(smooth((frame-3.0)/(release-6.0))*(1.0-smooth((frame-release+3.0)/5.0)));
    out->reach=(float)smooth((frame-release)/(impact-release));
    out->flame=(float)(smooth((frame-release)/3.0)*fade);
    out->contact=(float)(frame>=impact ? (0.7+0.3*smooth((frame-impact)/3.0))*fade : 0.0);
    out->sparks=(float)(frame>=release ? smooth((frame-release)/5.0)*fade : 0.0);
    return 1;
}
