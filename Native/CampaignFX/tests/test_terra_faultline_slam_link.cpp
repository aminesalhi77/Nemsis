// Links the Terra Faultline Slam C samplers into a C++ program. This checks that
// the extern "C" header matches the implementation.
//   c++ -std=c++17 -Wall -Wextra -Werror tests/test_terra_faultline_slam_link.cpp /tmp/nemsis-terra.o -lm -o /tmp/terra_link
#include "../src/terra_faultline_slam.h"

#include <cstdio>

int main() {
    NemsisTerraTiming t{24.0, 15.0, 24.0, 52.0};
    NemsisTerraPoint fissures[NEMSIS_TERRA_FISSURE_LINES * NEMSIS_TERRA_FISSURE_POINTS];
    NemsisTerraLight lights[NEMSIS_TERRA_LIGHTS];
    if (!nemsis_terra_fissures(&t, 30.0, 300.0, fissures, NEMSIS_TERRA_FISSURE_LINES, NEMSIS_TERRA_FISSURE_POINTS)) {
        std::fprintf(stderr, "fissures rejected valid input\n");
        return 1;
    }
    if (!nemsis_terra_lights(&t, 30.0, 300.0, lights, NEMSIS_TERRA_LIGHTS)) {
        std::fprintf(stderr, "lights rejected valid input\n");
        return 1;
    }
    if (nemsis_terra_lights(&t, 30.0, 300.0, nullptr, NEMSIS_TERRA_LIGHTS)) {
        std::fprintf(stderr, "NULL output was accepted\n");
        return 1;
    }
    std::printf("terra faultline slam link: ok\n");
    return 0;
}
