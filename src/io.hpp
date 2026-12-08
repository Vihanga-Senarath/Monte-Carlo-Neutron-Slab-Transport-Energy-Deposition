#pragma once

#include <map>
#include <string>
#include <utility>
#include <vector>

struct CrossSectionPoint
{
    double energyEv = 0.0;
    double crossSectionBarns = 0.0;
};

using CrossSectionTable = std::vector<CrossSectionPoint>;

using ReactionChannelMap = std::map<int, CrossSectionTable>;

struct Mf4EnergyDistribution
{
    double incidentEnergyEv = 0.0;
    int lt = 0;
    std::vector<double> legendreCoeffs;
    std::vector<std::pair<double, double>> tabulatedPdf;
};

struct Mf4AngularData
{
    int lct = 1;
    int ltt = 1;
    std::vector<Mf4EnergyDistribution> distributions;
};

using Mf4ChannelMap = std::map<int, Mf4AngularData>;

struct Mf6OutgoingEntry
{
    double outgoingEnergyEv = 0.0;
    std::vector<double> legendreCoeffs;
    std::vector<std::pair<double, double>> anglePdf;
};

struct Mf6IncidentBlock
{
    double incidentEnergyEv = 0.0;
    std::vector<Mf6OutgoingEntry> entries;
};

struct Mf6ProductSubsection
{
    int zap = 0;
    double awp = 0.0;
    int lip = 0;
    int law = 1;
    double multiplicity = 1.0;
    std::vector<Mf6IncidentBlock> blocks;
};

struct Mf6ChannelData
{
    int lct = 1;
    std::vector<Mf6ProductSubsection> products;
};

using Mf6ChannelMap = std::map<int, Mf6ChannelData>;

bool writeDepositProfileCsv(const std::string &filename,
                            double slabThickness,
                            const std::vector<double> &energyDeposit);

bool writeDepositGrid2DCsv(const std::string &filename,
                           double slabThickness,
                           double slabWidth,
                           int numBinsX,
                           int numBinsY,
                           const std::vector<double> &energyDeposit2D);

bool loadEndfMf3Table(const std::string &filename,
                      int targetMt,
                      std::vector<CrossSectionPoint> &outPoints);

bool loadEndfMf3Channels(const std::string &filename,
                         const std::vector<int> &targetMts,
                         ReactionChannelMap &outChannels);

bool loadEndfMf4Channels(const std::string &filename,
                         const std::vector<int> &targetMts,
                         Mf4ChannelMap &outMf4);

bool loadEndfMf6Channels(const std::string &filename,
                         const std::vector<int> &targetMts,
                         Mf6ChannelMap &outMf6);

double interpolateSigmaBarns(const std::vector<CrossSectionPoint> &points,
                             double energyEv);