#pragma once

#include <map>
#include <string>
#include <vector>

struct CrossSectionPoint
{
    double energyEv = 0.0;
    double crossSectionBarns = 0.0;
};

using CrossSectionTable = std::vector<CrossSectionPoint>;

using ReactionChannelMap = std::map<int, CrossSectionTable>;

bool writeDepositProfileCsv(const std::string &filename,
                            double slabThickness,
                            const std::vector<double> &energyDeposit);

bool loadEndfMf3Table(const std::string &filename,
                      int targetMt,
                      std::vector<CrossSectionPoint> &outPoints);

bool loadEndfMf3Channels(const std::string &filename,
                         const std::vector<int> &targetMts,
                         ReactionChannelMap &outChannels);

double interpolateSigmaBarns(const std::vector<CrossSectionPoint> &points,
                             double energyEv);