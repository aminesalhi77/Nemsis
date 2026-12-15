// Links the Aether Celestial Gale C samplers into a C++ program. This checks that the
// extern "C" header matches the implementation.
//   c++ -std=c++17 -Wall -Wextra -Werror tests/test_aether_celestial_gale_link.cpp /tmp/nemsis-aether.o -lm -o /tmp/aether_link
#include "../src/aether_celestial_gale.h"

#include <cstdio>

int main() {
    NemsisAetherTiming t{24.0, 17.0, 28.0, 56.0};
    NemsisAetherPoint ribbons[NEMSIS_AETHER_RIBBONS * NEMSIS_AETHER_RIBBON_POINTS];
    NemsisAetherLight lights[NEMSIS_AETHER_LIGHTS];
    if (!nemsis_aether_ribbons(&t, 22.0, 300.0, ribbons, NEMSIS_AETHER_RIBBONS, NEMSIS_AETHER_RIBBON_POINTS)) {
        std::fprintf(stderr, "ribbons rejected valid input\n");
        return 1;
    }
    if (!nemsis_aether_lights(&t, 22.0, 300.0, lights, NEMSIS_AETHER_LIGHTS)) {
        std::fprintf(stderr, "lights rejected valid input\n");
        return 1;
    }
    if (nemsis_aether_lights(&t, 22.0, 300.0, nullptr, NEMSIS_AETHER_LIGHTS)) {
        std::fprintf(stderr, "NULL output was accepted\n");
        return 1;
    }
    std::printf("aether celestial gale link: ok\n");
    return 0;
}
