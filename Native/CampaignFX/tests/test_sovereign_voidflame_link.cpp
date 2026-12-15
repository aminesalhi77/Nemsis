#include "../src/sovereign_voidflame.h"
#include <cassert>
int main() {
    NemsisVoidflamePhase p{};
    assert(nemsis_voidflame_sample(34,24,34,46,&p) && p.contact > 0);
    return 0;
}
