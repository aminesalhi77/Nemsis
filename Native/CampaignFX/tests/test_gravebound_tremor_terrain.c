#include "../src/gravebound_tremor_terrain.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>
int main(void) {
    NemsisGraveTremorObject a,b;
    assert(!nemsis_grave_terrain_sample(-1,20,18,30,60,400,&a));
    assert(!nemsis_grave_terrain_sample(NEMSIS_GRAVE_TERRAIN_COUNT,20,18,30,60,400,&a));
    assert(!nemsis_grave_terrain_sample(0,NAN,18,30,60,400,&a));
    assert(!nemsis_grave_terrain_sample(0,20,18,18,60,400,&a));
    assert(!nemsis_grave_terrain_sample(0,20,18,30,60,0,&a));
    assert(!nemsis_grave_terrain_sample(0,20,18,30,60,400,0));
    for (int i=0; i<NEMSIS_GRAVE_TERRAIN_COUNT; ++i) {
        for (int step=0; step<=600; ++step) {
            double frame=step/10.0;
            assert(nemsis_grave_terrain_sample(i,frame,18,30,60,400,&a));
            assert(nemsis_grave_terrain_sample(i,frame,18,30,60,400,&b));
            assert(isfinite(a.x) && isfinite(a.y) && isfinite(a.rotation));
            assert(a.x==b.x && a.y==b.y && a.opacity==b.opacity && a.glow==b.glow);
            assert(a.width>=0 && a.height>=0 && a.width<=100 && a.height<=100);
            assert(a.opacity>=0 && a.opacity<=1 && a.glow>=0 && a.glow<=1);
            assert(a.kind>=0 && a.kind<=2);
            if (frame<18.0) assert(a.opacity==0);
            if (i>=NEMSIS_GRAVE_MARKERS+NEMSIS_GRAVE_CHIPS/2 && frame<30.0) assert(a.opacity==0);
        }
    }
    assert(nemsis_grave_terrain_sample(0,24,18,30,60,400,&a) && a.opacity>0);
    assert(nemsis_grave_terrain_sample(11,24,18,30,60,400,&a) && a.opacity==0);
    puts("Gravebound terrain timing, seeking and bounds passed");
}
