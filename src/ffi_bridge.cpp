#include "ffi_bridge.h"

#include "config.hpp"
#include "io.hpp"
#include "transport.hpp"

#include <algorithm>
#include <cstddef>
#include <random>
#include <string>
#include <vector>

namespace
{
    constexpr int kOk = 0;
    constexpr int kErrNullPointer = 1;
    constexpr int kErrInvalidConfig = 2;
    constexpr int kErrLoadEndf = 3;
    constexpr int kErrUnknown = 99;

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
        double *outDeposit2D,
        const SimulationConfig &cfg,
        double x,
        double y,
        double energyMeV)
    {
        if (outDeposit2D == nullptr || cfg.numBinsX <= 0 || cfg.numBinsY <= 0 || energyMeV <= 0.0)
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

        outDeposit2D[idx2D] += energyMeV;
    }

    void addDeposit3D(
        double *outDeposit3D,
        std::vector<double> &deposit3D,
        const SimulationConfig &cfg,
        double x,
        double y,
        double z,
        double energyMeV)
    {
        if (cfg.numBinsX <= 0 || cfg.numBinsY <= 0 || cfg.numBinsZ <= 0 || energyMeV <= 0.0)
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

        if (outDeposit3D != nullptr)
        {
            outDeposit3D[idx3D] += energyMeV;
        }
        else if (idx3D < deposit3D.size())
        {
            deposit3D[idx3D] += energyMeV;
        }
    }
} // namespace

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

        if (config->num_bins > 0 && out_bin_energies != nullptr)
        {
            std::fill_n(out_bin_energies, config->num_bins, 0.0);
        }

        const std::size_t grid2dSize =
            static_cast<std::size_t>(cfg.numBinsX) * static_cast<std::size_t>(cfg.numBinsY);
        std::fill_n(out_deposit_2d, grid2dSize, 0.0);

        const std::size_t grid3dSize =
            static_cast<std::size_t>(cfg.numBinsX) *
            static_cast<std::size_t>(cfg.numBinsY) *
            static_cast<std::size_t>(cfg.numBinsZ);

        if (out_deposit_3d != nullptr && grid3dSize > 0)
        {
            std::fill_n(out_deposit_3d, grid3dSize, 0.0);
        }
        std::vector<double> deposit3D((out_deposit_3d == nullptr) ? grid3dSize : 0, 0.0);

        const double binWidth1D = (config->num_bins > 0)
                                      ? (cfg.slabThickness / static_cast<double>(config->num_bins))
                                      : 0.0;

        std::random_device rd;
        std::mt19937_64 rng(rd());

        auto runHistory = [&](NeutronState3D initial)
        {
            std::vector<NeutronState3D> queue;
            queue.push_back(initial);

            while (!queue.empty())
            {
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
                        if (out_summary->spawned_secondaries_count < cfg.maxSecondaryNeutrons)
                        {
                            queue.push_back(sec);
                            ++out_summary->spawned_secondaries_count;
                        }
                    }
                }

                switch (outcome)
                {
                case StepOutcome::Absorbed:
                {
                    if (config->num_bins > 0 && out_bin_energies != nullptr && binWidth1D > 0.0)
                    {
                        const int bin = static_cast<int>(state.x / binWidth1D);
                        if (bin >= 0 && bin < config->num_bins)
                        {
                            out_bin_energies[bin] += state.energyMeV;
                        }
                    }

                    addDeposit2D(out_deposit_2d, cfg, state.x, state.y, state.energyMeV);
                    addDeposit3D(
                        out_deposit_3d,
                        deposit3D,
                        cfg,
                        state.x,
                        state.y,
                        state.z,
                        state.energyMeV);

                    out_summary->total_deposited_energy_mev += state.energyMeV;
                    ++out_summary->absorbed_count;
                    break;
                }
                case StepOutcome::Transmitted:
                    ++out_summary->transmitted_count;
                    break;
                case StepOutcome::Reflected:
                    ++out_summary->reflected_count;
                    break;
                case StepOutcome::Leaked:
                    ++out_summary->leaked_count;
                    break;
                case StepOutcome::Scattered:
                    break;
                }
            }
        };

        for (std::size_t i = 0; i < cfg.numNeutrons; ++i)
        {
            NeutronState3D primary{
                0.0,
                0.5 * cfg.slabWidth,
                0.5 * cfg.slabDepth,
                1.0,
                0.0,
                0.0,
                cfg.neutronEnergy};
            runHistory(primary);
        }

        return kOk;
    }
    catch (...)
    {
        out_summary->error_code = kErrUnknown;
        return kErrUnknown;
    }
}