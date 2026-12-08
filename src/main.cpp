#include "config.hpp"
#include "io.hpp"
#include "transport.hpp"
#include <algorithm>
#include <iostream>
#include <random>
#include <vector>

namespace
{
    void depositEnergy2D(std::vector<double> &grid2D,
                         std::vector<double> &depthProfile1D,
                         double x,
                         double y,
                         double energyMeV,
                         const SimulationConfig &cfg)
    {
        if (energyMeV <= 0.0 || cfg.numBinsX <= 0 || cfg.numBinsY <= 0)
        {
            return;
        }

        const double dx = cfg.binWidthX();
        const double dy = cfg.binWidthY();
        if (dx <= 0.0 || dy <= 0.0)
        {
            return;
        }

        const int ix = std::clamp(static_cast<int>(x / dx), 0, cfg.numBinsX - 1);
        const int iy = std::clamp(static_cast<int>(y / dy), 0, cfg.numBinsY - 1);

        const std::size_t idx2D =
            static_cast<std::size_t>(iy) * static_cast<std::size_t>(cfg.numBinsX) +
            static_cast<std::size_t>(ix);
        grid2D[idx2D] += energyMeV;
        depthProfile1D[static_cast<std::size_t>(ix)] += energyMeV;
    }
} // namespace

int main()
{
    SimulationConfig simulationConfig;

    if (simulationConfig.numBinsX <= 0 || simulationConfig.numBinsY <= 0)
    {
        std::cerr << "Error: numBinsX and numBinsY must be positive.\n";
        return 1;
    }

    std::random_device rd;
    std::mt19937_64 rng(rd());

    const std::size_t binsX = static_cast<std::size_t>(simulationConfig.numBinsX);
    const std::size_t binsY = static_cast<std::size_t>(simulationConfig.numBinsY);
    std::vector<double> energyDeposit2D(binsX * binsY, 0.0);
    std::vector<double> energyDeposit1D(binsX, 0.0);

    const double startX = 0.0;
    const double startY = 0.5 * simulationConfig.slabWidth;

    std::size_t absorbedCount = 0;
    std::size_t transmittedCount = 0;
    std::size_t reflectedCount = 0;
    std::size_t leakedCount = 0;
    std::size_t spawnedSecondaryCount = 0;

    if (simulationConfig.pureAbsorptionMode)
    {
        for (std::size_t i = 0; i < simulationConfig.numNeutrons; ++i)
        {
            double x = startX;
            double y = startY;
            double ux = 1.0;
            double uy = 0.0;
            const double neutronEnergy = simulationConfig.neutronEnergy;

            StepOutcome outcome = StepOutcome::Scattered;
            while (outcome == StepOutcome::Scattered)
            {
                outcome = stepNeutron2D(x,
                                        y,
                                        ux,
                                        uy,
                                        simulationConfig.slabThickness,
                                        simulationConfig.slabWidth,
                                        simulationConfig.sigmaAbs,
                                        simulationConfig.sigmaTotal,
                                        rng);
            }

            switch (outcome)
            {
            case StepOutcome::Absorbed:
                depositEnergy2D(energyDeposit2D, energyDeposit1D, x, y, neutronEnergy, simulationConfig);
                ++absorbedCount;
                break;
            case StepOutcome::Transmitted:
                ++transmittedCount;
                break;
            case StepOutcome::Reflected:
                ++reflectedCount;
                break;
            case StepOutcome::Leaked:
                ++leakedCount;
                break;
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

        std::vector<NeutronState2D> neutronQueue;
        neutronQueue.reserve(simulationConfig.numNeutrons);
        for (std::size_t i = 0; i < simulationConfig.numNeutrons; ++i)
        {
            neutronQueue.push_back(NeutronState2D{startX, startY, 1.0, 0.0, simulationConfig.neutronEnergy});
        }

        while (!neutronQueue.empty())
        {
            NeutronState2D current = neutronQueue.back();
            neutronQueue.pop_back();

            MultiChannelStepResult2D stepResult;
            stepResult.outcome = StepOutcome::Scattered;
            stepResult.primary = current;

            while (stepResult.outcome == StepOutcome::Scattered)
            {
                stepResult = stepNeutronMultiChannel2D(stepResult.primary,
                                                       simulationConfig.slabThickness,
                                                       simulationConfig.slabWidth,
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

                for (const NeutronState2D &sec : stepResult.spawnedSecondaries)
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
                depositEnergy2D(energyDeposit2D,
                                energyDeposit1D,
                                stepResult.primary.x,
                                stepResult.primary.y,
                                stepResult.primary.energyMeV,
                                simulationConfig);
                ++absorbedCount;
                break;
            case StepOutcome::Transmitted:
                ++transmittedCount;
                break;
            case StepOutcome::Reflected:
                ++reflectedCount;
                break;
            case StepOutcome::Leaked:
                ++leakedCount;
                break;
            case StepOutcome::Scattered:
                break;
            }
        }
    }

    std::cout << "Spawned Secondaries: " << spawnedSecondaryCount << std::endl;
    std::cout << "Absorbed Count: " << absorbedCount << std::endl;
    std::cout << "Transmitted Count: " << transmittedCount << std::endl;
    std::cout << "Reflected Count: " << reflectedCount << std::endl;
    std::cout << "Leaked Count: " << leakedCount << std::endl;

    if (!writeDepositProfileCsv(simulationConfig.outputCsv, simulationConfig.slabThickness, energyDeposit1D))
    {
        return 1;
    }

    if (!writeDepositGrid2DCsv(simulationConfig.outputCsv2D,
                               simulationConfig.slabThickness,
                               simulationConfig.slabWidth,
                               simulationConfig.numBinsX,
                               simulationConfig.numBinsY,
                               energyDeposit2D))
    {
        return 1;
    }

    return 0;
}