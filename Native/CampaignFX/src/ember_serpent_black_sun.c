#include "ember_serpent_black_sun.h"
#include <math.h>
static double smooth(double x) { x=fmax(0.0,fmin(1.0,x)); return x*x*(3.0-2.0*x); }
int nemsis_black_sun_sample(double frame, double release, double impact, double end, NemsisBlackSunPhase *out) {
    if (!out || !isfinite(frame) || !isfinite(release) || !isfinite(impact) || !isfinite(end) || frame<0 || frame>100000 || release<=8 || impact<=release || end<=impact+4 || end>100000) return 0;
    double grow=smooth((frame-4.0)/(release-7.0));
    double fade=1.0-smooth((frame-impact+2.0)/7.0);
    out->charge=(float)grow;
    out->travel=(float)smooth((frame-release)/(impact-release));
    out->orb=(float)(grow*fade);
    out->impact=(float)(frame>=impact ? 1.0-smooth((frame-impact)/17.0) : 0.0);
    out->embers=(float)(frame>=impact ? smooth((frame-impact)/3.0)*(1.0-smooth((frame-(end-12.0))/12.0)) : 0.0);
    return 1;
}
