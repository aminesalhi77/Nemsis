#include "../src/ember_serpent_breath.h"
#include <cassert>
int main() { NemsisSerpentBreathPhase p{}; assert(nemsis_serpent_breath_sample(36,23,36,48,&p) && p.contact>0); }
