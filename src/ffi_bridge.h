#pragma once

#include <stddef.h>

#ifdef __cplusplus
extern "C"
{
#endif

    typedef struct
    {
        size_t num_neutrons;
        double slab_thickness_cm;
        double slab_width_cm;
        double slab_depth_cm;
        int num_bins;
        int num_bins_x;
        int num_bins_y;
        int num_bins_z;
        double initial_energy_mev;
        double number_density_cm3;
        double target_mass_a;
        int capture_mt;
        int n2n_mt;
        int use_mf4_angles;
        int use_mf6_distributions;
        const char *endf_file_path;
    } FfiSimConfig;

    typedef struct
    {
        size_t absorbed_count;
        size_t transmitted_count;
        size_t reflected_count;
        size_t leaked_count;
        size_t spawned_secondaries_count;
        double total_deposited_energy_mev;
        int error_code;
    } FfiSimSummary;

    int run_slab_simulation(
        const FfiSimConfig *config,
        double *out_bin_energies,
        double *out_deposit_2d,
        FfiSimSummary *out_summary,
        double *out_deposit_3d);

    void request_simulation_cancel(void);

    void get_simulation_progress(size_t *out_completed, size_t *out_total);

#ifdef __cplusplus
}
#endif