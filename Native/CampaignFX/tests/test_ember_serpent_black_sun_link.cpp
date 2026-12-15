#include "../src/ember_serpent_black_sun.h"
#include <cassert>
int main() { NemsisBlackSunPhase p{}; assert(nemsis_black_sun_sample(72,48,72,120,&p) && p.impact>0); }
