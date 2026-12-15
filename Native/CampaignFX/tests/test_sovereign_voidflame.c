#include "../src/sovereign_voidflame.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>
#include <string.h>
int main(void) {
    NemsisVoidflamePhase p, q;
    assert(!nemsis_voidflame_sample(NAN, 24, 34, 46, &p));
    assert(!nemsis_voidflame_sample(0, 6, 34, 46, &p));
    assert(!nemsis_voidflame_sample(0, 24, 24, 46, &p));
    assert(!nemsis_voidflame_sample(0, 24, 34, 33, &p));
    assert(!nemsis_voidflame_sample(-1, 24, 34, 46, &p));
    assert(!nemsis_voidflame_sample(0, 24, 34, 46, NULL));
    assert(nemsis_voidflame_sample(12, 24, 34, 46, &p) && p.charge > 0 && p.stream == 0 && p.contact == 0);
    assert(nemsis_voidflame_sample(29, 24, 34, 46, &p) && p.reach > 0 && p.reach < 1 && p.stream > 0 && p.contact == 0);
    assert(nemsis_voidflame_sample(34, 24, 34, 46, &p) && p.reach == 1 && p.contact > 0);
    assert(nemsis_voidflame_sample(46, 24, 34, 46, &p) && p.stream > 0 && p.contact > 0);
    assert(nemsis_voidflame_sample(60, 24, 34, 46, &p) && p.stream == 0 && p.contact == 0 && p.embers == 0);
    for (int i=0; i<=720; ++i) {
        assert(nemsis_voidflame_sample(i/10.0, 24, 34, 46, &p));
        assert(nemsis_voidflame_sample(i/10.0, 24, 34, 46, &q));
        assert(memcmp(&p,&q,sizeof p) == 0);
        assert(p.charge>=0 && p.charge<=1 && p.reach>=0 && p.reach<=1);
        assert(p.stream>=0 && p.stream<=1 && p.contact>=0 && p.contact<=1 && p.embers>=0 && p.embers<=1);
    }
    puts("Sovereign voidflame timing, invalid inputs and bounds passed");
    return 0;
}
