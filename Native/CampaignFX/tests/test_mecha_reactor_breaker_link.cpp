// Links the Mecha Reactor Breaker C samplers into a C++ program. This checks that the
// extern "C" header matches the implementation.
//   c++ -std=c++17 -Wall -Wextra -Werror tests/test_mecha_reactor_breaker_link.cpp /tmp/nemsis-mecha.o -lm -o /tmp/mecha_link
#include "../src/mecha_reactor_breaker.h"

#include <cstdio>

int main() {
    NemsisMechaTiming t{24.0, 11.0, 15.0, 26.0, 22.0, 48.0};
    NemsisMechaPoint contact[NEMSIS_MECHA_CONTACT_RINGS * NEMSIS_MECHA_CONTACT_POINTS];
    NemsisMechaLight lights[NEMSIS_MECHA_LIGHTS];
    if (!nemsis_mecha_contact_rings(&t, 22.0, 180.0, contact, NEMSIS_MECHA_CONTACT_RINGS, NEMSIS_MECHA_CONTACT_POINTS)) {
        std::fprintf(stderr, "contact rings rejected valid input\n");
        return 1;
    }
    if (!nemsis_mecha_lights(&t, 22.0, 180.0, lights, NEMSIS_MECHA_LIGHTS)) {
        std::fprintf(stderr, "lights rejected valid input\n");
        return 1;
    }
    if (nemsis_mecha_lights(&t, 22.0, 180.0, nullptr, NEMSIS_MECHA_LIGHTS)) {
        std::fprintf(stderr, "NULL output was accepted\n");
        return 1;
    }
    std::printf("mecha reactor breaker link: ok\n");
    return 0;
}
