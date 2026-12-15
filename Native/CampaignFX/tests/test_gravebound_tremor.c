#include "../src/gravebound_tremor.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>
int main(void) {
    NemsisGraveTremorPhase p;
    assert(!nemsis_grave_tremor_sample(NAN,18,30,60,&p));
    assert(!nemsis_grave_tremor_sample(0,4,30,60,&p));
    assert(!nemsis_grave_tremor_sample(0,18,18,60,&p));
    assert(!nemsis_grave_tremor_sample(0,18,30,30,&p));
    assert(!nemsis_grave_tremor_sample(0,18,30,60,0));
    assert(nemsis_grave_tremor_sample(10,18,30,60,&p) && p.gathering>0 && p.wave==0 && p.contact==0);
    assert(nemsis_grave_tremor_sample(24,18,30,60,&p) && p.reach>0 && p.reach<1 && p.wave>0 && p.contact==0);
    assert(nemsis_grave_tremor_sample(30,18,30,60,&p) && p.reach==1 && p.contact>0);
    assert(nemsis_grave_tremor_sample(60,18,30,60,&p) && p.wave==0 && p.contact==0 && p.dust==0);
    for (int i=0;i<=600;i++) { assert(nemsis_grave_tremor_sample(i/10.0,18,30,60,&p));
        assert(p.gathering>=0 && p.gathering<=1 && p.reach>=0 && p.reach<=1 && p.wave>=0 && p.wave<=1 && p.contact>=0 && p.contact<=1 && p.dust>=0 && p.dust<=1); }
    puts("Gravebound tremor timing and bounds passed");
}
