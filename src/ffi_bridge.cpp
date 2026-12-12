#include "ffi_bridge.h"

#include "config.hpp"
#include "io.hpp"
#include "transport.hpp"

#include <algorithm>
#include <array>
#include <atomic>
#include <cstddef>
#include <random>
#include <string>
#include <thread>
#include <vector>

namespace
{
    constexpr int kOk = 0;
    constexpr int kErrNullPointer = 1;
    constexpr int kErrInvalidConfig = 2;
    constexpr int kErrLoadEndf = 3;
    constexpr int kErrCancelled = 4;
    constexpr int kErrUnknown = 99;

    std::atomic<bool> g_isRunning{false};
    std::atomic<bool> g_cancelRequested{false};
    std::atomic<std::size_t> g_completedNeutrons{0};
    std::atomic<std::size_t> g_totalNeutrons{0};

    struct WorkerTallies
    {
        std::size_t absorbedCount = 0;
        std::size_t transmittedCount = 0;
        std::size_t reflectedCount = 0;
        std::size_t leakedCount = 0;
        std::size_t spawnedSecondariesCount = 0;
        double totalDepositedEnergyMev = 0.0;

        std::vector<double> bins1d;
        std::vector<double> deposit2d;
        std::vector<double> deposit3d;
    };

    std::size_t chooseWorkerCount(std::size_t numNeutrons)
    {
        if (numNeutrons == 0)
        {
            return 1;
        }
        const unsigned int hw = std::thread::hardware_concurrency();
        const std::size_t target = (hw == 0) ? 4 : static_cast<std::size_t>(hw);
        return std::max<std::size_t>(1, std::min<std::size_t>(target, numNeutrons));
    }

    std::mt19937_64 makeWorkerRng(std::size_t workerIndex)
    {
        std::random_device rd;
        std::array<std::uint_least32_t, 6> seedData{
            rd(),
            rd(),
            static_cast<std::uint_least32_t>(workerIndex & 0xFFFFFFFFu),
            static_cast<std::uint_least32_t>((workerIndex >> 32) & 0xFFFFFFFFu),
            0x9E3779B9u,
            0x85EBCA6Bu,
        };
        std::seed_seq seq(seedData.begin(), seedData.end());
        return std::mt19937_64(seq);
    }

    SimulationConfig toSimConfig(const FfiSimConfig &ffiCfg)
    {
        SimulationConfig cfg;
        cfg.numNeutrons = ffiCfg.num_neutrons;
        cfg.slabThickness = ffiCfg.slab_thickness_cm;
        if (ffiCfg.slab_width_cm > 0.0)
        {
            cfg.slabWidth = ffiCfg.slab_width_cm;
        }
        if (ffiCfg.slab_depth_cm > 0.0)
        {
            cfg.slabDepth = ffiCfg.slab_depth_cm;
        }
        if (ffiCfg.num_bins_x > 0)
        {
            cfg.numBinsX = ffiCfg.num_bins_x;
        }
        if (ffiCfg.num_bins_y > 0)
        {
            cfg.numBinsY = ffiCfg.num_bins_y;
        }
        if (ffiCfg.num_bins_z > 0)
        {
            cfg.numBinsZ = ffiCfg.num_bins_z;
        }
        cfg.neutronEnergy = ffiCfg.initial_energy_mev;
        cfg.numberDensityCm3 = ffiCfg.number_density_cm3;
        if (ffiCfg.target_mass_a > 0.0)
        {
            cfg.targetMassA = ffiCfg.target_mass_a;
        }
        if (ffiCfg.capture_mt > 0)
        {
            cfg.captureMt = ffiCfg.capture_mt;
        }
        if (ffiCfg.n2n_mt > 0)
        {
            cfg.n2nMt = ffiCfg.n2n_mt;
        }
        cfg.useMf4AngularDistributions = (ffiCfg.use_mf4_angles != 0);
        cfg.useMf6EnergyAngleDistributions = (ffiCfg.use_mf6_distributions != 0);
        cfg.endfFilePath = (ffiCfg.endf_file_path != nullptr && ffiCfg.endf_file_path[0] != '\0')
                               ? std::string(ffiCfg.endf_file_path)
                               : std::string("endf_files/n-026_Fe_056.endf");
        return cfg;
    }

    void zeroSummary(FfiSimSummary *summary, int errorCode)
    {
        if (summary == nullptr)
        {
            return;
        }
        summary->absorbed_count = 0;
        summary->transmitted_count = 0;
        summary->reflected_count = 0;
        summary->leaked_count = 0;
        summary->spawned_secondaries_count = 0;
        summary->total_deposited_energy_mev = 0.0;
        summary->error_code = errorCode;
    }

    void addDeposit2D(
        std::vector<double> &deposit2D,
        const SimulationConfig &cfg,
        double x,
        double y,
        double energyMeV)
    {
        if (deposit2D.empty() || cfg.numBinsX <= 0 || cfg.numBinsY <= 0 || energyMeV <= 0.0)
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

        if (idx2D < deposit2D.size())
        {
            deposit2D[idx2D] += energyMeV;
        }
    }

    void addDeposit3D(
        std::vector<double> &deposit3D,
        const SimulationConfig &cfg,
        double x,
        double y,
        double z,
        double energyMeV)
    {
        if (deposit3D.empty() || cfg.numBinsX <= 0 || cfg.numBinsY <= 0 || cfg.numBinsZ <= 0 ||
            energyMeV <= 0.0)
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
        const std::size_t idx3D =
            (static_cast<std::size_t>(iz) * ny + static_cast<std::size_t>(iy)) * nx +
            static_cast<std::size_t>(ix);

        if (idx3D < deposit3D.size())
        {
            deposit3D[idx3D] += energyMeV;
        }
    }
} // namespace

extern "C" void request_simulation_cancel(void)
{
    g_cancelRequested.store(true, std::memory_order_relaxed);
}

extern "C" void get_simulation_progress(size_t *out_completed, size_t *out_total)
{
    if (out_completed != nullptr)
    {
        *out_completed = g_completedNeutrons.load(std::memory_order_relaxed);
    }
    if (out_total != nullptr)
    {
        *out_total = g_totalNeutrons.load(std::memory_order_relaxed);
    }
}

extern "C" int run_slab_simulation(
    const FfiSimConfig *config,
    double *out_bin_energies,
    double *out_deposit_2d,
    FfiSimSummary *out_summary,
    double *out_deposit_3d)
{
    if (config == nullptr || out_deposit_2d == nullptr || out_summary == nullptr)
    {
        zeroSummary(out_summary, kErrNullPointer);
        return kErrNullPointer;
    }

    if (config->num_bins > 0 && out_bin_energies == nullptr)
    {
        zeroSummary(out_summary, kErrNullPointer);
        return kErrNullPointer;
    }

    zeroSummary(out_summary, kOk);

    if (config->num_bins < 0 || config->num_bins_x <= 0 || config->num_bins_y <= 0 ||
        config->num_bins_z < 0 || config->slab_thickness_cm <= 0.0 ||
        config->slab_width_cm <= 0.0 || config->initial_energy_mev <= 0.0 ||
        config->number_density_cm3 <= 0.0)
    {
        out_summary->error_code = kErrInvalidConfig;
        return kErrInvalidConfig;
    }

    g_cancelRequested.store(false, std::memory_order_relaxed);
    g_completedNeutrons.store(0, std::memory_order_relaxed);
    g_totalNeutrons.store(config->num_neutrons, std::memory_order_relaxed);
    g_isRunning.store(true, std::memory_order_relaxed);

    struct RunGuard
    {
        ~RunGuard() { g_isRunning.store(false, std::memory_order_relaxed); }
    } runGuard;

    try
    {
        const SimulationConfig cfg = toSimConfig(*config);

        std::vector<int> targetMts = cfg.reactionMts;
        for (int mt : {cfg.scatterMt, cfg.captureMt, cfg.n2nMt})
        {
            if (mt > 0 && std::find(targetMts.begin(), targetMts.end(), mt) == targetMts.end())
            {
                targetMts.push_back(mt);
            }
        }

        ReactionChannelMap mf3Channels;
        if (!loadEndfMf3Channels(cfg.endfFilePath, targetMts, mf3Channels))
        {
            out_summary->error_code = kErrLoadEndf;
            return kErrLoadEndf;
        }

        Mf4ChannelMap mf4Channels;
        if (cfg.useMf4AngularDistributions)
        {
            loadEndfMf4Channels(cfg.endfFilePath, targetMts, mf4Channels);
        }

        Mf6ChannelMap mf6Channels;
        if (cfg.useMf6EnergyAngleDistributions)
        {
            loadEndfMf6Channels(cfg.endfFilePath, targetMts, mf6Channels);
        }

        const std::size_t bins1dCount =
            (config->num_bins > 0) ? static_cast<std::size_t>(config->num_bins) : 0;
        if (bins1dCount > 0 && out_bin_energies != nullptr)
        {
            std::fill_n(out_bin_energies, bins1dCount, 0.0);
        }

        const std::size_t grid2dSize =
            static_cast<std::size_t>(cfg.numBinsX) * static_cast<std::size_t>(cfg.numBinsY);
        std::fill_n(out_deposit_2d, grid2dSize, 0.0);

        const std::size_t grid3dSize =
            (out_deposit_3d != nullptr && cfg.numBinsZ > 0)
                ? (static_cast<std::size_t>(cfg.numBinsX) *
                   static_cast<std::size_t>(cfg.numBinsY) *
                   static_cast<std::size_t>(cfg.numBinsZ))
                : 0;
        if (out_deposit_3d != nullptr && grid3dSize > 0)
        {
            std::fill_n(out_deposit_3d, grid3dSize, 0.0);
        }

        const double binWidth1D = (bins1dCount > 0)
                                      ? (cfg.slabThickness / static_cast<double>(bins1dCount))
                                      : 0.0;

        const std::size_t numWorkers = chooseWorkerCount(cfg.numNeutrons);
        std::vector<WorkerTallies> workerTallies(numWorkers);
        std::vector<std::thread> threads;
        threads.reserve(numWorkers);

        const std::size_t baseChunk = cfg.numNeutrons / numWorkers;
        const std::size_t remainder = cfg.numNeutrons % numWorkers;

        std::size_t nextStart = 0;
        for (std::size_t t = 0; t < numWorkers; ++t)
        {
            const std::size_t count = baseChunk + (t < remainder ? 1 : 0);
            const std::size_t startIdx = nextStart;
            const std::size_t endIdx = startIdx + count;
            nextStart = endIdx;

            workerTallies[t].bins1d.assign(bins1dCount, 0.0);
            workerTallies[t].deposit2d.assign(grid2dSize, 0.0);
            workerTallies[t].deposit3d.assign(grid3dSize, 0.0);

            threads.emplace_back([&, t, startIdx, endIdx]()
                                 {
                WorkerTallies &local = workerTallies[t];
                std::mt19937_64 rng = makeWorkerRng(t);
                std::vector<NeutronState3D> queue;
                std::size_t localBatchDone = 0;
                constexpr std::size_t kBatchFlush = 256;

                for (std::size_t i = startIdx; i < endIdx; ++i)
                {
                    if (g_cancelRequested.load(std::memory_order_relaxed))
                    {
                        break;
                    }

                    queue.clear();
                    queue.push_back(NeutronState3D{
                        0.0,
                        0.5 * cfg.slabWidth,
                        0.5 * cfg.slabDepth,
                        1.0,
                        0.0,
                        0.0,
                        cfg.neutronEnergy});

                    while (!queue.empty())
                    {
                        if (g_cancelRequested.load(std::memory_order_relaxed))
                        {
                            queue.clear();
                            break;
                        }

                        NeutronState3D state = queue.back();
                        queue.pop_back();

                        StepOutcome outcome = StepOutcome::Scattered;
                        while (outcome == StepOutcome::Scattered)
                        {
                            MultiChannelStepResult3D stepRes = stepNeutronMultiChannel3D(
                                state,
                                cfg.slabThickness,
                                cfg.slabWidth,
                                cfg.slabDepth,
                                mf3Channels,
                                mf4Channels,
                                mf6Channels,
                                cfg.numberDensityCm3,
                                cfg.targetMassA,
                                cfg.captureMt,
                                cfg.n2nMt,
                                cfg.useMf4AngularDistributions,
                                cfg.useMf6EnergyAngleDistributions,
                                rng);

                            state = stepRes.primary;
                            outcome = stepRes.outcome;

                            for (const NeutronState3D &sec : stepRes.spawnedSecondaries)
                            {
                                if (local.spawnedSecondariesCount < cfg.maxSecondaryNeutrons)
                                {
                                    queue.push_back(sec);
                                    ++local.spawnedSecondariesCount;
                                }
                            }
                        }

                        switch (outcome)
                        {
                        case StepOutcome::Absorbed:
                        {
                            if (bins1dCount > 0 && binWidth1D > 0.0)
                            {
                                const int bin = static_cast<int>(state.x / binWidth1D);
                                if (bin >= 0 && static_cast<std::size_t>(bin) < bins1dCount)
                                {
                                    local.bins1d[static_cast<std::size_t>(bin)] += state.energyMeV;
                                }
                            }

                            addDeposit2D(local.deposit2d, cfg, state.x, state.y, state.energyMeV);
                            if (grid3dSize > 0)
                            {
                                addDeposit3D(
                                    local.deposit3d,
                                    cfg,
                                    state.x,
                                    state.y,
                                    state.z,
                                    state.energyMeV);
                            }

                            local.totalDepositedEnergyMev += state.energyMeV;
                            ++local.absorbedCount;
                            break;
                        }
                        case StepOutcome::Transmitted:
                            ++local.transmittedCount;
                            break;
                        case StepOutcome::Reflected:
                            ++local.reflectedCount;
                            break;
                        case StepOutcome::Leaked:
                            ++local.leakedCount;
                            break;
                        case StepOutcome::Scattered:
                            break;
                        }
                    }

                    ++localBatchDone;
                    if (localBatchDone >= kBatchFlush)
                    {
                        g_completedNeutrons.fetch_add(localBatchDone, std::memory_order_relaxed);
                        localBatchDone = 0;
                    }
                }

                if (localBatchDone > 0)
                {
                    g_completedNeutrons.fetch_add(localBatchDone, std::memory_order_relaxed);
                } });
        }

        for (std::thread &th : threads)
        {
            if (th.joinable())
            {
                th.join();
            }
        }

        for (const WorkerTallies &local : workerTallies)
        {
            out_summary->absorbed_count += local.absorbedCount;
            out_summary->transmitted_count += local.transmittedCount;
            out_summary->reflected_count += local.reflectedCount;
            out_summary->leaked_count += local.leakedCount;
            out_summary->spawned_secondaries_count += local.spawnedSecondariesCount;
            out_summary->total_deposited_energy_mev += local.totalDepositedEnergyMev;

            if (bins1dCount > 0 && out_bin_energies != nullptr)
            {
                for (std::size_t b = 0; b < bins1dCount; ++b)
                {
                    out_bin_energies[b] += local.bins1d[b];
                }
            }

            for (std::size_t idx = 0; idx < grid2dSize; ++idx)
            {
                out_deposit_2d[idx] += local.deposit2d[idx];
            }

            if (grid3dSize > 0 && out_deposit_3d != nullptr)
            {
                for (std::size_t idx = 0; idx < grid3dSize; ++idx)
                {
                    out_deposit_3d[idx] += local.deposit3d[idx];
                }
            }
        }

        if (g_cancelRequested.load(std::memory_order_relaxed))
        {
            out_summary->error_code = kErrCancelled;
            return kErrCancelled;
        }

        return kOk;
    }
    catch (...)
    {
        out_summary->error_code = kErrUnknown;
        return kErrUnknown;
    }
}