#include "../src/prism_spectrum_fracture.h"
#include <cassert>

// Linked from C++ to confirm extern "C" linkage of the Prism Spectrum Fracture samplers.
int main() {
    NemsisPrismTiming t{24.0, 17.0, 28.0, 56.0};
    NemsisPrismLight lights[NEMSIS_PRISM_LIGHTS];
    assert(nemsis_prism_lights(&t, 30.0, 300.0, lights, NEMSIS_PRISM_LIGHTS) == 1);
    assert(lights[2].strength > 0.0f);
    return 0;
}
