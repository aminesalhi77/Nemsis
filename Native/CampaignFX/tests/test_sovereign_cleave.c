#include "../src/sovereign_cleave.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>
#include <string.h>
int main(void) {
    NemsisCleavePhase p, q;
    NemsisCleaveShard a, b;
    assert(!nemsis_cleave_phase(NAN, &p));
    assert(!nemsis_cleave_phase(0, NULL));
    assert(nemsis_cleave_phase(-0.8, &p) && p.charge == 0 && p.impact == 0);
    assert(nemsis_cleave_phase(-0.3, &p) && p.charge > 0 && p.impact == 0 && p.fracture == 0);
    assert(nemsis_cleave_phase(0, &p) && p.impact > 0 && p.sweep_opacity > 0);
    assert(nemsis_cleave_phase(1.0, &p) && p.impact == 0 && p.fracture == 0 && p.shards == 0);
    assert(!nemsis_cleave_shard(-1, 0.1, &a));
    assert(!nemsis_cleave_shard(36, 0.1, &a));
    assert(!nemsis_cleave_shard(0, -0.1, &a));
    assert(!nemsis_cleave_shard(0, NAN, &a));
    for (int i=0; i<36; ++i) for (int j=0; j<=85; ++j) {
        const double t=j/100.0;
        assert(nemsis_cleave_shard(i,t,&a) && nemsis_cleave_shard(i,t,&b));
        assert(memcmp(&a,&b,sizeof a)==0);
        assert(isfinite(a.x) && isfinite(a.y) && isfinite(a.angle));
        assert(a.alpha>=0 && a.alpha<=1 && a.length>0 && a.width>0);
        assert(nemsis_cleave_phase(t,&p) && nemsis_cleave_phase(t,&q));
        assert(memcmp(&p,&q,sizeof p)==0);
    }
    puts("Sovereign cleave phase and shard checks passed");
    return 0;
}
