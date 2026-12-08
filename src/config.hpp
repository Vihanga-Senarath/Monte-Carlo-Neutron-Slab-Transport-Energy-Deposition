#pragma once

#include <cstddef>
#include <string>
#include <vector>

struct SimulationConfig
{
    bool pureAbsorptionMode = false;
    std::size_t numNeutrons = 1000000;
    double slabThickness = 10.0;    // cm
    double slabWidth = 10.0;        // cm (lateral y-extent: [0, slabWidth])
    int numBinsX = 10;              // depth bins along x in [0, slabThickness]
    int numBinsY = 10;              // lateral bins along y in [0, slabWidth]
    double neutronEnergy = 2.5;     // MeV
    double numberDensityCm3 = 1e23; // atoms/cm^3
    double targetMassA = 55.935;    // Fe-56 mass number
    double sigmaAbs = 0.1;          // cm^-1
    double sigmaTotal = 0.1;        // cm^-1
    std::string endfFilePath = "endf_files/n-026_Fe_056.endf";

    std::vector<int> reactionMts = {2, 4, 5, 16, 51, 91, 102};
    int scatterMt = 2;   // ENDF MT for elastic scattering
    int captureMt = 102; // ENDF MT for radiative capture (n,gamma)
    int n2nMt = 16;      // ENDF MT for (n,2n) neutron multiplication

    bool useMf4AngularDistributions = true;
    bool useMf6EnergyAngleDistributions = true;
    std::size_t maxSecondaryNeutrons = 2000000;

    std::string outputCsv = "energy_deposit_profile.csv";
    std::string outputCsv2D = "energy_deposit_2d.csv";

    double binWidthX() const
    {
        return (numBinsX > 0) ? (slabThickness / numBinsX) : 0.0;
    }

    double binWidthY() const
    {
        return (numBinsY > 0) ? (slabWidth / numBinsY) : 0.0;
    }
};