#include "transport.hpp"
#include "io.hpp"
#include <algorithm>
#include <cmath>
#include <utility>

namespace
{
    constexpr double kPi = 3.14159265358979323846;
    constexpr double kMevToEv = 1.0e6;
    constexpr double kEvToMev = 1.0e-6;
    constexpr double kBarnsToCm2 = 1.0e-24;

    double rand01(std::mt19937_64 &rng)
    {
        std::uniform_real_distribution<double> d(0.0, 1.0);
        return d(rng);
    }

    double evalLegendre(int l, double mu)
    {
        if (l == 0)
        {
            return 1.0;
        }
        if (l == 1)
        {
            return mu;
        }
        double pPrev2 = 1.0;
        double pPrev1 = mu;
        for (int n = 2; n <= l; ++n)
        {
            const double pCurr =
                ((2.0 * n - 1.0) * mu * pPrev1 - (n - 1.0) * pPrev2) / static_cast<double>(n);
            pPrev2 = pPrev1;
            pPrev1 = pCurr;
        }
        return pPrev1;
    }

    double sampleFromLegendre(const std::vector<double> &coeffs, std::mt19937_64 &rng)
    {
        constexpr int kGridBins = 256;
        const double dMu = 2.0 / static_cast<double>(kGridBins);

        std::vector<double> cdf(kGridBins + 1, 0.0);
        double accum = 0.0;

        for (int i = 0; i < kGridBins; ++i)
        {
            const double muCenter = -1.0 + (static_cast<double>(i) + 0.5) * dMu;
            double pdf = 0.5;
            for (std::size_t idx = 0; idx < coeffs.size(); ++idx)
            {
                const int l = static_cast<int>(idx) + 1;
                pdf += 0.5 * (2.0 * l + 1.0) * coeffs[idx] * evalLegendre(l, muCenter);
            }
            if (pdf < 0.0)
            {
                pdf = 0.0;
            }
            accum += pdf * dMu;
            cdf[static_cast<std::size_t>(i + 1)] = accum;
        }

        if (accum <= 0.0 || !std::isfinite(accum))
        {
            return 2.0 * rand01(rng) - 1.0;
        }

        for (double &v : cdf)
        {
            v /= accum;
        }
        cdf.back() = 1.0;

        const double u = rand01(rng);
        const auto it = std::lower_bound(cdf.begin(), cdf.end(), u);
        if (it == cdf.begin())
        {
            return -1.0;
        }
        if (it == cdf.end())
        {
            return 1.0;
        }

        const std::size_t idx = static_cast<std::size_t>(std::distance(cdf.begin(), it)) - 1;
        const double c0 = cdf[idx];
        const double c1 = cdf[idx + 1];
        const double frac = (c1 > c0) ? ((u - c0) / (c1 - c0)) : 0.0;
        const double mu0 = -1.0 + static_cast<double>(idx) * dMu;
        return std::clamp(mu0 + frac * dMu, -1.0, 1.0);
    }

    double sampleFromTabulatedMu(const std::vector<std::pair<double, double>> &pdfTable,
                                 std::mt19937_64 &rng)
    {
        if (pdfTable.size() < 2)
        {
            return 2.0 * rand01(rng) - 1.0;
        }

        std::vector<double> cdf(pdfTable.size(), 0.0);
        double total = 0.0;
        for (std::size_t i = 1; i < pdfTable.size(); ++i)
        {
            const double mu0 = pdfTable[i - 1].first;
            const double mu1 = pdfTable[i].first;
            const double p0 = std::max(0.0, pdfTable[i - 1].second);
            const double p1 = std::max(0.0, pdfTable[i].second);
            if (mu1 > mu0)
            {
                total += 0.5 * (p0 + p1) * (mu1 - mu0);
            }
            cdf[i] = total;
        }

        if (total <= 0.0 || !std::isfinite(total))
        {
            return 2.0 * rand01(rng) - 1.0;
        }

        for (double &v : cdf)
        {
            v /= total;
        }
        cdf.back() = 1.0;

        const double u = rand01(rng);
        const auto it = std::lower_bound(cdf.begin(), cdf.end(), u);
        if (it == cdf.begin())
        {
            return std::clamp(pdfTable.front().first, -1.0, 1.0);
        }
        if (it == cdf.end())
        {
            return std::clamp(pdfTable.back().first, -1.0, 1.0);
        }

        const std::size_t idx = static_cast<std::size_t>(std::distance(cdf.begin(), it));
        const double c0 = cdf[idx - 1];
        const double c1 = cdf[idx];
        const double frac = (c1 > c0) ? ((u - c0) / (c1 - c0)) : 0.0;
        const double mu = pdfTable[idx - 1].first +
                          frac * (pdfTable[idx].first - pdfTable[idx - 1].first);
        return std::clamp(mu, -1.0, 1.0);
    }

    double sampleSingleMf4Entry(const Mf4AngularData &data,
                                const Mf4EnergyDistribution &entry,
                                std::mt19937_64 &rng)
    {
        const bool preferLegendre =
            (data.ltt == 1 && !entry.legendreCoeffs.empty()) ||
            (data.ltt == 3 && entry.lt != 0 && !entry.legendreCoeffs.empty()) ||
            (entry.tabulatedPdf.empty() && !entry.legendreCoeffs.empty());

        if (preferLegendre)
        {
            return sampleFromLegendre(entry.legendreCoeffs, rng);
        }
        if (!entry.tabulatedPdf.empty())
        {
            return sampleFromTabulatedMu(entry.tabulatedPdf, rng);
        }
        return 2.0 * rand01(rng) - 1.0;
    }

    double sampleMf4Mu(const Mf4AngularData &data, double energyEv, std::mt19937_64 &rng)
    {
        const auto &dists = data.distributions;
        if (dists.empty())
        {
            return 2.0 * rand01(rng) - 1.0;
        }

        if (energyEv <= dists.front().incidentEnergyEv)
        {
            return sampleSingleMf4Entry(data, dists.front(), rng);
        }
        if (energyEv >= dists.back().incidentEnergyEv)
        {
            return sampleSingleMf4Entry(data, dists.back(), rng);
        }

        const auto it = std::lower_bound(
            dists.begin(),
            dists.end(),
            energyEv,
            [](const Mf4EnergyDistribution &d, double e)
            {
                return d.incidentEnergyEv < e;
            });

        if (it == dists.begin())
        {
            return sampleSingleMf4Entry(data, dists.front(), rng);
        }
        if (it == dists.end())
        {
            return sampleSingleMf4Entry(data, dists.back(), rng);
        }

        const std::size_t hiIdx = static_cast<std::size_t>(std::distance(dists.begin(), it));
        const std::size_t loIdx = hiIdx - 1;
        const double eLo = dists[loIdx].incidentEnergyEv;
        const double eHi = dists[hiIdx].incidentEnergyEv;
        const double wHi = (eHi > eLo) ? std::clamp((energyEv - eLo) / (eHi - eLo), 0.0, 1.0) : 0.0;

        const std::size_t chosenIdx = (rand01(rng) < wHi) ? hiIdx : loIdx;
        return sampleSingleMf4Entry(data, dists[chosenIdx], rng);
    }

    int projectDirection1D(int currentDir, double muLocal, std::mt19937_64 &rng)
    {
        const double clampedMu = std::clamp(muLocal, -1.0, 1.0);
        const double sinTheta = std::sqrt(std::max(0.0, 1.0 - clampedMu * clampedMu));
        const double phi = 2.0 * kPi * rand01(rng);
        const double muSlab = clampedMu * static_cast<double>(currentDir) +
                              sinTheta * std::cos(phi);
        return (muSlab >= 0.0) ? 1 : -1;
    }

    void rotateDirection2D(double &ux, double &uy, double muLocal, std::mt19937_64 &rng)
    {
        double curNorm = std::hypot(ux, uy);
        if (curNorm <= 0.0 || !std::isfinite(curNorm))
        {
            ux = 1.0;
            uy = 0.0;
            curNorm = 1.0;
        }
        const double dirX = ux / curNorm;
        const double dirY = uy / curNorm;

        const double clampedMu = std::clamp(muLocal, -1.0, 1.0);
        const double sinTheta = std::sqrt(std::max(0.0, 1.0 - clampedMu * clampedMu));
        const double phi = 2.0 * kPi * rand01(rng);
        const double cosPhi = std::cos(phi);

        const double newUx = clampedMu * dirX - sinTheta * cosPhi * dirY;
        const double newUy = clampedMu * dirY + sinTheta * cosPhi * dirX;

        const double outNorm = std::hypot(newUx, newUy);
        if (outNorm > 0.0 && std::isfinite(outNorm))
        {
            ux = newUx / outNorm;
            uy = newUy / outNorm;
        }
        else
        {
            ux = dirX;
            uy = dirY;
        }
    }

    void rotateDirection3D(double &ux, double &uy, double &uz, double muLocal, std::mt19937_64 &rng)
    {
        double curNorm = std::sqrt(ux * ux + uy * uy + uz * uz);
        if (curNorm <= 0.0 || !std::isfinite(curNorm))
        {
            ux = 1.0;
            uy = 0.0;
            uz = 0.0;
            curNorm = 1.0;
        }
        const double dx = ux / curNorm;
        const double dy = uy / curNorm;
        const double dz = uz / curNorm;

        double rx = 0.0;
        double ry = 0.0;
        double rz = 1.0;
        if (std::abs(dz) > 0.9)
        {
            rx = 1.0;
            ry = 0.0;
            rz = 0.0;
        }

        double e1x = dy * rz - dz * ry;
        double e1y = dz * rx - dx * rz;
        double e1z = dx * ry - dy * rx;
        const double e1Norm = std::sqrt(e1x * e1x + e1y * e1y + e1z * e1z);
        if (e1Norm > 0.0)
        {
            e1x /= e1Norm;
            e1y /= e1Norm;
            e1z /= e1Norm;
        }

        const double e2x = dy * e1z - dz * e1y;
        const double e2y = dz * e1x - dx * e1z;
        const double e2z = dx * e1y - dy * e1x;

        const double clampedMu = std::clamp(muLocal, -1.0, 1.0);
        const double sinTheta = std::sqrt(std::max(0.0, 1.0 - clampedMu * clampedMu));
        const double phi = 2.0 * kPi * rand01(rng);
        const double cosPhi = std::cos(phi);
        const double sinPhi = std::sin(phi);

        const double newUx = clampedMu * dx + sinTheta * (cosPhi * e1x + sinPhi * e2x);
        const double newUy = clampedMu * dy + sinTheta * (cosPhi * e1y + sinPhi * e2y);
        const double newUz = clampedMu * dz + sinTheta * (cosPhi * e1z + sinPhi * e2z);

        const double outNorm = std::sqrt(newUx * newUx + newUy * newUy + newUz * newUz);
        if (outNorm > 0.0 && std::isfinite(outNorm))
        {
            ux = newUx / outNorm;
            uy = newUy / outNorm;
            uz = newUz / outNorm;
        }
        else
        {
            ux = dx;
            uy = dy;
            uz = dz;
        }
    }

    double sampleMf6OutgoingEnergyMev(const Mf6ChannelData &mf6Data,
                                      double incidentEnergyMev,
                                      double &outMu,
                                      std::mt19937_64 &rng)
    {
        outMu = 2.0 * rand01(rng) - 1.0;
        const double incEv = incidentEnergyMev * kMevToEv;

        for (const auto &prod : mf6Data.products)
        {
            if (prod.blocks.empty())
            {
                continue;
            }

            const Mf6IncidentBlock *chosenBlock = &prod.blocks.front();
            for (const auto &blk : prod.blocks)
            {
                if (blk.incidentEnergyEv <= incEv)
                {
                    chosenBlock = &blk;
                }
                else
                {
                    break;
                }
            }

            if (chosenBlock->entries.empty())
            {
                continue;
            }

            if (prod.law == 2)
            {
                const auto &coeffs = chosenBlock->entries.front().legendreCoeffs;
                if (!coeffs.empty())
                {
                    outMu = sampleFromLegendre(coeffs, rng);
                }
                const double eOutEv = std::max(0.0, chosenBlock->entries.front().outgoingEnergyEv);
                if (eOutEv > 0.0)
                {
                    return std::min(incidentEnergyMev, eOutEv * kEvToMev);
                }
            }
            else
            {
                std::vector<double> weights(chosenBlock->entries.size(), 1.0);
                double sumW = 0.0;
                for (std::size_t i = 0; i < chosenBlock->entries.size(); ++i)
                {
                    const auto &c = chosenBlock->entries[i].legendreCoeffs;
                    const double w = (!c.empty() && c[0] > 0.0) ? c[0] : 1.0;
                    weights[i] = w;
                    sumW += w;
                }

                std::size_t pick = 0;
                if (sumW > 0.0)
                {
                    double r = rand01(rng) * sumW;
                    for (std::size_t i = 0; i < weights.size(); ++i)
                    {
                        r -= weights[i];
                        if (r <= 0.0)
                        {
                            pick = i;
                            break;
                        }
                    }
                }

                const auto &chosenEntry = chosenBlock->entries[pick];
                if (chosenEntry.legendreCoeffs.size() > 1)
                {
                    std::vector<double> angCoeffs(chosenEntry.legendreCoeffs.begin() + 1,
                                                  chosenEntry.legendreCoeffs.end());
                    outMu = sampleFromLegendre(angCoeffs, rng);
                }

                if (chosenEntry.outgoingEnergyEv > 0.0)
                {
                    return std::min(incidentEnergyMev, chosenEntry.outgoingEnergyEv * kEvToMev);
                }
            }
        }

        const double u = std::clamp(rand01(rng), 1.0e-6, 1.0);
        return std::max(0.0, incidentEnergyMev * (-0.5 * std::log(u)));
    }

    double estimateInelasticExcitationMev(int mt, double targetMassA)
    {
        if (mt == 51)
        {
            return (targetMassA < 20.0) ? 4.4389 : 0.8468;
        }
        return 0.0;
    }

    void twoBodyFromCm(double eLabInMev,
                       double ePrimeCmMev,
                       double massA,
                       double muCm,
                       double &outELabMev,
                       double &outMuLab)
    {
        const double safeEIn = std::max(0.0, eLabInMev);
        const double safeEPrimeCm = std::max(0.0, ePrimeCmMev);
        const double safeA = std::max(1.0, massA);
        const double clampedMuCm = std::clamp(muCm, -1.0, 1.0);

        const double invMassSum = 1.0 / (safeA + 1.0);

        const double vCm = std::sqrt(2.0 * safeEIn) * invMassSum;
        const double vOutCm = safeA * std::sqrt(2.0 * safeEPrimeCm) * invMassSum;

        const double vOutLabSq =
            std::max(0.0, vOutCm * vOutCm + vCm * vCm + 2.0 * vOutCm * vCm * clampedMuCm);
        outELabMev = 0.5 * vOutLabSq;

        const double vOutLab = std::sqrt(vOutLabSq);
        if (vOutLab > 1.0e-15)
        {
            outMuLab = std::clamp((vOutCm * clampedMuCm + vCm) / vOutLab, -1.0, 1.0);
        }
        else
        {
            outMuLab = clampedMuCm;
        }
    }
} // namespace

double sampleFreePath(double sigmaTotal, std::mt19937_64 &rng)
{
    double r = 1.0 - rand01(rng);
    return -std::log(r) / sigmaTotal;
}

CollisionType handleCollision(double sigmaAbs, double sigmaTotal, std::mt19937_64 &rng)
{
    double u = rand01(rng);

    if (u < sigmaAbs / sigmaTotal)
    {
        return CollisionType::Absorbed;
    }
    else
    {
        return CollisionType::Scattered;
    }
}

StepOutcome stepNeutron(double &position,
                        int &direction,
                        double slabThickness,
                        double sigmaAbs,
                        double sigmaTotal,
                        std::mt19937_64 &rng)
{
    double step = sampleFreePath(sigmaTotal, rng);
    position += direction * step;

    if (position < 0.0)
    {
        return StepOutcome::Reflected;
    }
    else if (position > slabThickness)
    {
        return StepOutcome::Transmitted;
    }
    else
    {
        if (handleCollision(sigmaAbs, sigmaTotal, rng) == CollisionType::Absorbed)
        {
            return StepOutcome::Absorbed;
        }
        else
        {
            direction *= -1;
            return StepOutcome::Scattered;
        }
    }
}

StepOutcome stepNeutron(double &position,
                        int &direction,
                        double &neutronEnergy,
                        double slabThickness,
                        const std::vector<CrossSectionPoint> &scatterCrossSections,
                        const std::vector<CrossSectionPoint> &captureCrossSections,
                        double numberDensityCm3,
                        std::mt19937_64 &rng,
                        double targetMassA)
{
    const double energyEv = neutronEnergy * kMevToEv;
    const double sigmaScatterBarns = interpolateSigmaBarns(scatterCrossSections, energyEv);
    const double sigmaCaptureBarns = interpolateSigmaBarns(captureCrossSections, energyEv);

    const double sigmaScatter = numberDensityCm3 * (sigmaScatterBarns * kBarnsToCm2);
    const double sigmaAbs = numberDensityCm3 * (sigmaCaptureBarns * kBarnsToCm2);
    const double sigmaTotal = sigmaScatter + sigmaAbs;

    if (sigmaTotal <= 0.0)
    {
        position += direction * (slabThickness + 1.0);
        return (direction > 0) ? StepOutcome::Transmitted : StepOutcome::Reflected;
    }

    double step = sampleFreePath(sigmaTotal, rng);
    position += direction * step;

    if (position < 0.0)
    {
        return StepOutcome::Reflected;
    }
    else if (position > slabThickness)
    {
        return StepOutcome::Transmitted;
    }
    else
    {
        if (handleCollision(sigmaAbs, sigmaTotal, rng) == CollisionType::Absorbed)
        {
            return StepOutcome::Absorbed;
        }
        else
        {
            const double safeMassA = (targetMassA > 0.0) ? targetMassA : 3.016;
            const double ratio = (safeMassA - 1.0) / (safeMassA + 1.0);
            const double alpha = ratio * ratio;
            const double xi = rand01(rng);
            neutronEnergy *= (alpha + xi * (1.0 - alpha));
            direction *= -1;
            return StepOutcome::Scattered;
        }
    }
}

StepOutcome stepNeutron2D(double &x,
                          double &y,
                          double &ux,
                          double &uy,
                          double slabThickness,
                          double slabWidth,
                          double sigmaAbs,
                          double sigmaTotal,
                          std::mt19937_64 &rng)
{
    if (sigmaTotal <= 0.0 || !std::isfinite(sigmaTotal))
    {
        x += ux * (slabThickness + slabWidth + 1.0);
        y += uy * (slabThickness + slabWidth + 1.0);
        if (x < 0.0)
        {
            return StepOutcome::Reflected;
        }
        if (x > slabThickness)
        {
            return StepOutcome::Transmitted;
        }
        return StepOutcome::Leaked;
    }

    const double step = sampleFreePath(sigmaTotal, rng);
    x += ux * step;
    y += uy * step;

    if (x < 0.0)
    {
        return StepOutcome::Reflected;
    }
    if (x > slabThickness)
    {
        return StepOutcome::Transmitted;
    }
    if (y < 0.0 || y > slabWidth)
    {
        return StepOutcome::Leaked;
    }

    if (handleCollision(sigmaAbs, sigmaTotal, rng) == CollisionType::Absorbed)
    {
        return StepOutcome::Absorbed;
    }

    const double mu = 2.0 * rand01(rng) - 1.0;
    rotateDirection2D(ux, uy, mu, rng);
    return StepOutcome::Scattered;
}

StepOutcome stepNeutron3D(double &x,
                          double &y,
                          double &z,
                          double &ux,
                          double &uy,
                          double &uz,
                          double slabThickness,
                          double slabWidth,
                          double slabDepth,
                          double sigmaAbs,
                          double sigmaTotal,
                          std::mt19937_64 &rng)
{
    if (sigmaTotal <= 0.0 || !std::isfinite(sigmaTotal))
    {
        const double span = slabThickness + slabWidth + slabDepth + 1.0;
        x += ux * span;
        y += uy * span;
        z += uz * span;
        if (x < 0.0)
        {
            return StepOutcome::Reflected;
        }
        if (x > slabThickness)
        {
            return StepOutcome::Transmitted;
        }
        return StepOutcome::Leaked;
    }

    const double step = sampleFreePath(sigmaTotal, rng);
    x += ux * step;
    y += uy * step;
    z += uz * step;

    if (x < 0.0)
    {
        return StepOutcome::Reflected;
    }
    if (x > slabThickness)
    {
        return StepOutcome::Transmitted;
    }
    if (y < 0.0 || y > slabWidth || z < 0.0 || z > slabDepth)
    {
        return StepOutcome::Leaked;
    }

    if (handleCollision(sigmaAbs, sigmaTotal, rng) == CollisionType::Absorbed)
    {
        return StepOutcome::Absorbed;
    }

    const double mu = 2.0 * rand01(rng) - 1.0;
    rotateDirection3D(ux, uy, uz, mu, rng);
    return StepOutcome::Scattered;
}

MultiChannelStepResult stepNeutronMultiChannel(const NeutronState &state,
                                               double slabThickness,
                                               const ReactionChannelMap &mf3Channels,
                                               const Mf4ChannelMap &mf4Channels,
                                               const Mf6ChannelMap &mf6Channels,
                                               double numberDensityCm3,
                                               double targetMassA,
                                               int captureMt,
                                               int n2nMt,
                                               bool useMf4Angles,
                                               bool useMf6Distributions,
                                               std::mt19937_64 &rng)
{
    MultiChannelStepResult result;
    result.primary = state;

    const double energyEv = state.energyMeV * kMevToEv;
    const double safeMassA = (targetMassA > 0.0) ? targetMassA : 12.0;

    std::vector<std::pair<int, double>> channelSigmas;
    channelSigmas.reserve(mf3Channels.size());
    double totalSigma = 0.0;

    for (const auto &kv : mf3Channels)
    {
        const int mt = kv.first;
        const CrossSectionTable &table = kv.second;
        if (table.empty())
        {
            continue;
        }

        if (mt != 1 && mt != 2 && energyEv < table.front().energyEv)
        {
            continue;
        }

        const double sigmaBarns = interpolateSigmaBarns(table, energyEv);
        const double sigmaCmInv = numberDensityCm3 * (sigmaBarns * kBarnsToCm2);
        if (sigmaCmInv > 0.0)
        {
            channelSigmas.emplace_back(mt, sigmaCmInv);
            totalSigma += sigmaCmInv;
        }
    }

    if (totalSigma <= 0.0)
    {
        result.primary.position += state.direction * (slabThickness + 1.0);
        result.outcome = (state.direction > 0) ? StepOutcome::Transmitted : StepOutcome::Reflected;
        return result;
    }

    const double step = sampleFreePath(totalSigma, rng);
    result.primary.position += state.direction * step;

    if (result.primary.position < 0.0)
    {
        result.outcome = StepOutcome::Reflected;
        return result;
    }
    if (result.primary.position > slabThickness)
    {
        result.outcome = StepOutcome::Transmitted;
        return result;
    }

    double draw = rand01(rng) * totalSigma;
    int chosenMt = channelSigmas.front().first;
    for (const auto &ch : channelSigmas)
    {
        draw -= ch.second;
        if (draw <= 0.0)
        {
            chosenMt = ch.first;
            break;
        }
    }

    if (chosenMt == captureMt || chosenMt == 103 || chosenMt == 104 || chosenMt == 107)
    {
        result.outcome = StepOutcome::Absorbed;
        return result;
    }

    double muSampled = 2.0 * rand01(rng) - 1.0;
    bool hasMf4Mu = false;
    if (useMf4Angles)
    {
        const auto mf4It = mf4Channels.find(chosenMt);
        if (mf4It != mf4Channels.end() && !mf4It->second.distributions.empty())
        {
            muSampled = sampleMf4Mu(mf4It->second, energyEv, rng);
            hasMf4Mu = true;
        }
    }

    if (useMf6Distributions)
    {
        const auto mf6It = mf6Channels.find(chosenMt);
        if (mf6It != mf6Channels.end() && !mf6It->second.products.empty())
        {
            double mf6Mu = muSampled;
            const double outEnergyMev =
                sampleMf6OutgoingEnergyMev(mf6It->second, state.energyMeV, mf6Mu, rng);
            result.primary.energyMeV = std::max(0.0, outEnergyMev);
            result.primary.direction = projectDirection1D(state.direction, mf6Mu, rng);

            if (chosenMt == n2nMt)
            {
                double secMu = 2.0 * rand01(rng) - 1.0;
                const double secEnergyMev =
                    sampleMf6OutgoingEnergyMev(mf6It->second, state.energyMeV, secMu, rng);
                NeutronState sec{
                    result.primary.position,
                    projectDirection1D(state.direction, secMu, rng),
                    std::max(0.0, secEnergyMev)};
                result.spawnedSecondaries.push_back(sec);
            }

            result.outcome = StepOutcome::Scattered;
            return result;
        }
    }

    if (chosenMt == 5)
    {
        result.outcome = StepOutcome::Absorbed;
        return result;
    }

    const double exMev = (chosenMt == 2) ? 0.0 : estimateInelasticExcitationMev(chosenMt, safeMassA);
    const double eCmInMev = (state.energyMeV * safeMassA) / (safeMassA + 1.0);
    const double ePrimeCmMev = eCmInMev - exMev;

    if (ePrimeCmMev <= 0.0)
    {
        const double muCmEl = hasMf4Mu ? muSampled : (2.0 * rand01(rng) - 1.0);
        double eLabEl = 0.0;
        double muLabEl = 1.0;
        twoBodyFromCm(state.energyMeV, eCmInMev, safeMassA, muCmEl, eLabEl, muLabEl);
        result.primary.energyMeV = std::clamp(eLabEl, 0.0, state.energyMeV);
        result.primary.direction = projectDirection1D(state.direction, muLabEl, rng);
        result.outcome = StepOutcome::Scattered;
        return result;
    }

    const int lct = (useMf4Angles && mf4Channels.count(chosenMt)) ? mf4Channels.at(chosenMt).lct : 2;
    double muLab = muSampled;

    if (lct == 2 || !hasMf4Mu)
    {
        double eLabOut = 0.0;
        twoBodyFromCm(state.energyMeV, ePrimeCmMev, safeMassA, muSampled, eLabOut, muLab);
        result.primary.energyMeV = std::clamp(eLabOut, 0.0, std::max(0.0, state.energyMeV - exMev));
    }
    else
    {
        const double clampedMu = std::clamp(muLab, -1.0, 1.0);
        const double disc = std::max(0.0, clampedMu * clampedMu + safeMassA * safeMassA - 1.0);
        const double ratio = (clampedMu + std::sqrt(disc)) / (safeMassA + 1.0);
        const double eElasticLab = state.energyMeV * ratio * ratio;
        result.primary.energyMeV =
            std::clamp(eElasticLab - exMev, 0.0, std::max(0.0, state.energyMeV - exMev));
    }

    result.primary.direction = projectDirection1D(state.direction, muLab, rng);

    if (chosenMt == n2nMt)
    {
        const double halfEnergy = 0.5 * result.primary.energyMeV;
        result.primary.energyMeV = halfEnergy;
        NeutronState sec{
            result.primary.position,
            projectDirection1D(state.direction, -muLab, rng),
            halfEnergy};
        result.spawnedSecondaries.push_back(sec);
    }

    result.outcome = StepOutcome::Scattered;
    return result;
}

MultiChannelStepResult2D stepNeutronMultiChannel2D(const NeutronState2D &state,
                                                   double slabThickness,
                                                   double slabWidth,
                                                   const ReactionChannelMap &mf3Channels,
                                                   const Mf4ChannelMap &mf4Channels,
                                                   const Mf6ChannelMap &mf6Channels,
                                                   double numberDensityCm3,
                                                   double targetMassA,
                                                   int captureMt,
                                                   int n2nMt,
                                                   bool useMf4Angles,
                                                   bool useMf6Distributions,
                                                   std::mt19937_64 &rng)
{
    MultiChannelStepResult2D result;
    result.primary = state;

    const double energyEv = state.energyMeV * kMevToEv;
    const double safeMassA = (targetMassA > 0.0) ? targetMassA : 12.0;

    std::vector<std::pair<int, double>> channelSigmas;
    channelSigmas.reserve(mf3Channels.size());
    double totalSigma = 0.0;

    for (const auto &kv : mf3Channels)
    {
        const int mt = kv.first;
        const CrossSectionTable &table = kv.second;
        if (table.empty())
        {
            continue;
        }

        if (mt != 1 && mt != 2 && energyEv < table.front().energyEv)
        {
            continue;
        }

        const double sigmaBarns = interpolateSigmaBarns(table, energyEv);
        const double sigmaCmInv = numberDensityCm3 * (sigmaBarns * kBarnsToCm2);
        if (sigmaCmInv > 0.0)
        {
            channelSigmas.emplace_back(mt, sigmaCmInv);
            totalSigma += sigmaCmInv;
        }
    }

    if (totalSigma <= 0.0 || !std::isfinite(totalSigma))
    {
        const double span = slabThickness + slabWidth + 1.0;
        result.primary.x += state.ux * span;
        result.primary.y += state.uy * span;
        if (result.primary.x < 0.0)
        {
            result.outcome = StepOutcome::Reflected;
        }
        else if (result.primary.x > slabThickness)
        {
            result.outcome = StepOutcome::Transmitted;
        }
        else
        {
            result.outcome = StepOutcome::Leaked;
        }
        return result;
    }

    const double step = sampleFreePath(totalSigma, rng);
    result.primary.x += state.ux * step;
    result.primary.y += state.uy * step;

    if (result.primary.x < 0.0)
    {
        result.outcome = StepOutcome::Reflected;
        return result;
    }
    if (result.primary.x > slabThickness)
    {
        result.outcome = StepOutcome::Transmitted;
        return result;
    }
    if (result.primary.y < 0.0 || result.primary.y > slabWidth)
    {
        result.outcome = StepOutcome::Leaked;
        return result;
    }

    double draw = rand01(rng) * totalSigma;
    int chosenMt = channelSigmas.front().first;
    for (const auto &ch : channelSigmas)
    {
        draw -= ch.second;
        if (draw <= 0.0)
        {
            chosenMt = ch.first;
            break;
        }
    }

    if (chosenMt == captureMt || chosenMt == 103 || chosenMt == 104 || chosenMt == 107)
    {
        result.outcome = StepOutcome::Absorbed;
        return result;
    }

    double muSampled = 2.0 * rand01(rng) - 1.0;
    bool hasMf4Mu = false;
    if (useMf4Angles)
    {
        const auto mf4It = mf4Channels.find(chosenMt);
        if (mf4It != mf4Channels.end() && !mf4It->second.distributions.empty())
        {
            muSampled = sampleMf4Mu(mf4It->second, energyEv, rng);
            hasMf4Mu = true;
        }
    }

    if (useMf6Distributions)
    {
        const auto mf6It = mf6Channels.find(chosenMt);
        if (mf6It != mf6Channels.end() && !mf6It->second.products.empty())
        {
            double mf6Mu = muSampled;
            const double outEnergyMev =
                sampleMf6OutgoingEnergyMev(mf6It->second, state.energyMeV, mf6Mu, rng);
            result.primary.energyMeV = std::max(0.0, outEnergyMev);
            rotateDirection2D(result.primary.ux, result.primary.uy, mf6Mu, rng);

            if (chosenMt == n2nMt)
            {
                double secMu = 2.0 * rand01(rng) - 1.0;
                const double secEnergyMev =
                    sampleMf6OutgoingEnergyMev(mf6It->second, state.energyMeV, secMu, rng);
                double secUx = state.ux;
                double secUy = state.uy;
                rotateDirection2D(secUx, secUy, secMu, rng);
                NeutronState2D sec{
                    result.primary.x,
                    result.primary.y,
                    secUx,
                    secUy,
                    std::max(0.0, secEnergyMev)};
                result.spawnedSecondaries.push_back(sec);
            }

            result.outcome = StepOutcome::Scattered;
            return result;
        }
    }

    if (chosenMt == 5)
    {
        result.outcome = StepOutcome::Absorbed;
        return result;
    }

    const double exMev = (chosenMt == 2) ? 0.0 : estimateInelasticExcitationMev(chosenMt, safeMassA);
    const double eCmInMev = (state.energyMeV * safeMassA) / (safeMassA + 1.0);
    const double ePrimeCmMev = eCmInMev - exMev;

    if (ePrimeCmMev <= 0.0)
    {
        const double muCmEl = hasMf4Mu ? muSampled : (2.0 * rand01(rng) - 1.0);
        double eLabEl = 0.0;
        double muLabEl = 1.0;
        twoBodyFromCm(state.energyMeV, eCmInMev, safeMassA, muCmEl, eLabEl, muLabEl);
        result.primary.energyMeV = std::clamp(eLabEl, 0.0, state.energyMeV);
        rotateDirection2D(result.primary.ux, result.primary.uy, muLabEl, rng);
        result.outcome = StepOutcome::Scattered;
        return result;
    }

    const int lct = (useMf4Angles && mf4Channels.count(chosenMt)) ? mf4Channels.at(chosenMt).lct : 2;
    double muLab = muSampled;

    if (lct == 2 || !hasMf4Mu)
    {
        double eLabOut = 0.0;
        twoBodyFromCm(state.energyMeV, ePrimeCmMev, safeMassA, muSampled, eLabOut, muLab);
        result.primary.energyMeV = std::clamp(eLabOut, 0.0, std::max(0.0, state.energyMeV - exMev));
    }
    else
    {
        const double clampedMu = std::clamp(muLab, -1.0, 1.0);
        const double disc = std::max(0.0, clampedMu * clampedMu + safeMassA * safeMassA - 1.0);
        const double ratio = (clampedMu + std::sqrt(disc)) / (safeMassA + 1.0);
        const double eElasticLab = state.energyMeV * ratio * ratio;
        result.primary.energyMeV =
            std::clamp(eElasticLab - exMev, 0.0, std::max(0.0, state.energyMeV - exMev));
    }

    rotateDirection2D(result.primary.ux, result.primary.uy, muLab, rng);

    if (chosenMt == n2nMt)
    {
        const double halfEnergy = 0.5 * result.primary.energyMeV;
        result.primary.energyMeV = halfEnergy;
        double secUx = state.ux;
        double secUy = state.uy;
        rotateDirection2D(secUx, secUy, -muLab, rng);
        NeutronState2D sec{
            result.primary.x,
            result.primary.y,
            secUx,
            secUy,
            halfEnergy};
        result.spawnedSecondaries.push_back(sec);
    }

    result.outcome = StepOutcome::Scattered;
    return result;
}

MultiChannelStepResult3D stepNeutronMultiChannel3D(const NeutronState3D &state,
                                                   double slabThickness,
                                                   double slabWidth,
                                                   double slabDepth,
                                                   const ReactionChannelMap &mf3Channels,
                                                   const Mf4ChannelMap &mf4Channels,
                                                   const Mf6ChannelMap &mf6Channels,
                                                   double numberDensityCm3,
                                                   double targetMassA,
                                                   int captureMt,
                                                   int n2nMt,
                                                   bool useMf4Angles,
                                                   bool useMf6Distributions,
                                                   std::mt19937_64 &rng)
{
    MultiChannelStepResult3D result;
    result.primary = state;

    const double energyEv = state.energyMeV * kMevToEv;
    const double safeMassA = (targetMassA > 0.0) ? targetMassA : 12.0;

    std::vector<std::pair<int, double>> channelSigmas;
    channelSigmas.reserve(mf3Channels.size());
    double totalSigma = 0.0;

    for (const auto &kv : mf3Channels)
    {
        const int mt = kv.first;
        const CrossSectionTable &table = kv.second;
        if (table.empty())
        {
            continue;
        }

        if (mt != 1 && mt != 2 && energyEv < table.front().energyEv)
        {
            continue;
        }

        const double sigmaBarns = interpolateSigmaBarns(table, energyEv);
        const double sigmaCmInv = numberDensityCm3 * (sigmaBarns * kBarnsToCm2);
        if (sigmaCmInv > 0.0)
        {
            channelSigmas.emplace_back(mt, sigmaCmInv);
            totalSigma += sigmaCmInv;
        }
    }

    if (totalSigma <= 0.0 || !std::isfinite(totalSigma))
    {
        const double span = slabThickness + slabWidth + slabDepth + 1.0;
        result.primary.x += state.ux * span;
        result.primary.y += state.uy * span;
        result.primary.z += state.uz * span;
        if (result.primary.x < 0.0)
        {
            result.outcome = StepOutcome::Reflected;
        }
        else if (result.primary.x > slabThickness)
        {
            result.outcome = StepOutcome::Transmitted;
        }
        else
        {
            result.outcome = StepOutcome::Leaked;
        }
        return result;
    }

    const double step = sampleFreePath(totalSigma, rng);
    result.primary.x += state.ux * step;
    result.primary.y += state.uy * step;
    result.primary.z += state.uz * step;

    if (result.primary.x < 0.0)
    {
        result.outcome = StepOutcome::Reflected;
        return result;
    }
    if (result.primary.x > slabThickness)
    {
        result.outcome = StepOutcome::Transmitted;
        return result;
    }
    if (result.primary.y < 0.0 || result.primary.y > slabWidth ||
        result.primary.z < 0.0 || result.primary.z > slabDepth)
    {
        result.outcome = StepOutcome::Leaked;
        return result;
    }

    double draw = rand01(rng) * totalSigma;
    int chosenMt = channelSigmas.front().first;
    for (const auto &ch : channelSigmas)
    {
        draw -= ch.second;
        if (draw <= 0.0)
        {
            chosenMt = ch.first;
            break;
        }
    }

    if (chosenMt == captureMt || chosenMt == 103 || chosenMt == 104 || chosenMt == 107)
    {
        result.outcome = StepOutcome::Absorbed;
        return result;
    }

    double muSampled = 2.0 * rand01(rng) - 1.0;
    bool hasMf4Mu = false;
    if (useMf4Angles)
    {
        const auto mf4It = mf4Channels.find(chosenMt);
        if (mf4It != mf4Channels.end() && !mf4It->second.distributions.empty())
        {
            muSampled = sampleMf4Mu(mf4It->second, energyEv, rng);
            hasMf4Mu = true;
        }
    }

    if (useMf6Distributions)
    {
        const auto mf6It = mf6Channels.find(chosenMt);
        if (mf6It != mf6Channels.end() && !mf6It->second.products.empty())
        {
            double mf6Mu = muSampled;
            const double outEnergyMev =
                sampleMf6OutgoingEnergyMev(mf6It->second, state.energyMeV, mf6Mu, rng);
            result.primary.energyMeV = std::max(0.0, outEnergyMev);
            rotateDirection3D(result.primary.ux, result.primary.uy, result.primary.uz, mf6Mu, rng);

            if (chosenMt == n2nMt)
            {
                double secMu = 2.0 * rand01(rng) - 1.0;
                const double secEnergyMev =
                    sampleMf6OutgoingEnergyMev(mf6It->second, state.energyMeV, secMu, rng);
                double secUx = state.ux;
                double secUy = state.uy;
                double secUz = state.uz;
                rotateDirection3D(secUx, secUy, secUz, secMu, rng);
                NeutronState3D sec{
                    result.primary.x,
                    result.primary.y,
                    result.primary.z,
                    secUx,
                    secUy,
                    secUz,
                    std::max(0.0, secEnergyMev)};
                result.spawnedSecondaries.push_back(sec);
            }

            result.outcome = StepOutcome::Scattered;
            return result;
        }
    }

    if (chosenMt == 5)
    {
        result.outcome = StepOutcome::Absorbed;
        return result;
    }

    const double exMev = (chosenMt == 2) ? 0.0 : estimateInelasticExcitationMev(chosenMt, safeMassA);
    const double eCmInMev = (state.energyMeV * safeMassA) / (safeMassA + 1.0);
    const double ePrimeCmMev = eCmInMev - exMev;

    if (ePrimeCmMev <= 0.0)
    {
        const double muCmEl = hasMf4Mu ? muSampled : (2.0 * rand01(rng) - 1.0);
        double eLabEl = 0.0;
        double muLabEl = 1.0;
        twoBodyFromCm(state.energyMeV, eCmInMev, safeMassA, muCmEl, eLabEl, muLabEl);
        result.primary.energyMeV = std::clamp(eLabEl, 0.0, state.energyMeV);
        rotateDirection3D(result.primary.ux, result.primary.uy, result.primary.uz, muLabEl, rng);
        result.outcome = StepOutcome::Scattered;
        return result;
    }

    const int lct = (useMf4Angles && mf4Channels.count(chosenMt)) ? mf4Channels.at(chosenMt).lct : 2;
    double muLab = muSampled;

    if (lct == 2 || !hasMf4Mu)
    {
        double eLabOut = 0.0;
        twoBodyFromCm(state.energyMeV, ePrimeCmMev, safeMassA, muSampled, eLabOut, muLab);
        result.primary.energyMeV = std::clamp(eLabOut, 0.0, std::max(0.0, state.energyMeV - exMev));
    }
    else
    {
        const double clampedMu = std::clamp(muLab, -1.0, 1.0);
        const double disc = std::max(0.0, clampedMu * clampedMu + safeMassA * safeMassA - 1.0);
        const double ratio = (clampedMu + std::sqrt(disc)) / (safeMassA + 1.0);
        const double eElasticLab = state.energyMeV * ratio * ratio;
        result.primary.energyMeV =
            std::clamp(eElasticLab - exMev, 0.0, std::max(0.0, state.energyMeV - exMev));
    }

    rotateDirection3D(result.primary.ux, result.primary.uy, result.primary.uz, muLab, rng);

    if (chosenMt == n2nMt)
    {
        const double halfEnergy = 0.5 * result.primary.energyMeV;
        result.primary.energyMeV = halfEnergy;
        double secUx = state.ux;
        double secUy = state.uy;
        double secUz = state.uz;
        rotateDirection3D(secUx, secUy, secUz, -muLab, rng);
        NeutronState3D sec{
            result.primary.x,
            result.primary.y,
            result.primary.z,
            secUx,
            secUy,
            secUz,
            halfEnergy};
        result.spawnedSecondaries.push_back(sec);
    }

    result.outcome = StepOutcome::Scattered;
    return result;
}