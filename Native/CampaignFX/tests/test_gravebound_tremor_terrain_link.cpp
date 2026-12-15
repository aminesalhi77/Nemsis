#include "../src/gravebound_tremor_terrain.h"
#include <cassert>
int main() {
    NemsisGraveTremorObject object{};
    assert(nemsis_grave_terrain_sample(0,24,18,30,60,400,&object));
    assert(object.opacity>0);
}
