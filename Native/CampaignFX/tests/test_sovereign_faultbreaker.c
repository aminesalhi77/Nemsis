#include "../src/sovereign_faultbreaker.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>
int main(void) {
    NemsisFaultbreakerPhase p;
    assert(!nemsis_faultbreaker_sample(NAN,28,38,68,&p));
    assert(!nemsis_faultbreaker_sample(0,8,38,68,&p));
    assert(!nemsis_faultbreaker_sample(0,28,28,68,&p));
    assert(!nemsis_faultbreaker_sample(0,28,38,38,&p));
    assert(!nemsis_faultbreaker_sample(0,28,38,68,0));
    assert(nemsis_faultbreaker_sample(18,28,38,68,&p) && p.charge>0 && p.fissure==0 && p.impact==0);
    assert(nemsis_faultbreaker_sample(28,28,38,68,&p) && p.origin>0 && p.reach==0 && p.impact==0);
    assert(nemsis_faultbreaker_sample(33,28,38,68,&p) && p.reach>0 && p.reach<1 && p.fissure>0 && p.impact==0);
    assert(nemsis_faultbreaker_sample(38,28,38,68,&p) && p.reach==1 && p.impact>0);
    assert(nemsis_faultbreaker_sample(68,28,38,68,&p) && p.fissure==0 && p.impact==0 && p.debris==0);
    for (int i=0;i<=680;i++) {
        assert(nemsis_faultbreaker_sample(i/10.0,28,38,68,&p));
        assert(p.charge>=0 && p.charge<=1 && p.origin>=0 && p.origin<=1 && p.reach>=0 && p.reach<=1);
        assert(p.fissure>=0 && p.fissure<=1 && p.impact>=0 && p.impact<=1 && p.debris>=0 && p.debris<=1);
    }
    puts("Faultbreaker phase, input and bounds checks passed");
}
