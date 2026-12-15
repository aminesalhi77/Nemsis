#include "../src/sovereign_cleave.h"
#include <cassert>
int main() {
    NemsisCleavePhase phase{};
    NemsisCleaveShard shard{};
    assert(nemsis_cleave_phase(0.0, &phase));
    assert(nemsis_cleave_shard(0, 0.1, &shard));
    return 0;
}
