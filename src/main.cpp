#include "config.hpp"
#include "io.hpp"
#include "transport.hpp"
#include <iostream>
#include <random>
#include <vector>

int main()
{
    SimulationConfig simulationConfig;

    std::random_device rd;
    std::mt19937_64 rng(rd());

    const double binWidth = simulationConfig.binWidth();
    std::vector<double> energyDeposit(simulationConfig.numBins, 0.0);

    std::size_t absorbedCount = 0;
    std::size_t transmittedCount = 0;
    std::size_t reflectedCount = 0;
    std::size_t spawnedSecondaryCount = 0;

    if (simulationConfig.pureAbsorptionMode)
    {
        for (std::size_t i = 0; i < simulationConfig.numNeutrons; ++i)
        {
            double position = 0.0;
            int direction = 1;
            const double neutronEnergy = simulationConfig.neutronEnergy;

            StepOutcome outcome = StepOutcome::Scattered;
            while (outcome == StepOutcome::Scattered)
            {
                outcome = stepNeutron(position,
                                      direction,
                                      simulationConfig.slabThickness,
                                      simulationConfig.sigmaAbs,
                                      simulationConfig.sigmaTotal,
                                      rng);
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
            case StepOutcome::Scattered:
                break;
            }
        }
    }
    else
    {
        ReactionChannelMap channels;
        if (!loadEndfMf3Channels(simulationConfig.endfFilePath,
                                 simulationConfig.reactionMts,
                                 channels))
        {
            return 1;
        }

        const auto &scatterCrossSections = channels[simulationConfig.scatterMt];
        if (scatterCrossSections.empty())
        {
            std::cerr << "Error: no cross section data loaded for scatter MT="
                      << simulationConfig.scatterMt << "\n";
            return 1;
        }

        Mf4ChannelMap mf4Channels;
        if (simulationConfig.useMf4AngularDistributions)
        {
            loadEndfMf4Channels(simulationConfig.endfFilePath,
                                simulationConfig.reactionMts,
                                mf4Channels);
        }

        Mf6ChannelMap mf6Channels;
        if (simulationConfig.useMf6EnergyAngleDistributions)
        {
            loadEndfMf6Channels(simulationConfig.endfFilePath,
                                simulationConfig.reactionMts,
                                mf6Channels);
        }

        std::cout << "Loaded MF=3 channels: ";
        for (std::size_t idx = 0; idx < simulationConfig.reactionMts.size(); ++idx)
        {
            const int mt = simulationConfig.reactionMts[idx];
            std::cout << "MT=" << mt << " (" << channels[mt].size() << " pts)";
            if (idx + 1 < simulationConfig.reactionMts.size())
            {
                std::cout << ", ";
            }
        }
        std::cout << "\n";
        std::cout << "Loaded MF=4 angular channels: " << mf4Channels.size()
                  << ", MF=6 energy-angle channels: " << mf6Channels.size() << "\n";

        constexpr double mevToEv = 1.0e6;
        constexpr double barnsToCm2 = 1.0e-24;

        const double initialEnergyEv = simulationConfig.neutronEnergy * mevToEv;
        const double initialScatterBarns = interpolateSigmaBarns(scatterCrossSections, initialEnergyEv);
        const double initialSigmaSCmInv =
            simulationConfig.numberDensityCm3 * (initialScatterBarns * barnsToCm2);

        std::cout << "At E=" << initialEnergyEv << " eV: sigma_s=" << initialScatterBarns
                  << " b (Sigma_s=" << initialSigmaSCmInv << " cm^-1)\n";

        std::vector<NeutronState> neutronQueue;
        neutronQueue.reserve(simulationConfig.numNeutrons);
        for (std::size_t i = 0; i < simulationConfig.numNeutrons; ++i)
        {
            neutronQueue.push_back(NeutronState{0.0, 1, simulationConfig.neutronEnergy});
        }

        while (!neutronQueue.empty())
        {
            NeutronState current = neutronQueue.back();
            neutronQueue.pop_back();

            MultiChannelStepResult stepResult;
            stepResult.outcome = StepOutcome::Scattered;
            stepResult.primary = current;

            while (stepResult.outcome == StepOutcome::Scattered)
            {
                stepResult = stepNeutronMultiChannel(stepResult.primary,
                                                     simulationConfig.slabThickness,
                                                     channels,
                                                     mf4Channels,
                                                     mf6Channels,
                                                     simulationConfig.numberDensityCm3,
                                                     simulationConfig.targetMassA,
                                                     simulationConfig.captureMt,
                                                     simulationConfig.n2nMt,
                                                     simulationConfig.useMf4AngularDistributions,
                                                     simulationConfig.useMf6EnergyAngleDistributions,
                                                     rng);

                for (const NeutronState &sec : stepResult.spawnedSecondaries)
                {
                    if (spawnedSecondaryCount < simulationConfig.maxSecondaryNeutrons)
                    {
                        neutronQueue.push_back(sec);
                        ++spawnedSecondaryCount;
                    }
                }
                stepResult.spawnedSecondaries.clear();
            }

            switch (stepResult.outcome)
            {
            case StepOutcome::Absorbed:
            {
                const int bin = static_cast<int>(stepResult.primary.position / binWidth);
                if (bin >= 0 && bin < simulationConfig.numBins)
                {
                    energyDeposit[bin] += stepResult.primary.energyMeV;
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
            case StepOutcome::Scattered:
                break;
            }
        }
    }

    std::cout << "Spawned Secondaries: " << spawnedSecondaryCount << std::endl;
    std::cout << "Absorbed Count: " << absorbedCount << std::endl;
    std::cout << "Transmitted Count: " << transmittedCount << std::endl;
    std::cout << "Reflected Count: " << reflectedCount << std::endl;

    if (!writeDepositProfileCsv(simulationConfig.outputCsv, simulationConfig.slabThickness, energyDeposit))
    {
        return 1;
    }

    return 0;
}