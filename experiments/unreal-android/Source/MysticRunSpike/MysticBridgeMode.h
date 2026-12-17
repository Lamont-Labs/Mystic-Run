#pragma once
#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "GameFramework/PlayerController.h"
#include "RunnerRules.h"
#include "MysticBridgeMode.generated.h"

UCLASS()
class AMysticBridgeController : public APlayerController {
  GENERATED_BODY()
public:
  AMysticBridgeController();
  void BeginPlay() override;
  void SetupInputComponent() override;
  void Tick(float Dt) override;
private:
  UPROPERTY() TObjectPtr<AActor> Hero;
  UPROPERTY() TObjectPtr<class UStaticMesh> Cube;
  UPROPERTY() TObjectPtr<class UStaticMesh> Prop;
  UPROPERTY() TObjectPtr<class UStaticMesh> Gate;
  UPROPERTY() TObjectPtr<class ACameraActor> Camera;
  UPROPERTY() TArray<TObjectPtr<AActor>> Track;
  TArray<float> TrackStart;
  UPROPERTY() TArray<TObjectPtr<AActor>> Hazards;
  TArray<float> HazardStart;
  TArray<int> HazardLanes;
  TArray<int> HazardKinds;
  TArray<bool> Resolved;
  FVector2D StartTouch;
  double TouchTime=0;
  int32 PreviousLap=0;
  Runner::Run State;
  void TouchStart(ETouchIndex::Type Finger, FVector Location);
  void TouchEnd(ETouchIndex::Type Finger, FVector Location);
  void StepLeft(){ State.Apply(Runner::Move::Left); }
  void StepRight(){ State.Apply(Runner::Move::Right); }
  void StepJump(){ State.Apply(Runner::Move::Jump); }
  void StepSlide(){ State.Apply(Runner::Move::Slide); }
  void StepStrike(){ State.Apply(Runner::Move::Strike); }
  void ResetRun();
  void CreateRoute();
  AActor* MeshActor(UStaticMesh* Mesh, const FVector& Location, const FVector& Scale);
};

UCLASS()
class AMysticBridgeMode : public AGameModeBase {
  GENERATED_BODY()
public:
  AMysticBridgeMode();
};
