#include "../src/gravebound_tremor_spirits.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>
int main(void) {
    NemsisGraveSpirit a,b;
    assert(!nemsis_grave_spirit_sample(-1,20,18,30,60,400,&a));
    assert(!nemsis_grave_spirit_sample(NEMSIS_GRAVE_SPIRIT_COUNT,20,18,30,60,400,&a));
    assert(!nemsis_grave_spirit_sample(0,NAN,18,30,60,400,&a));
    assert(!nemsis_grave_spirit_sample(0,20,18,18,60,400,&a));
    assert(!nemsis_grave_spirit_sample(0,20,18,30,60,0,&a));
    assert(!nemsis_grave_spirit_sample(0,20,18,30,60,400,0));
    for (int i=0;i<NEMSIS_GRAVE_SPIRIT_COUNT;++i) {
        for (int step=0;step<=600;++step) {
            double frame=step/10.0;
            assert(nemsis_grave_spirit_sample(i,frame,18,30,60,400,&a));
            assert(nemsis_grave_spirit_sample(i,frame,18,30,60,400,&b));
            assert(isfinite(a.x) && isfinite(a.y) && isfinite(a.rotation));
            assert(isfinite(a.size) && isfinite(a.stretch));
            assert(a.x==b.x && a.y==b.y && a.opacity==b.opacity && a.hue==b.hue);
            assert(a.size>=0 && a.size<=100 && a.stretch>=1 && a.stretch<=3);
            assert(a.opacity>=0 && a.opacity<=1 && a.hue>=0 && a.hue<=1);
            assert(a.kind>=0 && a.kind<=2);
            if (frame<18.0) assert(a.opacity==0);
            if (i>=NEMSIS_GRAVE_TRAIL_WISPS && i<NEMSIS_GRAVE_TRAIL_WISPS+NEMSIS_GRAVE_CONTACT_WISPS && frame<30.0) assert(a.opacity==0);
            if (frame>=60.0) assert(a.opacity==0);
        }
    }
    assert(nemsis_grave_spirit_sample(0,24,18,30,60,400,&a) && a.opacity>0);
    assert(nemsis_grave_spirit_sample(NEMSIS_GRAVE_TRAIL_WISPS,24,18,30,60,400,&a) && a.opacity==0);
    puts("Gravebound spirits timing, seeking and bounds passed");
}
