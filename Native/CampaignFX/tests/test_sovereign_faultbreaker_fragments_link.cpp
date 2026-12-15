#include "../src/sovereign_faultbreaker_fragments.h"
#include <cassert>
int main() {
    NemsisFaultFragment fragment{};
    assert(nemsis_fault_fragment_sample(0, 34, 28, 38, 68, 400, &fragment));
    assert(fragment.opacity > 0.0f);
    return 0;
}
