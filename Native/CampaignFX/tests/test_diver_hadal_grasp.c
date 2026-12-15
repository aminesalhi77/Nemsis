#include "../src/diver_hadal_grasp.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>
int main(void) {
    NemsisDiverHadalPhase p;
    assert(!nemsis_diver_hadal_sample(NAN,18,30,34,&p));
    assert(!nemsis_diver_hadal_sample(0,5,30,34,&p));
    assert(!nemsis_diver_hadal_sample(0,18,18,34,&p));
    assert(!nemsis_diver_hadal_sample(0,18,30,29,&p));
    assert(!nemsis_diver_hadal_sample(0,18,30,34,0));
    assert(nemsis_diver_hadal_sample(10,18,30,34,&p) && p.charge>0 && p.tendrils==0 && p.contact==0);
    assert(nemsis_diver_hadal_sample(24,18,30,34,&p) && p.reach>0 && p.reach<1 && p.tendrils>0 && p.contact==0);
    assert(nemsis_diver_hadal_sample(30,18,30,34,&p) && p.reach==1 && p.contact>0);
    assert(nemsis_diver_hadal_sample(50,18,30,34,&p) && p.tendrils==0 && p.contact==0 && p.motes==0);
    for (int i=0;i<=600;i++) { assert(nemsis_diver_hadal_sample(i/10.0,18,30,34,&p));
        assert(p.charge>=0 && p.charge<=1 && p.reach>=0 && p.reach<=1 && p.tendrils>=0 && p.tendrils<=1 && p.contact>=0 && p.contact<=1 && p.motes>=0 && p.motes<=1); }
    puts("Diver hadal timing and bounds passed");
}
