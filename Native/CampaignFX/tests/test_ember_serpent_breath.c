#include "../src/ember_serpent_breath.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>
int main(void) {
    NemsisSerpentBreathPhase p;
    assert(!nemsis_serpent_breath_sample(NAN,23,36,48,&p));
    assert(!nemsis_serpent_breath_sample(0,6,36,48,&p));
    assert(!nemsis_serpent_breath_sample(0,23,23,48,&p));
    assert(!nemsis_serpent_breath_sample(0,23,36,35,&p));
    assert(!nemsis_serpent_breath_sample(0,23,36,48,0));
    assert(nemsis_serpent_breath_sample(12,23,36,48,&p) && p.pressure>0 && p.flame==0 && p.contact==0);
    assert(nemsis_serpent_breath_sample(29,23,36,48,&p) && p.reach>0 && p.reach<1 && p.flame>0 && p.contact==0);
    assert(nemsis_serpent_breath_sample(36,23,36,48,&p) && p.reach==1 && p.contact>0);
    assert(nemsis_serpent_breath_sample(60,23,36,48,&p) && p.flame==0 && p.contact==0 && p.sparks==0);
    for (int i=0;i<=720;i++) { assert(nemsis_serpent_breath_sample(i/10.0,23,36,48,&p));
        assert(p.pressure>=0 && p.pressure<=1 && p.reach>=0 && p.reach<=1 && p.flame>=0 && p.flame<=1 && p.contact>=0 && p.contact<=1 && p.sparks>=0 && p.sparks<=1); }
    puts("Ember serpent breath timing and bounds passed");
}
