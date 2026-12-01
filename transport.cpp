#include "transport.hpp"
#include "io.hpp"
#include <cmath>

static std::uniform_real_distribution<double>
    dist(0.0, 1.0);

double sampleFreePath(double sigmaTotal, std::mt19937_64 &rng)
{
    double r = 1.0 - dist(rng);
    return -std::log(r) / sigmaTotal;
}

CollisionType handleCollision(double sigmaAbs, double sigmaTotal, std::mt19937_64 &rng)
{
    double u = dist(rng);

    if (u < sigmaAbs / sigmaTotal)
    {
        return CollisionType::Absorbed;
    }
    else
    {
        return CollisionType::Scattered;
    }
}

StepOutcome stepNeutron(double &position,
                        int &direction,
                        double slabThickness,
                        double sigmaAbs,
                        double sigmaTotal,
                        std::mt19937_64 &rng)
{
    double step = sampleFreePath(sigmaTotal, rng);
    position += direction * step;

    if (position < 0.0)
    {
        return StepOutcome::Reflected;
    }
    else if (position > slabThickness)
    {
        return StepOutcome::Transmitted;
    }
    else
    {
        if (handleCollision(sigmaAbs, sigmaTotal, rng) == CollisionType::Absorbed)
        {
            return StepOutcome::Absorbed;
        }
        else
        {
            direction *= -1;
            return StepOutcome::Scattered;
        }
    }
}

StepOutcome stepNeutron(double &position,
                        int &direction,
                        double &neutronEnergy,
                        double slabThickness,
                        const std::vector<CrossSectionPoint> &crossSections,
                        double numberDensityCm3,
                        double absToTotalRatio,
                        std::mt19937_64 &rng,
                        double targetMassA)
{
    constexpr double mevToEv = 1.0e6;
    constexpr double barnsToCm2 = 1.0e-24;

    const double energyEv = neutronEnergy * mevToEv;
    const double sigmaBarns = interpolateSigmaBarns(crossSections, energyEv);
    const double sigmaTotal = numberDensityCm3 * (sigmaBarns * barnsToCm2);
    const double sigmaAbs = sigmaTotal * absToTotalRatio;

    if (sigmaTotal <= 0.0)
    {
        position += direction * (slabThickness + 1.0);
        return (direction > 0) ? StepOutcome::Transmitted : StepOutcome::Reflected;
    }

    double step = sampleFreePath(sigmaTotal, rng);
    position += direction * step;

    if (position < 0.0)
    {
        return StepOutcome::Reflected;
    }
    else if (position > slabThickness)
    {
        return StepOutcome::Transmitted;
    }
    else
    {
        if (handleCollision(sigmaAbs, sigmaTotal, rng) == CollisionType::Absorbed)
        {
            return StepOutcome::Absorbed;
        }
        else
        {
            const double ratio = (targetMassA - 1.0) / (targetMassA + 1.0);
            const double alpha = ratio * ratio;
            const double xi = dist(rng);
            neutronEnergy *= (alpha + xi * (1.0 - alpha));
            direction *= -1;
            return StepOutcome::Scattered;
        }
    }
}