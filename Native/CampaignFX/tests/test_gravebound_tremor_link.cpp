#include "../src/gravebound_tremor.h"
#include <cassert>
int main() { NemsisGraveTremorPhase p{}; assert(nemsis_grave_tremor_sample(30,18,30,60,&p) && p.contact>0); }
