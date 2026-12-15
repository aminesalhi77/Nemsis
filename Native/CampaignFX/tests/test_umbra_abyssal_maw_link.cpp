// Links the Umbra Abyssal Maw C samplers into a C++ program. This checks that the
// extern "C" header matches the implementation.
//   c++ -std=c++17 -Wall -Wextra -Werror tests/test_umbra_abyssal_maw_link.cpp /tmp/nemsis-umbra.o -lm -o /tmp/umbra_link
#include "../src/umbra_abyssal_maw.h"

#include <cstdio>

int main() {
    NemsisUmbraTiming t{24.0, 17.0, 28.0, 33.0, 56.0};
    NemsisUmbraPoint arcs[NEMSIS_UMBRA_IMPACT_ARCS * NEMSIS_UMBRA_IMPACT_POINTS];
    NemsisUmbraLight lights[NEMSIS_UMBRA_LIGHTS];
    if (!nemsis_umbra_impact_arcs(&t, 28.0, 180.0, arcs, NEMSIS_UMBRA_IMPACT_ARCS, NEMSIS_UMBRA_IMPACT_POINTS)) {
        std::fprintf(stderr, "impact arcs rejected valid input\n");
        return 1;
    }
    if (!nemsis_umbra_lights(&t, 28.0, 180.0, lights, NEMSIS_UMBRA_LIGHTS)) {
        std::fprintf(stderr, "lights rejected valid input\n");
        return 1;
    }
    if (nemsis_umbra_lights(&t, 28.0, 180.0, nullptr, NEMSIS_UMBRA_LIGHTS)) {
        std::fprintf(stderr, "NULL output was accepted\n");
        return 1;
    }
    std::printf("umbra abyssal maw link: ok\n");
    return 0;
}
