#include "../src/sovereign_aetherfall.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>
int main(void) {
    NemsisAetherfallPhase p;
    assert(!nemsis_aetherfall_sample(NAN,10,27,38,72,&p));
    assert(!nemsis_aetherfall_sample(0,10,10,38,72,&p));
    assert(!nemsis_aetherfall_sample(0,10,27,27,72,&p));
    assert(!nemsis_aetherfall_sample(0,10,27,38,38,&p));
    assert(!nemsis_aetherfall_sample(0,10,27,38,72,0));
    assert(nemsis_aetherfall_sample(5,10,27,38,72,&p) && p.charge>0 && p.launch==0 && p.landing==0);
    assert(nemsis_aetherfall_sample(10,10,27,38,72,&p) && p.launch>0 && p.landing==0);
    assert(nemsis_aetherfall_sample(27,10,27,38,72,&p) && p.flight>0 && p.landing==0);
    assert(nemsis_aetherfall_sample(38,10,27,38,72,&p) && p.landing>0);
    assert(nemsis_aetherfall_sample(72,10,27,38,72,&p) && p.charge==0 && p.flight==0 && p.landing==0 && p.motes==0);
    for (int i=0;i<=720;i++) { assert(nemsis_aetherfall_sample(i/10.0,10,27,38,72,&p));
        assert(p.charge>=0 && p.charge<=1 && p.launch>=0 && p.launch<=1 && p.flight>=0 && p.flight<=1 && p.landing>=0 && p.landing<=1 && p.motes>=0 && p.motes<=1); }
    puts("Aetherfall timing and bounds passed");
}
