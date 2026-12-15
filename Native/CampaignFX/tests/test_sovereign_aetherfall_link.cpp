#include "../src/sovereign_aetherfall.h"
#include <cassert>
int main() { NemsisAetherfallPhase p{}; assert(nemsis_aetherfall_sample(38,10,27,38,72,&p) && p.landing>0); }
