#include "../src/gravebound_tremor_spirits.h"
#include <cassert>
int main() {
    NemsisGraveSpirit spirit{};
    assert(nemsis_grave_spirit_sample(0,24,18,30,60,400,&spirit));
    assert(spirit.opacity>0);
}
