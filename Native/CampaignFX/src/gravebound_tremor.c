#include "gravebound_tremor.h"
#include <math.h>
static double smooth(double x) { x=fmax(0.0,fmin(1.0,x)); return x*x*(3.0-2.0*x); }
int nemsis_grave_tremor_sample(double frame, double release, double impact, double end, NemsisGraveTremorPhase *out) {
    if (!out || !isfinite(frame) || !isfinite(release) || !isfinite(impact) || !isfinite(end) || frame<0 || frame>100000 || release<=4 || impact<=release || end<=impact+2 || end>100000) return 0;
    double fade=1.0-smooth((frame-(end-12.0))/12.0);
    out->gathering=(float)(smooth((frame-2.0)/(release-4.0))*(1.0-smooth((frame-release+2.0)/4.0)));
    out->reach=(float)smooth((frame-release)/(impact-release));
    out->wave=(float)(frame>=release ? smooth((frame-release)/2.0)*fade : 0.0);
    out->contact=(float)(frame>=impact ? 1.0-smooth((frame-impact)/12.0) : 0.0);
    out->dust=(float)(frame>=release ? smooth((frame-release)/5.0)*fade : 0.0);
    return 1;
}
