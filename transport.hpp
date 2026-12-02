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
    Reflected,
    Transmitted,
    Absorbed
};

struct NeutronState
{
    double position = 0.0;
    int direction = 1; // +1 or -1 along slab normal
    double energyMeV = 2.5;
};

struct MultiChannelStepResult
{
    StepOutcome outcome = StepOutcome::Scattered;
    NeutronState primary;
    std::vector<NeutronState> spawnedSecondaries; // e.g., extra neutron from (n,2n)
};

double sampleFreePath(double sigmaTotal, std::mt19937_64 &rng);

CollisionType handleCollision(double sigmaAbs, double sigmaTotal, std::mt19937_64 &rng);

StepOutcome stepNeutron(double &position,
                        int &direction,
                        double &neutronEnergy,
                        double slabThickness,
                        const std::vector<CrossSectionPoint> &scatterCrossSections,
                        const std::vector<CrossSectionPoint> &captureCrossSections,
                        double numberDensityCm3,
                        std::mt19937_64 &rng,
                        double targetMassA = 3.016);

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