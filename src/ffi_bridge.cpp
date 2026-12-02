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
        cfg.numBins = ffiCfg.num_bins;
        cfg.neutronEnergy = ffiCfg.initial_energy_mev;
        cfg.numberDensityCm3 = ffiCfg.number_density_cm3;
        cfg.targetMassA = ffiCfg.target_mass_a;
        cfg.captureMt = ffiCfg.capture_mt;
        cfg.n2nMt = ffiCfg.n2n_mt;
        cfg.useMf4AngularDistributions = (ffiCfg.use_mf4_angles != 0);
        cfg.useMf6EnergyAngleDistributions = (ffiCfg.use_mf6_distributions != 0);
        cfg.endfFilePath = (ffiCfg.endf_file_path != nullptr)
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
        summary->spawned_secondaries_count = 0;
        summary->total_deposited_energy_mev = 0.0;
        summary->error_code = errorCode;
    }
} // namespace

extern "C" int run_slab_simulation(
    const FfiSimConfig *config,
    double *out_bin_energies,
    FfiSimSummary *out_summary)
{
    if (config == nullptr || out_bin_energies == nullptr || out_summary == nullptr)
    {
        zeroSummary(out_summary, kErrNullPointer);
        return kErrNullPointer;
    }

    zeroSummary(out_summary, kOk);

    if (config->num_bins <= 0 || config->slab_thickness_cm <= 0.0 ||
        config->initial_energy_mev <= 0.0 || config->number_density_cm3 <= 0.0)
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

        std::fill_n(out_bin_energies, cfg.numBins, 0.0);

        const double binWidth = cfg.binWidth();
        std::random_device rd;
        std::mt19937_64 rng(rd());

        auto runHistory = [&](NeutronState initial)
        {
            std::vector<NeutronState> queue;
            queue.push_back(initial);

            while (!queue.empty())
            {
                NeutronState state = queue.back();
                queue.pop_back();

                StepOutcome outcome = StepOutcome::Scattered;
                while (outcome == StepOutcome::Scattered)
                {
                    MultiChannelStepResult stepRes = stepNeutronMultiChannel(
                        state,
                        cfg.slabThickness,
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

                    for (const NeutronState &sec : stepRes.spawnedSecondaries)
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
                    const int bin = static_cast<int>(state.position / binWidth);
                    if (bin >= 0 && bin < cfg.numBins)
                    {
                        out_bin_energies[bin] += state.energyMeV;
                    }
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
                case StepOutcome::Scattered:
                    break;
                }
            }
        };

        for (std::size_t i = 0; i < cfg.numNeutrons; ++i)
        {
            NeutronState primary{0.0, 1, cfg.neutronEnergy};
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