#include "../src/sovereign_faultbreaker_profiles.h"
#include <cassert>
int main() {
    NemsisFaultProfile profile{};
    assert(nemsis_fault_profile_for_fragment(3, 400.0, &profile));
    assert(profile.facet_light > 0.0f);
    return 0;
}
