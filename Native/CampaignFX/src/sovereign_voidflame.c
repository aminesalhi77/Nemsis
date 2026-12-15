#include "sovereign_voidflame.h"
#include <math.h>
static double clamp01(double x) { return fmax(0.0, fmin(1.0, x)); }
static double smooth(double x) { x = clamp01(x); return x*x*(3.0-2.0*x); }
int nemsis_voidflame_sample(double frame, double release, double impact,
                            double sustain_end, NemsisVoidflamePhase *out) {
    if (!out || !isfinite(frame) || !isfinite(release) || !isfinite(impact) ||
        !isfinite(sustain_end) || frame < 0.0 || frame > 100000.0 ||
        release <= 6.0 || impact <= release || sustain_end < impact || sustain_end > 100000.0) return 0;
    const double fade = 1.0 - smooth((frame - sustain_end) / 9.0);
    out->charge = (float)(smooth((frame - 3.0)/(release - 6.0)) * (1.0 - smooth((frame - release + 3.0)/5.0)));
    out->reach = (float)smooth((frame - release)/(impact - release));
    out->stream = (float)(smooth((frame - release)/3.0) * fade);
    out->contact = (float)(frame >= impact ? (0.6 + 0.4 * smooth((frame-impact)/2.0)) * fade : 0.0);
    out->embers = (float)(frame >= release ? smooth((frame-release)/5.0) * fade : 0.0);
    return 1;
}
