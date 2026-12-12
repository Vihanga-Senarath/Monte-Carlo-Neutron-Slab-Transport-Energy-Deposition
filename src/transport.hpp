#pragma once

#include "io.hpp"
#include <random>
#include <vector>

enum class CollisionType
{
    Absorbed,
    Scattered
};

enum class StepOutcome
{
    Scattered,
    Absorbed,
    Transmitted,
    Reflected,
    Leaked
};

struct NeutronState
{
    double position = 0.0;
    int direction = 1; // +1 or -1 along slab normal
    double energyMeV = 2.5;
};

struct NeutronState2D
{
    double x = 0.0;
    double y = 0.0;
    double ux = 1.0; // unit direction x
    double uy = 0.0; // unit direction y
    double energyMeV = 2.5;
};

struct NeutronState3D
{
    double x = 0.0;
    double y = 0.0;
    double z = 0.0;
    double ux = 1.0; // unit direction x
    double uy = 0.0; // unit direction y
    double uz = 0.0; // unit direction z
    double energyMeV = 2.5;
};

struct MultiChannelStepResult
{
    StepOutcome outcome = StepOutcome::Scattered;
    NeutronState primary;
    std::vector<NeutronState> spawnedSecondaries; // eg: extra neutron from (n,2n)
};

struct MultiChannelStepResult2D
{
    StepOutcome outcome = StepOutcome::Scattered;
    NeutronState2D primary;
    std::vector<NeutronState2D> spawnedSecondaries; // eg: extra neutron from (n,2n)
};

struct MultiChannelStepResult3D
{
    StepOutcome outcome = StepOutcome::Scattered;
    NeutronState3D primary;
    std::vector<NeutronState3D> spawnedSecondaries; // eg: extra neutron from (n,2n)
};

double sampleFreePath(double sigmaTotal, std::mt19937_64 &rng);

CollisionType handleCollision(double sigmaAbs, double sigmaTotal, std::mt19937_64 &rng);

StepOutcome stepNeutron2D(double &x,
                          double &y,
                          double &ux,
                          double &uy,
                          double slabThickness,
                          double slabWidth,
                          double sigmaAbs,
                          double sigmaTotal,
                          std::mt19937_64 &rng);

StepOutcome stepNeutron3D(double &x,
                          double &y,
                          double &z,
                          double &ux,
                          double &uy,
                          double &uz,
                          double slabThickness,
                          double slabWidth,
                          double slabDepth,
                          double sigmaAbs,
                          double sigmaTotal,
                          std::mt19937_64 &rng);

MultiChannelStepResult stepNeutronMultiChannel(const NeutronState &state,
                                               double slabThickness,
                                               const ReactionChannelMap &mf3Channels,
                                               const Mf4ChannelMap &mf4Channels,
                                               const Mf6ChannelMap &mf6Channels,
                                               double numberDensityCm3,
                                               double targetMassA,
                                               int captureMt,
                                               int n2nMt,
                                               bool useMf4Angles,
                                               bool useMf6Distributions,
                                               std::mt19937_64 &rng);

MultiChannelStepResult2D stepNeutronMultiChannel2D(const NeutronState2D &state,
                                                   double slabThickness,
                                                   double slabWidth,
                                                   const ReactionChannelMap &mf3Channels,
                                                   const Mf4ChannelMap &mf4Channels,
                                                   const Mf6ChannelMap &mf6Channels,
                                                   double numberDensityCm3,
                                                   double targetMassA,
                                                   int captureMt,
                                                   int n2nMt,
                                                   bool useMf4Angles,
                                                   bool useMf6Distributions,
                                                   std::mt19937_64 &rng);

MultiChannelStepResult3D stepNeutronMultiChannel3D(const NeutronState3D &state,
                                                   double slabThickness,
                                                   double slabWidth,
                                                   double slabDepth,
                                                   const ReactionChannelMap &mf3Channels,
                                                   const Mf4ChannelMap &mf4Channels,
                                                   const Mf6ChannelMap &mf6Channels,
                                                   double numberDensityCm3,
                                                   double targetMassA,
                                                   int captureMt,
                                                   int n2nMt,
                                                   bool useMf4Angles,
                                                   bool useMf6Distributions,
                                                   std::mt19937_64 &rng);