#include "config.hpp"
#include "transport.hpp"
#include "io.hpp"
#include <iostream>
#include <random>
#include <vector>

int main()
{
    SimulationConfig simulationConfig;

    ReactionChannelMap channels;
    if (!loadEndfMf3Channels(simulationConfig.endfFilePath,
                             {simulationConfig.scatterMt, simulationConfig.captureMt},
                             channels))
    {
        return 1;
    }

    const auto &scatterCrossSections = channels[simulationConfig.scatterMt];
    const auto &captureCrossSections = channels[simulationConfig.captureMt];

    if (scatterCrossSections.empty())
    {
        std::cerr << "Error: no cross section data loaded for scatter MT="
                  << simulationConfig.scatterMt << "\n";
        return 1;
    }

    std::cout << "Loaded " << scatterCrossSections.size()
              << " points for scatter MT=" << simulationConfig.scatterMt
              << " (first E=" << scatterCrossSections.front().energyEv
              << " eV, sigma=" << scatterCrossSections.front().crossSectionBarns << " b)\n";
    std::cout << "Loaded " << captureCrossSections.size()
              << " points for capture MT=" << simulationConfig.captureMt << "\n";

    constexpr double mevToEv = 1.0e6;
    constexpr double barnsToCm2 = 1.0e-24;

    const double initialEnergyEv = simulationConfig.neutronEnergy * mevToEv;
    const double initialSigmaBarns = interpolateSigmaBarns(scatterCrossSections, initialEnergyEv);
    const double initialMacroscopicSigmaCmInv =
        simulationConfig.numberDensityCm3 * (initialSigmaBarns * barnsToCm2);

    const double absToTotalRatio =
        (simulationConfig.sigmaTotal > 0.0)
            ? (simulationConfig.sigmaAbs / simulationConfig.sigmaTotal)
            : 0.0;

    std::cout << "At E=" << initialEnergyEv << " eV: sigma=" << initialSigmaBarns
              << " b, initial Sigma_s=" << initialMacroscopicSigmaCmInv
              << " cm^-1, abs/total ratio=" << absToTotalRatio << "\n";

    std::random_device rd;
    std::mt19937_64 rng(rd());

    const double binWidth = simulationConfig.binWidth();
    std::vector<double> energyDeposit(simulationConfig.numBins, 0.0);

    std::size_t absorbedCount = 0;
    std::size_t transmittedCount = 0;
    std::size_t reflectedCount = 0;

    for (std::size_t i = 0; i < simulationConfig.numNeutrons; ++i)
    {
        double position = 0.0;
        int direction = 1;
        double neutronEnergy = simulationConfig.neutronEnergy;

        StepOutcome outcome = StepOutcome::Scattered;
        while (outcome == StepOutcome::Scattered)
        {
            outcome = stepNeutron(position,
                                  direction,
                                  neutronEnergy,
                                  simulationConfig.slabThickness,
                                  scatterCrossSections,
                                  simulationConfig.numberDensityCm3,
                                  absToTotalRatio,
                                  rng,
                                  simulationConfig.targetMassA);
        }

        switch (outcome)
        {
        case StepOutcome::Absorbed:
        {
            const int bin = static_cast<int>(position / binWidth);
            if (bin >= 0 && bin < simulationConfig.numBins)
            {
                energyDeposit[bin] += neutronEnergy;
            }
            ++absorbedCount;
            break;
        }
        case StepOutcome::Transmitted:
        {
            ++transmittedCount;
            break;
        }
        case StepOutcome::Reflected:
        {
            ++reflectedCount;
            break;
        }
        }
    }

    std::cout << "Absorbed Count: " << absorbedCount << std::endl;
    std::cout << "Transmitted Count: " << transmittedCount << std::endl;
    std::cout << "Reflected Count: " << reflectedCount << std::endl;

    if (!writeDepositProfileCsv(simulationConfig.outputCsv, simulationConfig.slabThickness, energyDeposit))
    {
        return 1;
    }

    return 0;
}