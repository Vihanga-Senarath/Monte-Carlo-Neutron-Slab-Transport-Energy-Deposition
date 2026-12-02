#pragma once

#include <cstddef>
#include <string>
#include <vector>

struct SimulationConfig
{
    std::size_t numNeutrons = 100000;
    double slabThickness = 10.0; // cm
    int numBins = 10;
    double neutronEnergy = 2.5;       // MeV
    double numberDensityCm3 = 1e23; // atoms/cm^3
    double targetMassA = 3.016;       // target mass ratio / mass number A
    double sigmaAbs = 0.1;            // cm^-1 (baseline/fallback)
    double sigmaTotal = 0.5;          // cm^-1 (baseline/fallback)
    std::string endfFilePath = "endf_files/n-006_C_012.endf";

    std::vector<int> reactionMts = {2, 4, 16, 51, 91, 102};
    int scatterMt = 2;   // ENDF MT for elastic scattering
    int captureMt = 102; // ENDF MT for radiative capture (n,gamma)
    int n2nMt = 16;      // ENDF MT for (n,2n) neutron multiplication

    bool useMf4AngularDistributions = true;
    bool useMf6EnergyAngleDistributions = true;
    std::size_t maxSecondaryNeutrons = 2000000;

    std::string outputCsv = "energy_deposit_profile.csv";

    double binWidth() const
    {
        return (numBins > 0) ? (slabThickness / numBins) : 0.0;
    }
};