#include "../src/diver_hadal_grasp.h"
#include <cassert>
int main() { NemsisDiverHadalPhase p{}; assert(nemsis_diver_hadal_sample(30,18,30,34,&p) && p.contact>0); }
