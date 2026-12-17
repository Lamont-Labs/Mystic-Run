#pragma once
#include <cmath>
#include <algorithm>
namespace Runner {
enum class Move { None, Left, Right, Jump, Slide, Strike };
enum class Obstacle { Hurdle, Beam, Sentinel };
inline Move Gesture(float dx,float dy,float seconds,float width) {
  const float threshold=std::max(18.f, width*0.06f);
  if (seconds<0 || seconds>0.7f) return Move::None;
  if (std::abs(dx)<threshold && std::abs(dy)<threshold)
    return std::hypot(dx,dy)<threshold*0.55f && seconds<=0.30f ? Move::Strike : Move::None;
  if (std::abs(dx)>std::abs(dy)*1.15f) return dx>0?Move::Right:Move::Left;
  if (std::abs(dy)>std::abs(dx)*1.15f) return dy<0?Move::Jump:Move::Slide;
  return Move::None;
}
struct Run {
  int lane=0, score=0, hits=0;
  float x=0, height=0, vz=0, slide=0, strike=0, progress=0;
  void Apply(Move m) {
    if (m==Move::Left) lane=std::max(-1,lane-1);
    if (m==Move::Right) lane=std::min(1,lane+1);
    if (m==Move::Jump && height<=0 && slide<=0) vz=630.f;
    if (m==Move::Slide) { slide=0.7f; if (height>0) vz=std::min(vz,-700.f); }
    if (m==Move::Strike) strike=0.24f;
  }
  void Step(float dt) {
    progress+=dt*1050.f;
    x+=(260.f*lane-x)*(1.f-std::exp(-13.f*dt));
    if(height>0 || vz>0){vz-=1620.f*dt; height=std::max(0.f,height+vz*dt); if(height<=0)vz=0;}
    slide=std::max(0.f,slide-dt); strike=std::max(0.f,strike-dt);
  }
  bool Resolve(Obstacle kind,int targetLane){
    if(std::abs(x-targetLane*260.f)>112.f)return false;
    const bool pass=kind==Obstacle::Hurdle ? height>55.f : kind==Obstacle::Beam ? slide>0 && height<20.f : strike>0;
    if(pass) ++score; else ++hits;
    return true;
  }
};
}
