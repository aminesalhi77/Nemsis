#include "../src/island_stardust.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>
#include <string.h>
int main(void) {
    NemsisStardustParticle a, b;
    assert(!nemsis_island_stardust_particle(-1, 0, &a));
    assert(!nemsis_island_stardust_particle(96, 0, &a));
    assert(!nemsis_island_stardust_particle(0, NAN, &a));
    assert(!nemsis_island_stardust_particle(0, 0, NULL));
    for (int i = 0; i < 96; ++i) for (int t = 0; t < 100; ++t) {
        assert(nemsis_island_stardust_particle(i, t * 0.37, &a));
        assert(nemsis_island_stardust_particle(i, t * 0.37, &b));
        assert(memcmp(&a, &b, sizeof a) == 0);
        assert(isfinite(a.x) && a.x >= -0.101f && a.x <= 1.101f);
        assert(isfinite(a.y) && a.y >= -0.009f && a.y <= 1.009f);
        assert(a.alpha >= 0 && a.alpha <= 1 && a.radius > 0);
        assert(a.depth >= 0 && a.depth <= 1 && a.warmth >= 0 && a.warmth <= 1);
        assert(nemsis_island_stardust_particle(i, t * 0.37 + 0.001, &b));
        if (fabs(a.x - b.x) > 0.5) assert(a.x > 1.09f && b.x < -0.09f);
        assert(fabs(a.alpha - b.alpha) < 0.01);
    }
    puts("Island stardust deterministic/bounds/continuity checks passed.");
    return 0;
}
