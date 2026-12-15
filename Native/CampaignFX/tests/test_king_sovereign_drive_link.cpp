#include "../src/king_sovereign_drive.h"
#include <cassert>

// Linked from C++ to confirm extern "C" linkage of the Sovereign Drive samplers.
int main() {
    NemsisDriveTiming t{24.0, 11.0, 30.0, 39.0, 34.0, 60.0, 120.0};
    NemsisDrivePhase p{};
    assert(nemsis_drive_phase(&t, 30.0, &p));
    assert(p.drive == 1.0f);
    return 0;
}
