// Links the Aqua Tidal Surge C samplers into a C++ program. This checks that the
// extern "C" header matches the implementation.
//   c++ -std=c++17 -Wall -Wextra -Werror tests/test_aqua_tidal_surge_link.cpp /tmp/nemsis-aqua.o -lm -o /tmp/aqua_link
#include "../src/aqua_tidal_surge.h"

#include <cstdio>

int main() {
    NemsisAquaTiming t{24.0, 16.0, 25.0, 48.0};
    NemsisAquaPoint body[2 * NEMSIS_AQUA_BODY_COLUMNS];
    NemsisAquaLight lights[NEMSIS_AQUA_LIGHTS];
    if (!nemsis_aqua_body(&t, 30.0, 300.0, body, NEMSIS_AQUA_BODY_COLUMNS)) {
        std::fprintf(stderr, "body rejected valid input\n");
        return 1;
    }
    if (!nemsis_aqua_lights(&t, 30.0, 300.0, lights, NEMSIS_AQUA_LIGHTS)) {
        std::fprintf(stderr, "lights rejected valid input\n");
        return 1;
    }
    if (nemsis_aqua_lights(&t, 30.0, 300.0, nullptr, NEMSIS_AQUA_LIGHTS)) {
        std::fprintf(stderr, "NULL output was accepted\n");
        return 1;
    }
    std::printf("aqua tidal surge link: ok\n");
    return 0;
}
