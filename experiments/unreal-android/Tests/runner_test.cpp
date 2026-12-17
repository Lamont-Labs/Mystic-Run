#include "../Source/MysticRunSpike/RunnerRules.h"
#include <cassert>
#include <iostream>
using namespace Runner;
int main(){
  assert(Gesture(0,0,.1f,390)==Move::Strike);
  assert(Gesture(0,0,.4f,390)==Move::None);
  assert(Gesture(70,3,.1f,390)==Move::Right);
  assert(Gesture(-70,3,.1f,390)==Move::Left);
  assert(Gesture(4,-70,.1f,390)==Move::Jump);
  assert(Gesture(5,75,.1f,390)==Move::Slide);
  assert(Gesture(90,90,.1f,390)==Move::None);
  Run r;
  r.Apply(Move::Right);r.Apply(Move::Right);assert(r.lane==1);
  for(int i=0;i<60;i++)r.Step(1.f/60.f);
  assert(r.x>259);assert(!r.Resolve(Obstacle::Hurdle,0));
  r.Apply(Move::Jump);for(int i=0;i<18;i++)r.Step(1.f/60.f);
  assert(r.Resolve(Obstacle::Hurdle,1) && r.score==1 && r.hits==0);
  r.Apply(Move::Slide);for(int i=0;i<20;i++)r.Step(1.f/60.f);
  assert(r.Resolve(Obstacle::Beam,1) && r.score==2 && r.hits==0);
  r.Apply(Move::Strike);r.Step(.1f);
  assert(r.Resolve(Obstacle::Sentinel,1) && r.score==3 && r.hits==0);
  r.Step(.3f);
  assert(r.Resolve(Obstacle::Sentinel,1) && r.hits==1);
  Run a,b;for(int i=0;i<60;i++)a.Step(1.f/60.f);for(int i=0;i<30;i++)b.Step(1.f/30.f);
  assert(std::abs(a.progress-b.progress)<.1f);
  std::cout<<"MysticRun portable core: 15 assertions passed\n";
}
