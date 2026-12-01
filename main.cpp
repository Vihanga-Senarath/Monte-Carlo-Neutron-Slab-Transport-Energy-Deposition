#include "config.hpp"
#include "io.hpp"
#include "transport.hpp"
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

    std::cout << "Scatter MT=" << simulationConfig.scatterMt
              << " first: (" << scatterCrossSections.front().energyEv
              << " eV, " << scatterCrossSections.front().crossSectionBarns << " b), last: ("
              << scatterCrossSections.back().energyEv << " eV, "
              << scatterCrossSections.back().crossSectionBarns << " b)\n";
    if (!captureCrossSections.empty())
    {
        std::cout << "Capture MT=" << simulationConfig.captureMt
                  << " first: (" << captureCrossSections.front().energyEv
                  << " eV, " << captureCrossSections.front().crossSectionBarns << " b), last: ("
                  << captureCrossSections.back().energyEv << " eV, "
                  << captureCrossSections.back().crossSectionBarns << " b)\n";
    }

    std::cout << "Loaded " << scatterCrossSections.size()
              << " points for scatter MT=" << simulationConfig.scatterMt << "\n";
    std::cout << "Loaded " << captureCrossSections.size()
              << " points for capture MT=" << simulationConfig.captureMt << "\n";

    constexpr double mevToEv = 1.0e6;
    constexpr double barnsToCm2 = 1.0e-24;

    const double initialEnergyEv = simulationConfig.neutronEnergy * mevToEv;
    const double initialScatterBarns = interpolateSigmaBarns(scatterCrossSections, initialEnergyEv);
    const double initialCaptureBarns = interpolateSigmaBarns(captureCrossSections, initialEnergyEv);
    const double initialSigmaSCmInv =
        simulationConfig.numberDensityCm3 * (initialScatterBarns * barnsToCm2);
    const double initialSigmaACmInv =
        simulationConfig.numberDensityCm3 * (initialCaptureBarns * barnsToCm2);

    std::cout << "At E=" << initialEnergyEv << " eV: sigma_s=" << initialScatterBarns
              << " b (Sigma_s=" << initialSigmaSCmInv << " cm^-1), sigma_a="
              << initialCaptureBarns << " b (Sigma_a=" << initialSigmaACmInv << " cm^-1)\n";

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
                                  captureCrossSections,
                                  simulationConfig.numberDensityCm3,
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