#include "../src/king_royal_eclipse.h"
#include <cassert>

// Linked from C++ to confirm extern "C" linkage of the Royal Eclipse sampler.
int main() {
    NemsisKingPhase phase{};
    assert(nemsis_king_phase(24, 24.0, 18.0, 30.0, 72.0, 120.0, &phase));
    assert(phase.reach > 0.0f && phase.reach < 1.0f);
    return 0;
}
