#include "../src/gravebound_grasp.h"
#include <cassert>
int main() { NemsisGraveGraspJoint p{}; assert(nemsis_grave_grasp_joint(0,3,24,18,30,34,60,400,&p) && p.opacity>0); }
