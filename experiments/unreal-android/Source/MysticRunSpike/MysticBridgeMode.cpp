#include "MysticBridgeMode.h"
#include "AssetRegistry/AssetRegistryModule.h"
#include "Camera/CameraActor.h"
#include "Components/InputComponent.h"
#include "Components/SkeletalMeshComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/DirectionalLight.h"
#include "Engine/SkyLight.h"
#include "Engine/StaticMeshActor.h"
#include "Engine/SkeletalMesh.h"
#include "Engine/Engine.h"
#include "Engine/World.h"
#include "InputCoreTypes.h"
#include "Modules/ModuleManager.h"

IMPLEMENT_PRIMARY_GAME_MODULE(FDefaultGameModuleImpl, MysticRunSpike, "MysticRunSpike");

template<typename T> static T* FindImport(const TCHAR* Folder){
  auto& Registry=FModuleManager::LoadModuleChecked<FAssetRegistryModule>("AssetRegistry").Get();
  TArray<FAssetData> Found;
  Registry.GetAssetsByPath(FName(Folder),Found,true);
  for(const auto& A:Found) if(A.AssetClassPath==T::StaticClass()->GetClassPathName()) if(auto* Mesh=Cast<T>(A.GetAsset())) return Mesh;
  return nullptr;
}
AMysticBridgeMode::AMysticBridgeMode(){
  PlayerControllerClass=AMysticBridgeController::StaticClass();
  DefaultPawnClass=nullptr;
}
AMysticBridgeController::AMysticBridgeController(){ PrimaryActorTick.bCanEverTick=true; bAutoManageActiveCameraTarget=false; }
AActor* AMysticBridgeController::MeshActor(UStaticMesh* Mesh,const FVector& Location,const FVector& Scale){
  auto* Actor=GetWorld()->SpawnActor<AStaticMeshActor>();
  auto* Comp=Actor->GetStaticMeshComponent();
  Comp->SetMobility(EComponentMobility::Movable);
  Comp->SetStaticMesh(Mesh);
  Comp->SetCollisionEnabled(ECollisionEnabled::NoCollision);
  Actor->SetActorLocation(Location);
  Actor->SetActorScale3D(Scale);
  return Actor;
}
void AMysticBridgeController::BeginPlay(){
  Super::BeginPlay();
  Cube=LoadObject<UStaticMesh>(nullptr,TEXT("/Engine/BasicShapes/Cube.Cube"));
  Prop=FindImport<UStaticMesh>(TEXT("/Game/MysticImports/Waystone"));
  Gate=FindImport<UStaticMesh>(TEXT("/Game/MysticImports/Gateway"));
  auto* Knight=FindImport<USkeletalMesh>(TEXT("/Game/MysticImports/Knight"));
  if(!Knight || !Gate || !Prop || !Cube){
    UE_LOG(LogTemp,Error,TEXT("Missing one or more cooked Mystic Run assets. Run import_scene.py before packaging."));
    return;
  }
  Hero=GetWorld()->SpawnActor<AActor>();
  auto* Mesh=NewObject<USkeletalMeshComponent>(Hero);
  Hero->SetRootComponent(Mesh);
  Mesh->SetSkeletalMesh(Knight);
  Mesh->SetCollisionEnabled(ECollisionEnabled::NoCollision);
  Mesh->RegisterComponent();
  Camera=GetWorld()->SpawnActor<ACameraActor>(FVector(-650,0,350),FRotator(-14,0,0));
  SetViewTarget(Camera);
  GetWorld()->SpawnActor<ADirectionalLight>(FVector(0,0,700),FRotator(-48,-36,0));
  GetWorld()->SpawnActor<ASkyLight>();
  CreateRoute();
}
void AMysticBridgeController::CreateRoute(){
  for(int i=0;i<8;i++){
    const float Ax=i*1500.f;
    Track.Add(MeshActor(Cube,FVector(Ax,0,-32),FVector(15,8.4,.64)));
    TrackStart.Add(Ax);
    for(int Dir:{-1,1}){
      Track.Add(MeshActor(Prop,FVector(Ax+500,Dir*418.f,0),FVector(1)));
      TrackStart.Add(Ax+500);
    }
    Track.Add(MeshActor(Gate,FVector(Ax,0,0),FVector(1)));
    TrackStart.Add(Ax);
    const int Lane=(i%3)-1;
    const int Kind=i%3;
    const float X=Ax+1200.f;
    const float Z=Kind==1?115.f:35.f;
    Hazards.Add(MeshActor(Cube,FVector(X,Lane*260.f,Z),FVector(.28f,1.75f,.60f)));
    HazardStart.Add(X); HazardLanes.Add(Lane); HazardKinds.Add(Kind); Resolved.Add(false);
  }
}
void AMysticBridgeController::SetupInputComponent(){
  Super::SetupInputComponent();
  InputComponent->BindTouch(IE_Pressed,this,&AMysticBridgeController::TouchStart);
  InputComponent->BindTouch(IE_Released,this,&AMysticBridgeController::TouchEnd);
  InputComponent->BindKey(EKeys::Left,IE_Pressed,this,&AMysticBridgeController::StepLeft);
  InputComponent->BindKey(EKeys::Right,IE_Pressed,this,&AMysticBridgeController::StepRight);
  InputComponent->BindKey(EKeys::Up,IE_Pressed,this,&AMysticBridgeController::StepJump);
  InputComponent->BindKey(EKeys::Down,IE_Pressed,this,&AMysticBridgeController::StepSlide);
  InputComponent->BindKey(EKeys::SpaceBar,IE_Pressed,this,&AMysticBridgeController::StepStrike);
  InputComponent->BindKey(EKeys::R,IE_Pressed,this,&AMysticBridgeController::ResetRun);
}
void AMysticBridgeController::TouchStart(ETouchIndex::Type Finger,FVector Loc){
  if(Finger==ETouchIndex::Touch1){ StartTouch=FVector2D(Loc.X,Loc.Y); TouchTime=FPlatformTime::Seconds(); }
}
void AMysticBridgeController::TouchEnd(ETouchIndex::Type Finger,FVector Loc){
  if(Finger!=ETouchIndex::Touch1 || TouchTime<=0) return;
  int32 W,H;GetViewportSize(W,H);
  State.Apply(Runner::Gesture(Loc.X-StartTouch.X,Loc.Y-StartTouch.Y,FPlatformTime::Seconds()-TouchTime,W));
  TouchTime=0;
}
void AMysticBridgeController::ResetRun(){
  State=Runner::Run();
  PreviousLap=0;
  for(int i=0;i<Resolved.Num();i++)Resolved[i]=false;
}
void AMysticBridgeController::Tick(float Dt){
  Super::Tick(Dt);
  if(!Hero || !Camera) return;
  // This comparison slice never reads or writes the existing Godot profile.
  State.Step(FMath::Min(Dt,0.05f));
  Hero->SetActorLocation(FVector(0,State.x,State.height));
  Hero->SetActorScale3D(FVector(1,1,State.slide>0?0.65f:1.f));
  Camera->SetActorLocation(FVector(-650,State.x*.26f,350+State.height*.15f));
  const int32 Lap=FMath::FloorToInt(State.progress/12000.f);
  if(Lap!=PreviousLap){ for(int i=0;i<Resolved.Num();i++)Resolved[i]=false; PreviousLap=Lap; }
  float Distance=FMath::Fmod(State.progress,12000.f);
  for(int i=0;i<Track.Num();i++){
    auto P=Track[i]->GetActorLocation();P.X=TrackStart[i]-Distance;
    if(P.X<-1500)P.X+=12000;
    Track[i]->SetActorLocation(P);
  }
  for(int i=0;i<Hazards.Num();i++){
    auto P=Hazards[i]->GetActorLocation();P.X=HazardStart[i]-Distance;
    if(P.X<0 && !Resolved[i]){ State.Resolve(static_cast<Runner::Obstacle>(HazardKinds[i]),HazardLanes[i]); Resolved[i]=true; }
    if(P.X<-1500)P.X+=12000;
    Hazards[i]->SetActorLocation(P);
  }
}
