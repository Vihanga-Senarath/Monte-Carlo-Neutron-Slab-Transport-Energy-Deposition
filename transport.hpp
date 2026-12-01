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