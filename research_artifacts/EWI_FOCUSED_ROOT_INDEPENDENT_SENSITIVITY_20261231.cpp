#include "ew_v17014/ew_analysis_engine.hpp"
#include "ew_v17014/ew_types.hpp"
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <sstream>
#include <stdexcept>
#include <string>
#include <unordered_map>
#include <vector>

using namespace ew::v17014;

static std::vector<std::string> Split(const std::string& s, char delim) {
    std::vector<std::string> out; std::stringstream ss(s); std::string item;
    while (std::getline(ss, item, delim)) out.push_back(item);
    return out;
}
static int FindBar(const std::vector<datetime>& times, datetime t) {
    auto it = std::lower_bound(times.begin(), times.end(), t);
    return it != times.end() && *it == t ? static_cast<int>(it - times.begin()) : -1;
}
static std::vector<SEWSwing> ParentSwings(
    const std::vector<int>& bars, const std::vector<datetime>& times,
    const std::unordered_map<int, SEWPivotRec>& byBar) {
    std::vector<SEWSwing> out;
    for (int b : bars) {
        auto it = byBar.find(b);
        if (it == byBar.end()) throw std::runtime_error("pinned root pivot not found at bar " + std::to_string(b));
        SEWSwing s; s.bar = b; s.price = it->second.price; s.isHigh = it->second.isHigh;
        s.confirmedBar = FindBar(times, it->second.confirmedTime); s.calibration = it->second.calibration;
        if (s.confirmedBar < 0 || !s.calibration.causalAtConfirmation || s.calibration.lookaheadBars != 0)
            throw std::runtime_error("pinned root pivot lacks zero-lookahead confirmation metadata at bar " + std::to_string(b));
        out.push_back(s);
    }
    return out;
}
static double LogRatio(const std::vector<SEWSwing>& s, int leg) {
    const double a = std::abs(std::log(s[1].price) - std::log(s[0].price));
    const double b = std::abs(std::log(s[static_cast<std::size_t>(leg + 1)].price) -
                               std::log(s[static_cast<std::size_t>(leg)].price));
    return b / a;
}
static void Emit(const std::string& name, const SEWFocusedValidationTraceResult& result) {
    std::cout << "TRACE_GROUP=" << name << "\n";
    for (const auto& line : result.traceLines) std::cout << line << "\n";
}
int main(int argc, char** argv) {
    if (argc != 4) {
        std::cerr << "usage: ew_focused_root_independent_sensitivity <24m.csv> <full_24m_probe.log> <minSwingBars>\n";
        return 2;
    }
    const double minSwingBars = std::stod(argv[3]);
    if (!std::isfinite(minSwingBars) || minSwingBars < 0.0) throw std::runtime_error("invalid minSwingBars");

    SEWMarketData data; data.symbol = "XAUUSD_HF_PUBLIC"; data.timeframe = 15;
    data.point = 0.001; data.digits = 3; data.lastBarClosed = true;
    std::ifstream csv(argv[1]); if (!csv) throw std::runtime_error("cannot open CSV");
    std::string line; std::getline(csv, line);
    while (std::getline(csv, line)) {
        if (line.empty()) continue;
        const auto c = Split(line, ','); if (c.size() < 5) continue;
        data.time.push_back(static_cast<datetime>(std::stoll(c[0]) / 1000));
        data.high.push_back(std::stod(c[2])); data.low.push_back(std::stod(c[3])); data.close.push_back(std::stod(c[4]));
    }
    if (data.time.empty()) throw std::runtime_error("CSV has no rows");

    std::unordered_map<datetime, int> barByTime; barByTime.reserve(data.time.size());
    for (int i = 0; i < static_cast<int>(data.time.size()); ++i) barByTime[data.time[static_cast<std::size_t>(i)]] = i;
    std::unordered_map<int, SEWPivotRec> byBar;
    std::vector<SEWPivotRec> pivots;
    std::ifstream full(argv[2]); if (!full) throw std::runtime_error("cannot open Full Return/Pivot log");
    while (std::getline(full, line)) {
        if (line.rfind("PIVOT_CALIBRATION ", 0) != 0) continue;
        std::unordered_map<std::string, std::string> f;
        std::istringstream in(line.substr(std::string("PIVOT_CALIBRATION ").size()));
        std::string item;
        while (in >> item) { const auto p = item.find('='); if (p != std::string::npos) f[item.substr(0, p)] = item.substr(p + 1); }
        SEWPivotRec p; p.pivotId = std::stoull(f.at("pivotId"));
        p.extremeTime = std::stoll(f.at("extremeTime")); p.confirmedTime = std::stoll(f.at("confirmedTime"));
        p.price = std::stod(f.at("price")); p.isHigh = std::stoi(f.at("isHigh")) != 0; p.confirmed = true;
        auto& m = p.calibration; m.profileId = std::stoull(f.at("profileId"));
        m.windowStart = std::stoll(f.at("windowStart")); m.windowEnd = std::stoll(f.at("windowEnd"));
        m.windowRange = std::stod(f.at("windowRange")); m.averageLogRange = std::stod(f.at("averageLogRange"));
        m.threshold = std::stod(f.at("threshold")); m.floorThreshold = std::stod(f.at("floorThreshold"));
        m.sampleBars = std::stoi(f.at("sampleBars")); m.completeWindow = std::stoi(f.at("completeWindow")) != 0;
        m.lookaheadBars = std::stoi(f.at("lookaheadBars")); m.causalAtConfirmation = m.completeWindow && m.lookaheadBars == 0;
        const auto ti = barByTime.find(p.extremeTime);
        if (ti == barByTime.end()) throw std::runtime_error("pivot extreme timestamp missing from CSV");
        byBar[ti->second] = p; pivots.push_back(p);
    }

    SEWConfig cfg; EWProductionConfig(cfg); cfg.swingMethod = EW_SWING_LEGACY; cfg.useLog = true;
    cfg.tolerance = 0.12; cfg.topSens = 0.10; cfg.subSens = 0.16; cfg.minSwingBars = minSwingBars;
    cfg.minParentBars = 12; cfg.maxDegrees = 3; cfg.maxValidationDepth = 3; cfg.validateSubstructure = true;
    cfg.enableTriangles = true; cfg.enableCombinations = false; cfg.hysteresis = 0.15;
    cfg.tradeDegree = 1; cfg.minRR = 1.3; cfg.causalLegacyCalibrationDays = 90;
    cfg.maxSubTests = 0; cfg.maxAnchors = 0; cfg.maxCandidatesPerLeg = 0;
    CEWElliottAnalysisEngine engine(cfg);

    std::cout << "INPUT rows=" << data.time.size() << " pivots=" << pivots.size()
              << " minSwingBars=" << minSwingBars << " subSens=" << cfg.subSens << "\n";

    // Independent previously completed and locally validated top-level groups from Full Return.
    auto g1 = ParentSwings({27712, 28379, 28691, 29275}, data.time, byBar);
    Emit("G1_VALIDATED_ZIGZAG", engine.TraceFocusedParent(data, pivots, g1, 2, 0, -1,
         LogRatio(g1, 1), LogRatio(g1, 2), 0, 0));

    auto g2 = ParentSwings({29275, 31266, 32168, 39588, 41745, 43953}, data.time, byBar);
    Emit("G2_VALIDATED_IMPULSE", engine.TraceFocusedParent(data, pivots, g2, 1, 0, 1,
         0.0, 0.0, 0, 0));

    auto g4 = ParentSwings({47237, 48038, 49422, 51101}, data.time, byBar);
    Emit("G4_VALIDATED_RUNNING_FLAT", engine.TraceFocusedParent(data, pivots, g4, 2, 0, 1,
         LogRatio(g4, 1), LogRatio(g4, 2), 0, 0));
    return 0;
}