#include "sovereign_aetherfall.h"
#include <math.h>
static double smooth(double x) { x=fmax(0.0,fmin(1.0,x)); return x*x*(3.0-2.0*x); }
int nemsis_aetherfall_sample(double frame, double launch, double apex, double impact, double end, NemsisAetherfallPhase *out) {
    if (!out || !isfinite(frame) || !isfinite(launch) || !isfinite(apex) || !isfinite(impact) || !isfinite(end) || frame<0 || frame>100000 || launch<=2 || apex<=launch || impact<=apex || end<=impact+2 || end>100000) return 0;
    double fade=1.0-smooth((frame-(end-12.0))/12.0);
    out->charge=(float)(smooth(frame/launch)*(1.0-smooth((frame-impact+4.0)/5.0)));
    out->launch=(float)(frame>=launch ? 1.0-smooth((frame-launch)/10.0) : 0.0);
    out->flight=(float)(smooth((frame-launch)/4.0)*(1.0-smooth((frame-impact)/5.0)));
    out->landing=(float)(frame>=impact ? 1.0-smooth((frame-impact)/14.0) : 0.0);
    out->motes=(float)(frame>=impact ? smooth((frame-impact)/2.0)*fade : 0.0);
    return 1;
}
