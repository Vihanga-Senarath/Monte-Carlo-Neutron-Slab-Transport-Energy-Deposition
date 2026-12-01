#include "io.hpp"
#include <algorithm> // std::min
#include <cctype>    // std::isspace
#include <fstream>
#include <iostream>
#include <set>
#include <cmath>

namespace
{
    bool parseEndfFloat(const std::string &rawField, double &outValue)
    {
        std::string s;
        s.reserve(rawField.size() + 2);

        for (std::size_t i = 0; i < rawField.size(); ++i)
        {
            char c = rawField[i];
            if (std::isspace(static_cast<unsigned char>(c)))
            {
                continue;
            }

            if ((c == '+' || c == '-') && i > 0)
            {
                char prev = s.empty() ? '\0' : s.back();
                if (prev != 'e' && prev != 'E')
                {
                    s.push_back('e');
                }
            }
            s.push_back(c);
        }

        if (s.empty())
        {
            return false;
        }

        try
        {
            std::size_t processed = 0;
            double val = std::stod(s, &processed);
            if (processed == 0)
            {
                return false;
            }
            outValue = val;
            return true;
        }
        catch (...)
        {
            return false;
        }
    }

    bool extractMfMt(const std::string &line, int &mf, int &mt)
    {
        if (line.size() < 75)
        {
            return false;
        }

        try
        {
            std::string mfStr = line.substr(70, 2);
            std::string mtStr = line.substr(72, 3);
            mf = std::stoi(mfStr);
            mt = std::stoi(mtStr);
            return true;
        }
        catch (...)
        {
            return false;
        }
    }

    std::vector<double> extractLineFloats(const std::string &line)
    {
        std::vector<double> values;
        const std::size_t fieldWidth = 11;
        const std::size_t maxFields = 6;

        for (std::size_t f = 0; f < maxFields; ++f)
        {
            std::size_t start = f * fieldWidth;
            if (start >= line.size())
            {
                break;
            }
            std::size_t len = std::min(fieldWidth, line.size() - start);
            std::string field = line.substr(start, len);

            double val = 0.0;
            if (parseEndfFloat(field, val))
            {
                values.push_back(val);
            }
        }
        return values;
    }
}

bool writeDepositProfileCsv(const std::string &filename, double slabThickness, const std::vector<double> &energyDeposit)
{
    std::ofstream outFile(filename);
    if (!outFile.is_open())
    {
        std::cerr << "Error: could not open output file '" << filename << "'\n";
        return false;
    }

    outFile << "bin_index,bin_start_cm,bin_end_cm,energy_mev\n";

    const int numBins = static_cast<int>(energyDeposit.size());
    const double binWidth = (numBins > 0) ? (slabThickness / numBins) : 0.0;

    for (int b = 0; b < numBins; ++b)
    {
        const double binStart = b * binWidth;
        const double binEnd = (b + 1) * binWidth;
        outFile << b << "," << binStart << "," << binEnd << "," << energyDeposit[b] << "\n";
    }

    return true;
}

bool loadEndfMf3Channels(const std::string &filename,
                         const std::vector<int> &targetMts,
                         ReactionChannelMap &outChannels)
{
    outChannels.clear();

    if (targetMts.empty())
    {
        std::cerr << "Error: no target MT channels specified for '" << filename << "'\n";
        return false;
    }

    std::ifstream inFile(filename);
    if (!inFile.is_open())
    {
        std::cerr << "Error: could not open ENDF file '" << filename << "'\n";
        return false;
    }

    std::set<int> remainingMts(targetMts.begin(), targetMts.end());
    std::string line;

    enum class ParseState
    {
        SeekSection,
        ReadTab1Header,
        SkipInterpPairs,
        ReadDataPairs
    };

    ParseState state = ParseState::SeekSection;
    int activeMt = 0;
    int interpPairsRemaining = 0;
    int dataPairsRemaining = 0;
    std::vector<double> pendingValues;

    while (std::getline(inFile, line))
    {
        if (!line.empty() && line.back() == '\r')
        {
            line.pop_back();
        }

        int mf = 0;
        int mt = 0;
        if (!extractMfMt(line, mf, mt))
        {
            continue;
        }

        if (state != ParseState::SeekSection && (mf != 3 || mt != activeMt))
        {
            state = ParseState::SeekSection;
            activeMt = 0;
            interpPairsRemaining = 0;
            dataPairsRemaining = 0;
            pendingValues.clear();

            if (remainingMts.empty())
            {
                break;
            }
        }

        if (state == ParseState::SeekSection)
        {
            if (mf == 3 && remainingMts.find(mt) != remainingMts.end())
            {
                activeMt = mt;
                remainingMts.erase(mt);
                outChannels[activeMt].clear();
                pendingValues.clear();
                state = ParseState::ReadTab1Header;
            }
            continue;
        }

        std::vector<double> floats = extractLineFloats(line);
        if (floats.empty())
        {
            continue;
        }

        if (state == ParseState::ReadTab1Header)
        {
            const int nr = (floats.size() >= 5) ? static_cast<int>(std::llround(floats[4])) : 0;
            const int np = (floats.size() >= 6) ? static_cast<int>(std::llround(floats[5])) : 0;

            interpPairsRemaining = std::max(0, nr);
            dataPairsRemaining = std::max(0, np);
            pendingValues.clear();

            state = (interpPairsRemaining > 0) ? ParseState::SkipInterpPairs
                                               : ParseState::ReadDataPairs;
            continue;
        }

        for (double v : floats)
        {
            pendingValues.push_back(v);

            while (pendingValues.size() >= 2)
            {
                const double a = pendingValues[0];
                const double b = pendingValues[1];
                pendingValues.erase(pendingValues.begin(), pendingValues.begin() + 2);

                if (state == ParseState::SkipInterpPairs)
                {
                    if (interpPairsRemaining > 0)
                    {
                        --interpPairsRemaining;
                    }
                    if (interpPairsRemaining == 0)
                    {
                        state = ParseState::ReadDataPairs;
                    }
                }
                else if (state == ParseState::ReadDataPairs)
                {
                    if (dataPairsRemaining > 0)
                    {
                        outChannels[activeMt].push_back({a, b});
                        --dataPairsRemaining;
                    }
                }
            }
        }
    }

    for (int mt : targetMts)
    {
        if (outChannels[mt].empty())
        {
            std::cerr << "Warning: no MF=3 points loaded for MT=" << mt
                      << " in '" << filename << "'\n";
        }
    }

    return true;
}

double interpolateSigmaBarns(const std::vector<CrossSectionPoint> &table,
                             double energyEv)
{
    if (table.empty())
    {
        return 0.0;
    }

    if (energyEv <= table.front().energyEv)
    {
        return table.front().crossSectionBarns;
    }

    if (energyEv >= table.back().energyEv)
    {
        return table.back().crossSectionBarns;
    }

    const auto it = std::lower_bound(
        table.begin(),
        table.end(),
        energyEv,
        [](const CrossSectionPoint &pt, double targetEnergy)
        {
            return pt.energyEv < targetEnergy;
        });

    if (it == table.begin())
    {
        return table.front().crossSectionBarns;
    }

    if (it == table.end())
    {
        return table.back().crossSectionBarns;
    }

    const CrossSectionPoint &high = *it;
    const CrossSectionPoint &low = *(it - 1);
    const double dE = high.energyEv - low.energyEv;

    if (dE <= 0.0)
    {
        return low.crossSectionBarns;
    }

    const double fraction = (energyEv - low.energyEv) / dE;
    return low.crossSectionBarns + fraction * (high.crossSectionBarns - low.crossSectionBarns);
}