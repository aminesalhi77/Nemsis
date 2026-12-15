#include "../src/sovereign_faultbreaker.h"
#include <cassert>
int main() { NemsisFaultbreakerPhase p{}; assert(nemsis_faultbreaker_sample(38,28,38,68,&p) && p.impact>0); }
