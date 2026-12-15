// Link the real C implementation from C++ so a missing extern "C" is caught.
#include "../src/island_stardust.h"
#include <cassert>
int main() {
    NemsisStardustParticle particle{};
    assert(nemsis_island_stardust_particle(0, 1.0, &particle) == 1);
    return 0;
}
