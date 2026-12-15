// Links the Pyro Cinder Cast C samplers into a C++ program. This checks that the
// extern "C" header matches the implementation.
//   c++ -std=c++17 -Wall -Wextra -Werror tests/test_pyro_cinder_cast_link.cpp /tmp/nemsis-pyro.o -lm -o /tmp/pyro_link
#include "../src/pyro_cinder_cast.h"

#include <cstdio>

int main() {
    NemsisPyroTiming t{24.0, 17.0, 28.0, 52.0};
    NemsisPyroPoint bolt[2 * NEMSIS_PYRO_BOLT_COLUMNS];
    NemsisPyroLight lights[NEMSIS_PYRO_LIGHTS];
    if (!nemsis_pyro_bolt(&t, 22.0, 300.0, bolt, NEMSIS_PYRO_BOLT_COLUMNS)) {
        std::fprintf(stderr, "bolt rejected valid input\n");
        return 1;
    }
    if (!nemsis_pyro_lights(&t, 22.0, 300.0, lights, NEMSIS_PYRO_LIGHTS)) {
        std::fprintf(stderr, "lights rejected valid input\n");
        return 1;
    }
    if (nemsis_pyro_lights(&t, 22.0, 300.0, nullptr, NEMSIS_PYRO_LIGHTS)) {
        std::fprintf(stderr, "NULL output was accepted\n");
        return 1;
    }
    std::printf("pyro cinder cast link: ok\n");
    return 0;
}
