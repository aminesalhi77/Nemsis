#include "sovereign_faultbreaker.h"
#include <math.h>
static double smooth(double x) { x=fmax(0.0,fmin(1.0,x)); return x*x*(3.0-2.0*x); }
int nemsis_faultbreaker_sample(double frame, double release, double impact, double end, NemsisFaultbreakerPhase *out) {
    if (!out || !isfinite(frame) || !isfinite(release) || !isfinite(impact) || !isfinite(end) || frame<0 || frame>100000 || release<=8 || impact<=release || end<=impact || end>100000) return 0;
    double fade=1.0-smooth((frame-(end-10.0))/10.0);
    out->charge=(float)(smooth((frame-3.0)/(release-8.0))*(1.0-smooth((frame-release+3.0)/4.0)));
    out->origin=(float)(frame>=release ? (1.0-smooth((frame-release)/9.0)) : 0.0);
    out->reach=(float)smooth((frame-release)/(impact-release));
    out->fissure=(float)(frame>=release ? smooth((frame-release)/3.0)*fade : 0.0);
    out->impact=(float)(frame>=impact ? (1.0-smooth((frame-impact)/12.0)) : 0.0);
    out->debris=(float)(frame>=impact ? smooth((frame-impact)/2.0)*fade : 0.0);
    return 1;
}
