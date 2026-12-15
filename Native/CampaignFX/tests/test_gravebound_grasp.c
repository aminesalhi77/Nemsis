#include "../src/gravebound_grasp.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>
int main(void) {
    NemsisGraveGraspPhase p,q;
    NemsisGraveGraspJoint j,k;
    assert(!nemsis_grave_grasp_phase(NAN,18,30,34,60,&p));
    assert(!nemsis_grave_grasp_phase(0,5,30,34,60,&p));
    assert(!nemsis_grave_grasp_phase(0,18,18,34,60,&p));
    assert(!nemsis_grave_grasp_phase(0,18,30,29,60,&p));
    assert(!nemsis_grave_grasp_phase(0,18,30,34,34,&p));
    assert(!nemsis_grave_grasp_phase(0,18,30,34,60,0));
    assert(!nemsis_grave_grasp_joint(-1,0,20,18,30,34,60,400,&j));
    assert(!nemsis_grave_grasp_joint(0,6,20,18,30,34,60,400,&j));
    assert(!nemsis_grave_grasp_joint(0,0,20,18,30,34,60,NAN,&j));
    assert(!nemsis_grave_grasp_joint(0,0,20,18,30,34,60,0,&j));
    assert(nemsis_grave_grasp_phase(10,18,30,34,60,&p) && p.charge>0 && p.body==0 && p.contact==0);
    assert(nemsis_grave_grasp_phase(24,18,30,34,60,&p) && p.reach>0 && p.reach<1 && p.body>0 && p.contact==0 && p.curl==0);
    assert(nemsis_grave_grasp_phase(30,18,30,34,60,&p) && p.reach==1 && p.contact>0);
    assert(nemsis_grave_grasp_phase(34,18,30,34,60,&p) && p.curl>0);
    assert(nemsis_grave_grasp_phase(60,18,30,34,60,&p) && p.body==0 && p.contact==0 && p.curl==0);
    for (int step=0;step<=600;step++) {
        double frame=step/10.0;
        assert(nemsis_grave_grasp_phase(frame,18,30,34,60,&p));
        assert(nemsis_grave_grasp_phase(frame,18,30,34,60,&q));
        assert(p.reach==q.reach && p.body==q.body && p.curl==q.curl);
        assert(p.charge>=0 && p.charge<=1 && p.reach>=0 && p.reach<=1 && p.body>=0 && p.body<=1 && p.contact>=0 && p.contact<=1 && p.curl>=0 && p.curl<=1 && p.fade>=0 && p.fade<=1);
        for (int f=0;f<NEMSIS_GRASP_FINGERS;f++) for (int n=0;n<NEMSIS_GRASP_JOINTS;n++) {
            assert(nemsis_grave_grasp_joint(f,n,frame,18,30,34,60,400,&j));
            assert(nemsis_grave_grasp_joint(f,n,frame,18,30,34,60,400,&k));
            assert(isfinite(j.x) && isfinite(j.y) && j.x==k.x && j.y==k.y);
            assert(j.width>=0 && j.width<=6 && j.opacity>=0 && j.opacity<=1);
            if (frame<18 || frame>=60) assert(j.opacity==0);
        }
    }
    puts("Gravebound Grasp timing, hand bounds and seeking passed");
}
