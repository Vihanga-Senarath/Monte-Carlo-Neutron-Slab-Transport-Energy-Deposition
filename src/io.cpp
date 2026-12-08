#include "io.hpp"

#include <algorithm>
#include <cctype>
#include <cmath>
#include <fstream>
#include <iostream>
#include <set>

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

    int asInt(const std::vector<double> &floats, std::size_t idx, int fallback = 0)
    {
        if (idx >= floats.size())
        {
            return fallback;
        }
        return static_cast<int>(std::llround(floats[idx]));
    }

    double asDouble(const std::vector<double> &floats, std::size_t idx, double fallback = 0.0)
    {
        if (idx >= floats.size())
        {
            return fallback;
        }
        return floats[idx];
    }

    bool readPairsFromStream(std::ifstream &inFile,
                             int targetMf,
                             int targetMt,
                             int numPairs,
                             std::vector<double> &carry,
                             std::vector<std::pair<double, double>> &outPairs,
                             std::string &currentLine,
                             bool &hasCurrentLine)
    {
        outPairs.clear();
        if (numPairs <= 0)
        {
            return true;
        }

        outPairs.reserve(static_cast<std::size_t>(numPairs));

        auto consumeCarry = [&]()
        {
            while (carry.size() >= 2 && static_cast<int>(outPairs.size()) < numPairs)
            {
                outPairs.emplace_back(carry[0], carry[1]);
                carry.erase(carry.begin(), carry.begin() + 2);
            }
        };

        consumeCarry();
        if (static_cast<int>(outPairs.size()) >= numPairs)
        {
            return true;
        }

        while (true)
        {
            if (!hasCurrentLine)
            {
                if (!std::getline(inFile, currentLine))
                {
                    return static_cast<int>(outPairs.size()) == numPairs;
                }
                if (!currentLine.empty() && currentLine.back() == '\r')
                {
                    currentLine.pop_back();
                }
                hasCurrentLine = true;
            }

            int mf = 0;
            int mt = 0;
            if (!extractMfMt(currentLine, mf, mt) || mf != targetMf || mt != targetMt)
            {
                return static_cast<int>(outPairs.size()) == numPairs;
            }

            std::vector<double> lineFloats = extractLineFloats(currentLine);
            hasCurrentLine = false;
            carry.insert(carry.end(), lineFloats.begin(), lineFloats.end());
            consumeCarry();

            if (static_cast<int>(outPairs.size()) >= numPairs)
            {
                return true;
            }
        }
    }

    bool readFloatsFromStream(std::ifstream &inFile,
                              int targetMf,
                              int targetMt,
                              int count,
                              std::vector<double> &carry,
                              std::vector<double> &outFloats,
                              std::string &currentLine,
                              bool &hasCurrentLine)
    {
        outFloats.clear();
        if (count <= 0)
        {
            return true;
        }

        outFloats.reserve(static_cast<std::size_t>(count));

        auto consumeCarry = [&]()
        {
            while (!carry.empty() && static_cast<int>(outFloats.size()) < count)
            {
                outFloats.push_back(carry.front());
                carry.erase(carry.begin());
            }
        };

        consumeCarry();
        if (static_cast<int>(outFloats.size()) >= count)
        {
            return true;
        }

        while (true)
        {
            if (!hasCurrentLine)
            {
                if (!std::getline(inFile, currentLine))
                {
                    return static_cast<int>(outFloats.size()) == count;
                }
                if (!currentLine.empty() && currentLine.back() == '\r')
                {
                    currentLine.pop_back();
                }
                hasCurrentLine = true;
            }

            int mf = 0;
            int mt = 0;
            if (!extractMfMt(currentLine, mf, mt) || mf != targetMf || mt != targetMt)
            {
                return static_cast<int>(outFloats.size()) == count;
            }

            std::vector<double> lineFloats = extractLineFloats(currentLine);
            hasCurrentLine = false;
            carry.insert(carry.end(), lineFloats.begin(), lineFloats.end());
            consumeCarry();

            if (static_cast<int>(outFloats.size()) >= count)
            {
                return true;
            }
        }
    }

    bool nextRecordInSection(std::ifstream &inFile,
                             int targetMf,
                             int targetMt,
                             std::vector<double> &carry,
                             std::vector<double> &outRecordFloats,
                             std::string &currentLine,
                             bool &hasCurrentLine)
    {
        carry.clear();
        outRecordFloats.clear();

        while (true)
        {
            if (!hasCurrentLine)
            {
                if (!std::getline(inFile, currentLine))
                {
                    return false;
                }
                if (!currentLine.empty() && currentLine.back() == '\r')
                {
                    currentLine.pop_back();
                }
                hasCurrentLine = true;
            }

            int mf = 0;
            int mt = 0;
            if (!extractMfMt(currentLine, mf, mt) || mf != targetMf || mt != targetMt)
            {
                return false;
            }

            outRecordFloats = extractLineFloats(currentLine);
            hasCurrentLine = false;
            if (!outRecordFloats.empty())
            {
                return true;
            }
        }
    }
}

bool writeDepositProfileCsv(const std::string &filename,
                            double slabThickness,
                            const std::vector<double> &energyDeposit)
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

bool writeDepositGrid2DCsv(const std::string &filename,
                           double slabThickness,
                           double slabWidth,
                           int numBinsX,
                           int numBinsY,
                           const std::vector<double> &energyDeposit2D)
{
    if (numBinsX <= 0 || numBinsY <= 0)
    {
        std::cerr << "Error: invalid 2D grid dimensions for '" << filename << "'\n";
        return false;
    }

    const std::size_t expectedSize =
        static_cast<std::size_t>(numBinsX) * static_cast<std::size_t>(numBinsY);
    if (energyDeposit2D.size() != expectedSize)
    {
        std::cerr << "Error: 2D energy deposit vector size mismatch in '" << filename << "'\n";
        return false;
    }

    std::ofstream outFile(filename);
    if (!outFile.is_open())
    {
        std::cerr << "Error: could not open 2D output file '" << filename << "'\n";
        return false;
    }

    outFile << "ix,iy,x_min_cm,x_max_cm,y_min_cm,y_max_cm,energy_mev\n";

    const double dx = slabThickness / static_cast<double>(numBinsX);
    const double dy = slabWidth / static_cast<double>(numBinsY);

    for (int iy = 0; iy < numBinsY; ++iy)
    {
        const double yMin = iy * dy;
        const double yMax = (iy + 1) * dy;

        for (int ix = 0; ix < numBinsX; ++ix)
        {
            const double xMin = ix * dx;
            const double xMax = (ix + 1) * dx;
            const std::size_t idx =
                static_cast<std::size_t>(iy) * static_cast<std::size_t>(numBinsX) +
                static_cast<std::size_t>(ix);

            outFile << ix << ","
                    << iy << ","
                    << xMin << ","
                    << xMax << ","
                    << yMin << ","
                    << yMax << ","
                    << energyDeposit2D[idx] << "\n";
        }
    }

    return true;
}

bool loadEndfMf3Table(const std::string &filename,
                      int targetMt,
                      std::vector<CrossSectionPoint> &outPoints)
{
    ReactionChannelMap channels;
    if (!loadEndfMf3Channels(filename, {targetMt}, channels))
    {
        return false;
    }
    outPoints = channels[targetMt];
    return !outPoints.empty();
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
            const int nr = asInt(floats, 4, 0);
            const int np = asInt(floats, 5, 0);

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

bool loadEndfMf4Channels(const std::string &filename,
                         const std::vector<int> &targetMts,
                         Mf4ChannelMap &outMf4)
{
    outMf4.clear();
    if (targetMts.empty())
    {
        return false;
    }

    std::ifstream inFile(filename);
    if (!inFile.is_open())
    {
        std::cerr << "Error: could not open ENDF file '" << filename << "'\n";
        return false;
    }

    std::set<int> requested(targetMts.begin(), targetMts.end());
    std::string line;
    bool hasLine = false;
    std::vector<double> carry;
    std::vector<double> rec;
    std::vector<std::pair<double, double>> dummyPairs;

    while (true)
    {
        if (!hasLine)
        {
            if (!std::getline(inFile, line))
            {
                break;
            }
            if (!line.empty() && line.back() == '\r')
            {
                line.pop_back();
            }
            hasLine = true;
        }

        int mf = 0;
        int mt = 0;
        if (!extractMfMt(line, mf, mt) || mf != 4 || requested.find(mt) == requested.end())
        {
            hasLine = false;
            continue;
        }

        std::vector<double> headFloats = extractLineFloats(line);
        hasLine = false;
        carry.clear();

        Mf4AngularData data;
        data.lct = asInt(headFloats, 3, 1);

        if (!nextRecordInSection(inFile, 4, mt, carry, rec, line, hasLine))
        {
            continue;
        }
        data.ltt = asInt(rec, 3, 1);
        const int outerNr = asInt(rec, 4, 0);
        const int ne = asInt(rec, 5, 0);

        readPairsFromStream(inFile, 4, mt, outerNr, carry, dummyPairs, line, hasLine);

        if (data.ltt == 0)
        {
            Mf4EnergyDistribution iso;
            iso.incidentEnergyEv = 1.0e-5;
            iso.lt = 0;
            data.distributions.push_back(std::move(iso));
            outMf4[mt] = std::move(data);
            continue;
        }

        for (int eIdx = 0; eIdx < ne; ++eIdx)
        {
            if (!nextRecordInSection(inFile, 4, mt, carry, rec, line, hasLine))
            {
                break;
            }

            Mf4EnergyDistribution dist;
            dist.incidentEnergyEv = asDouble(rec, 1, 0.0);
            dist.lt = asInt(rec, 2, 0);
            const int nr = asInt(rec, 4, 0);
            const int n6 = asInt(rec, 5, 0);

            readPairsFromStream(inFile, 4, mt, nr, carry, dummyPairs, line, hasLine);

            const bool useLegendre = (data.ltt == 1) || (data.ltt == 3 && dist.lt != 0);
            if (useLegendre)
            {
                const int nl = (asInt(rec, 3, 0) > 0) ? asInt(rec, 3, 0) : n6;
                readFloatsFromStream(inFile, 4, mt, nl, carry, dist.legendreCoeffs, line, hasLine);
            }
            else
            {
                readPairsFromStream(inFile, 4, mt, n6, carry, dist.tabulatedPdf, line, hasLine);
            }

            if (dist.incidentEnergyEv >= 0.0 &&
                (!dist.legendreCoeffs.empty() || !dist.tabulatedPdf.empty()))
            {
                data.distributions.push_back(std::move(dist));
            }
        }

        if (!data.distributions.empty())
        {
            outMf4[mt] = std::move(data);
        }
    }

    return true;
}

bool loadEndfMf6Channels(const std::string &filename,
                         const std::vector<int> &targetMts,
                         Mf6ChannelMap &outMf6)
{
    outMf6.clear();
    if (targetMts.empty())
    {
        return false;
    }

    std::ifstream inFile(filename);
    if (!inFile.is_open())
    {
        std::cerr << "Error: could not open ENDF file '" << filename << "'\n";
        return false;
    }

    std::set<int> requested(targetMts.begin(), targetMts.end());
    std::string line;
    bool hasLine = false;
    std::vector<double> carry;
    std::vector<double> rec;
    std::vector<std::pair<double, double>> dummyPairs;

    while (true)
    {
        if (!hasLine)
        {
            if (!std::getline(inFile, line))
            {
                break;
            }
            if (!line.empty() && line.back() == '\r')
            {
                line.pop_back();
            }
            hasLine = true;
        }

        int mf = 0;
        int mt = 0;
        if (!extractMfMt(line, mf, mt) || mf != 6 || requested.find(mt) == requested.end())
        {
            hasLine = false;
            continue;
        }

        std::vector<double> headFloats = extractLineFloats(line);
        hasLine = false;
        carry.clear();

        Mf6ChannelData chanData;
        chanData.lct = asInt(headFloats, 3, 1);
        const int nk = asInt(headFloats, 4, 0);

        for (int k = 0; k < nk; ++k)
        {
            if (!nextRecordInSection(inFile, 6, mt, carry, rec, line, hasLine))
            {
                break;
            }

            Mf6ProductSubsection prod;
            prod.zap = asInt(rec, 0, 0);
            prod.awp = asDouble(rec, 1, 0.0);
            prod.lip = asInt(rec, 2, 0);
            prod.law = asInt(rec, 3, 1);
            const int subNr = asInt(rec, 4, 0);
            const int subNp = asInt(rec, 5, 0);

            readPairsFromStream(inFile, 6, mt, subNr, carry, dummyPairs, line, hasLine);
            std::vector<std::pair<double, double>> multPairs;
            readPairsFromStream(inFile, 6, mt, subNp, carry, multPairs, line, hasLine);
            if (!multPairs.empty())
            {
                prod.multiplicity = multPairs.front().second;
            }

            if (prod.law == 2)
            {
                if (!nextRecordInSection(inFile, 6, mt, carry, rec, line, hasLine))
                {
                    break;
                }
                const int distNr = asInt(rec, 3, 0);
                const int ne = asInt(rec, 4, 0);
                readPairsFromStream(inFile, 6, mt, distNr, carry, dummyPairs, line, hasLine);

                for (int eIdx = 0; eIdx < ne; ++eIdx)
                {
                    if (!nextRecordInSection(inFile, 6, mt, carry, rec, line, hasLine))
                    {
                        break;
                    }
                    Mf6IncidentBlock block;
                    block.incidentEnergyEv = asDouble(rec, 1, 0.0);
                    const int nl = asInt(rec, 4, 0); // NW = NL for LAW=2
                    Mf6OutgoingEntry entry;
                    readFloatsFromStream(inFile, 6, mt, nl, carry, entry.legendreCoeffs, line, hasLine);
                    if (block.incidentEnergyEv >= 0.0 && !entry.legendreCoeffs.empty())
                    {
                        block.entries.push_back(std::move(entry));
                        prod.blocks.push_back(std::move(block));
                    }
                }
            }
            else if (prod.law == 1)
            {
                if (!nextRecordInSection(inFile, 6, mt, carry, rec, line, hasLine))
                {
                    break;
                }
                const int distNr = asInt(rec, 3, 0);
                const int ne = asInt(rec, 4, 0);
                readPairsFromStream(inFile, 6, mt, distNr, carry, dummyPairs, line, hasLine);

                for (int eIdx = 0; eIdx < ne; ++eIdx)
                {
                    if (!nextRecordInSection(inFile, 6, mt, carry, rec, line, hasLine))
                    {
                        break;
                    }
                    Mf6IncidentBlock block;
                    block.incidentEnergyEv = asDouble(rec, 1, 0.0);
                    const int na = asInt(rec, 3, 0);
                    const int nw = asInt(rec, 4, 0);
                    const int nep = asInt(rec, 5, 0);

                    std::vector<double> rawWords;
                    readFloatsFromStream(inFile, 6, mt, nw, carry, rawWords, line, hasLine);

                    const std::size_t stride = static_cast<std::size_t>(std::max(1, 1 + na));
                    const std::size_t count =
                        (nep > 0) ? std::min<std::size_t>(static_cast<std::size_t>(nep),
                                                          rawWords.size() / stride)
                                  : (rawWords.size() / stride);

                    for (std::size_t i = 0; i < count; ++i)
                    {
                        Mf6OutgoingEntry entry;
                        entry.outgoingEnergyEv = rawWords[i * stride];
                        for (std::size_t c = 1; c < stride && (i * stride + c) < rawWords.size(); ++c)
                        {
                            entry.legendreCoeffs.push_back(rawWords[i * stride + c]);
                        }
                        if (entry.outgoingEnergyEv >= 0.0)
                        {
                            block.entries.push_back(std::move(entry));
                        }
                    }

                    if (block.incidentEnergyEv >= 0.0 && !block.entries.empty())
                    {
                        prod.blocks.push_back(std::move(block));
                    }
                }
            }
            else
            {
                Mf6IncidentBlock block;
                block.incidentEnergyEv = 1.0e-5;
                Mf6OutgoingEntry entry;
                entry.outgoingEnergyEv = 0.0;
                block.entries.push_back(std::move(entry));
                prod.blocks.push_back(std::move(block));
            }

            if (!prod.blocks.empty())
            {
                chanData.products.push_back(std::move(prod));
            }
        }

        if (!chanData.products.empty())
        {
            outMf6[mt] = std::move(chanData);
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