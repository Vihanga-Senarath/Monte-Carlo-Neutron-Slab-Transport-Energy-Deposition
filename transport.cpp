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
                        const std::vector<CrossSectionPoint> &scatterCrossSections,
                        const std::vector<CrossSectionPoint> &captureCrossSections,
                        double numberDensityCm3,
                        std::mt19937_64 &rng,
                        double targetMassA)
{
    constexpr double mevToEv = 1.0e6;
    constexpr double barnsToCm2 = 1.0e-24;

    const double energyEv = neutronEnergy * mevToEv;
    const double sigmaScatterBarns = interpolateSigmaBarns(scatterCrossSections, energyEv);
    const double sigmaCaptureBarns = interpolateSigmaBarns(captureCrossSections, energyEv);

    const double sigmaScatter = numberDensityCm3 * (sigmaScatterBarns * barnsToCm2);
    const double sigmaAbs = numberDensityCm3 * (sigmaCaptureBarns * barnsToCm2);
    const double sigmaTotal = sigmaScatter + sigmaAbs;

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
            const double safeMassA = (targetMassA > 0.0) ? targetMassA : 3.016;
            const double ratio = (safeMassA - 1.0) / (safeMassA + 1.0);
            const double alpha = ratio * ratio;
            const double xi = dist(rng);
            neutronEnergy *= (alpha + xi * (1.0 - alpha));
            direction *= -1;
            return StepOutcome::Scattered;
        }
    }
}