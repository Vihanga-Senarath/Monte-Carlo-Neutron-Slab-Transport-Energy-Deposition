#include "config.hpp"
#include "io.hpp"
#include "transport.hpp"
#include <algorithm>
#include <chrono>
#include <cstddef>
#include <cstdint>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <random>
#include <string>
#include <thread>
#include <vector>

namespace
{
    struct ThreadTallies
    {
        std::size_t absorbed = 0;
        std::size_t transmitted = 0;
        std::size_t reflected = 0;
        std::size_t leaked = 0;
        std::size_t spawnedSecondaries = 0;
        std::vector<double> energyDeposit3D;
        std::vector<double> energyDeposit2D;
        std::vector<double> energyDeposit1D;

        ThreadTallies(std::size_t bins3D, std::size_t bins2D, std::size_t bins1D)
            : energyDeposit3D(bins3D, 0.0),
              energyDeposit2D(bins2D, 0.0),
              energyDeposit1D(bins1D, 0.0)
        {
        }
    };

    void depositEnergy3D(std::vector<double> &grid3D,
                         std::vector<double> &grid2D,
                         std::vector<double> &depthProfile1D,
                         double x,
                         double y,
                         double z,
                         double energyMeV,
                         const SimulationConfig &cfg)
    {
        if (energyMeV <= 0.0 || cfg.numBinsX <= 0 || cfg.numBinsY <= 0 || cfg.numBinsZ <= 0)
        {
            return;
        }

        const double dx = cfg.binWidthX();
        const double dy = cfg.binWidthY();
        const double dz = cfg.binWidthZ();
        if (dx <= 0.0 || dy <= 0.0 || dz <= 0.0)
        {
            return;
        }

        const int ix = std::clamp(static_cast<int>(x / dx), 0, cfg.numBinsX - 1);
        const int iy = std::clamp(static_cast<int>(y / dy), 0, cfg.numBinsY - 1);
        const int iz = std::clamp(static_cast<int>(z / dz), 0, cfg.numBinsZ - 1);

        const std::size_t nx = static_cast<std::size_t>(cfg.numBinsX);
        const std::size_t ny = static_cast<std::size_t>(cfg.numBinsY);
        const std::size_t ux = static_cast<std::size_t>(ix);
        const std::size_t uy = static_cast<std::size_t>(iy);
        const std::size_t uz = static_cast<std::size_t>(iz);

        const std::size_t idx2D = uy * nx + ux;
        const std::size_t idx3D = (uz * ny + uy) * nx + ux;

        grid2D[idx2D] += energyMeV;
        grid3D[idx3D] += energyMeV;
        depthProfile1D[ux] += energyMeV;
    }

    bool writeDepositGrid3DCsv(const std::string &filePath,
                               const SimulationConfig &cfg,
                               const std::vector<double> &grid3D)
    {
        if (cfg.outputCsv3D.empty() || filePath.empty() ||
            cfg.numBinsX <= 0 || cfg.numBinsY <= 0 || cfg.numBinsZ <= 0)
        {
            return true;
        }

        const std::size_t nx = static_cast<std::size_t>(cfg.numBinsX);
        const std::size_t ny = static_cast<std::size_t>(cfg.numBinsY);
        const std::size_t nz = static_cast<std::size_t>(cfg.numBinsZ);
        if (grid3D.size() < nx * ny * nz)
        {
            std::cerr << "Error: 3D energy deposit buffer smaller than expected grid size.\n";
            return false;
        }

        std::ofstream out(filePath);
        if (!out.is_open())
        {
            std::cerr << "Error: could not open 3D CSV output file: " << filePath << "\n";
            return false;
        }

        const double dx = cfg.binWidthX();
        const double dy = cfg.binWidthY();
        const double dz = cfg.binWidthZ();

        out << "ix,iy,iz,x_center_cm,y_center_cm,z_center_cm,deposited_energy_mev\n";
        out << std::setprecision(10);

        for (std::size_t iz = 0; iz < nz; ++iz)
        {
            const double zCenter = (static_cast<double>(iz) + 0.5) * dz;
            for (std::size_t iy = 0; iy < ny; ++iy)
            {
                const double yCenter = (static_cast<double>(iy) + 0.5) * dy;
                for (std::size_t ix = 0; ix < nx; ++ix)
                {
                    const double xCenter = (static_cast<double>(ix) + 0.5) * dx;
                    const std::size_t idx = (iz * ny + iy) * nx + ix;
                    out << ix << "," << iy << "," << iz << ","
                        << xCenter << "," << yCenter << "," << zCenter << ","
                        << grid3D[idx] << "\n";
                }
            }
        }

        return true;
    }

    std::size_t chooseThreadCount(std::size_t numNeutrons)
    {
        const unsigned int hw = std::thread::hardware_concurrency();
        const std::size_t maxThreads = (hw > 0) ? static_cast<std::size_t>(hw) : 4;
        const std::size_t safeNeutrons = std::max<std::size_t>(1, numNeutrons);
        return std::min<std::size_t>(maxThreads, safeNeutrons);
    }

    std::mt19937_64 makeThreadRng(std::uint64_t baseSeed, std::size_t threadIdx)
    {
        std::seed_seq seq{
            static_cast<std::uint32_t>(baseSeed & 0xffffffffULL),
            static_cast<std::uint32_t>(baseSeed >> 32),
            static_cast<std::uint32_t>(threadIdx & 0xffffffffULL),
            static_cast<std::uint32_t>(threadIdx >> 32)};
        return std::mt19937_64(seq);
    }
} // namespace

int main()
{
    SimulationConfig simulationConfig;

    if (simulationConfig.numBinsX <= 0 || simulationConfig.numBinsY <= 0 || simulationConfig.numBinsZ <= 0)
    {
        std::cerr << "Error: numBinsX, numBinsY, and numBinsZ must be positive.\n";
        return 1;
    }

    if (simulationConfig.slabThickness <= 0.0 ||
        simulationConfig.slabWidth <= 0.0 ||
        simulationConfig.slabDepth <= 0.0)
    {
        std::cerr << "Error: slabThickness, slabWidth, and slabDepth must be positive.\n";
        return 1;
    }

    const std::size_t binsX = static_cast<std::size_t>(simulationConfig.numBinsX);
    const std::size_t binsY = static_cast<std::size_t>(simulationConfig.numBinsY);
    const std::size_t binsZ = static_cast<std::size_t>(simulationConfig.numBinsZ);
    const std::size_t bins2D = binsX * binsY;
    const std::size_t bins3D = binsX * binsY * binsZ;

    std::vector<double> energyDeposit3D(bins3D, 0.0);
    std::vector<double> energyDeposit2D(bins2D, 0.0);
    std::vector<double> energyDeposit1D(binsX, 0.0);

    const double startX = 0.0;
    const double startY = 0.5 * simulationConfig.slabWidth;
    const double startZ = 0.5 * simulationConfig.slabDepth;

    std::size_t absorbedCount = 0;
    std::size_t transmittedCount = 0;
    std::size_t reflectedCount = 0;
    std::size_t leakedCount = 0;
    std::size_t spawnedSecondaryCount = 0;

    const std::size_t numThreads = chooseThreadCount(simulationConfig.numNeutrons);
    const std::size_t baseChunk = simulationConfig.numNeutrons / numThreads;
    const std::size_t remainder = simulationConfig.numNeutrons % numThreads;
    const std::uint64_t baseSeed = 20261211ULL;

    std::vector<ThreadTallies> threadTallies;
    threadTallies.reserve(numThreads);
    for (std::size_t t = 0; t < numThreads; ++t)
    {
        threadTallies.emplace_back(bins3D, bins2D, binsX);
    }

    std::vector<std::thread> workers;
    workers.reserve(numThreads);

    double transportMs = 0.0;

    if (simulationConfig.pureAbsorptionMode)
    {
        std::cout << "Running 3D pureAbsorptionMode: " << simulationConfig.numNeutrons
                  << " neutrons on " << numThreads << " threads...\n";

        const auto tStart = std::chrono::steady_clock::now();

        std::size_t nextStart = 0;
        for (std::size_t t = 0; t < numThreads; ++t)
        {
            const std::size_t count = baseChunk + (t < remainder ? 1 : 0);
            const std::size_t startIdx = nextStart;
            const std::size_t endIdx = startIdx + count;
            nextStart = endIdx;

            workers.emplace_back([&, t, startIdx, endIdx]()
                                 {
                std::mt19937_64 rng = makeThreadRng(baseSeed, t);
                ThreadTallies &local = threadTallies[t];

                for (std::size_t i = startIdx; i < endIdx; ++i)
                {
                    double x = startX;
                    double y = startY;
                    double z = startZ;
                    double ux = 1.0;
                    double uy = 0.0;
                    double uz = 0.0;
                    const double neutronEnergy = simulationConfig.neutronEnergy;

                    StepOutcome outcome = StepOutcome::Scattered;
                    while (outcome == StepOutcome::Scattered)
                    {
                        outcome = stepNeutron3D(x,
                                                y,
                                                z,
                                                ux,
                                                uy,
                                                uz,
                                                simulationConfig.slabThickness,
                                                simulationConfig.slabWidth,
                                                simulationConfig.slabDepth,
                                                simulationConfig.sigmaAbs,
                                                simulationConfig.sigmaTotal,
                                                rng);
                    }

                    switch (outcome)
                    {
                    case StepOutcome::Absorbed:
                        depositEnergy3D(local.energyDeposit3D,
                                        local.energyDeposit2D,
                                        local.energyDeposit1D,
                                        x,
                                        y,
                                        z,
                                        neutronEnergy,
                                        simulationConfig);
                        ++local.absorbed;
                        break;
                    case StepOutcome::Transmitted:
                        ++local.transmitted;
                        break;
                    case StepOutcome::Reflected:
                        ++local.reflected;
                        break;
                    case StepOutcome::Leaked:
                        ++local.leaked;
                        break;
                    case StepOutcome::Scattered:
                        break;
                    }
                } });
        }

        for (std::thread &th : workers)
        {
            th.join();
        }

        const auto tEnd = std::chrono::steady_clock::now();
        transportMs = std::chrono::duration<double, std::milli>(tEnd - tStart).count();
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
        std::cout << "Running 3D multi-channel transport: " << simulationConfig.numNeutrons
                  << " neutrons on " << numThreads << " threads...\n";

        const auto tStart = std::chrono::steady_clock::now();

        std::size_t nextStart = 0;
        for (std::size_t t = 0; t < numThreads; ++t)
        {
            const std::size_t count = baseChunk + (t < remainder ? 1 : 0);
            const std::size_t startIdx = nextStart;
            const std::size_t endIdx = startIdx + count;
            nextStart = endIdx;

            workers.emplace_back([&, t, startIdx, endIdx]()
                                 {
                std::mt19937_64 rng = makeThreadRng(baseSeed, t);
                ThreadTallies &local = threadTallies[t];

                std::vector<NeutronState3D> localStack;
                localStack.reserve(16);

                for (std::size_t i = startIdx; i < endIdx; ++i)
                {
                    localStack.clear();
                    localStack.push_back(NeutronState3D{
                        startX,
                        startY,
                        startZ,
                        1.0,
                        0.0,
                        0.0,
                        simulationConfig.neutronEnergy});

                    while (!localStack.empty())
                    {
                        NeutronState3D current = localStack.back();
                        localStack.pop_back();

                        MultiChannelStepResult3D stepResult;
                        stepResult.outcome = StepOutcome::Scattered;
                        stepResult.primary = current;

                        while (stepResult.outcome == StepOutcome::Scattered)
                        {
                            stepResult = stepNeutronMultiChannel3D(
                                stepResult.primary,
                                simulationConfig.slabThickness,
                                simulationConfig.slabWidth,
                                simulationConfig.slabDepth,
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

                            for (const NeutronState3D &sec : stepResult.spawnedSecondaries)
                            {
                                if (local.spawnedSecondaries < simulationConfig.maxSecondaryNeutrons)
                                {
                                    localStack.push_back(sec);
                                    ++local.spawnedSecondaries;
                                }
                            }
                            stepResult.spawnedSecondaries.clear();
                        }

                        switch (stepResult.outcome)
                        {
                        case StepOutcome::Absorbed:
                            depositEnergy3D(local.energyDeposit3D,
                                            local.energyDeposit2D,
                                            local.energyDeposit1D,
                                            stepResult.primary.x,
                                            stepResult.primary.y,
                                            stepResult.primary.z,
                                            stepResult.primary.energyMeV,
                                            simulationConfig);
                            ++local.absorbed;
                            break;
                        case StepOutcome::Transmitted:
                            ++local.transmitted;
                            break;
                    case StepOutcome::Reflected:
                            ++local.reflected;
                            break;
                        case StepOutcome::Leaked:
                            ++local.leaked;
                            break;
                        case StepOutcome::Scattered:
                            break;
                        }
                    }
                } });
        }

        for (std::thread &th : workers)
        {
            th.join();
        }

        const auto tEnd = std::chrono::steady_clock::now();
        transportMs = std::chrono::duration<double, std::milli>(tEnd - tStart).count();
    }

    for (const ThreadTallies &local : threadTallies)
    {
        absorbedCount += local.absorbed;
        transmittedCount += local.transmitted;
        reflectedCount += local.reflected;
        leakedCount += local.leaked;
        spawnedSecondaryCount += local.spawnedSecondaries;

        for (std::size_t idx = 0; idx < bins3D; ++idx)
        {
            energyDeposit3D[idx] += local.energyDeposit3D[idx];
        }
        for (std::size_t idx = 0; idx < bins2D; ++idx)
        {
            energyDeposit2D[idx] += local.energyDeposit2D[idx];
        }
        for (std::size_t idx = 0; idx < binsX; ++idx)
        {
            energyDeposit1D[idx] += local.energyDeposit1D[idx];
        }
    }

    std::cout << "Threads Used: " << numThreads << "\n";
    std::cout << "Transport Time: " << transportMs << " ms\n";
    std::cout << "Spawned Secondaries: " << spawnedSecondaryCount << "\n";
    std::cout << "Absorbed Count: " << absorbedCount << "\n";
    std::cout << "Transmitted Count: " << transmittedCount << "\n";
    std::cout << "Reflected Count: " << reflectedCount << "\n";
    std::cout << "Leaked Count: " << leakedCount << "\n";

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

    if (!writeDepositGrid3DCsv(simulationConfig.outputCsv3D, simulationConfig, energyDeposit3D))
    {
        return 1;
    }

    return 0;
}