#include "../src/ember_serpent_black_sun.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>
int main(void) {
    NemsisBlackSunPhase p, again;
    assert(!nemsis_black_sun_sample(NAN,48,72,120,&p));
    assert(!nemsis_black_sun_sample(0,8,72,120,&p));
    assert(!nemsis_black_sun_sample(0,48,48,120,&p));
    assert(!nemsis_black_sun_sample(0,48,72,72,&p));
    assert(!nemsis_black_sun_sample(0,48,72,120,0));
    assert(nemsis_black_sun_sample(24,48,72,120,&p) && p.charge>0 && p.travel==0 && p.orb>0 && p.impact==0);
    assert(nemsis_black_sun_sample(48,48,72,120,&p) && p.travel==0 && p.orb>0 && p.impact==0);
    assert(nemsis_black_sun_sample(60,48,72,120,&p) && p.travel>0 && p.travel<1 && p.orb>0 && p.impact==0);
    assert(nemsis_black_sun_sample(72,48,72,120,&p) && p.travel==1 && p.impact>0);
    assert(nemsis_black_sun_sample(120,48,72,120,&p) && p.orb==0 && p.impact==0 && p.embers==0);
    float previous=0;
    for (int i=0;i<=1200;i++) {
        assert(nemsis_black_sun_sample(i/10.0,48,72,120,&p));
        assert(nemsis_black_sun_sample(i/10.0,48,72,120,&again));
        assert(p.travel==again.travel && p.orb==again.orb && p.impact==again.impact);
        assert(p.travel>=previous); previous=p.travel;
        assert(p.charge>=0 && p.charge<=1 && p.travel>=0 && p.travel<=1 && p.orb>=0 && p.orb<=1 && p.impact>=0 && p.impact<=1 && p.embers>=0 && p.embers<=1);
    }
    puts("Black Sun timing, determinism, direction and bounds passed");
}
