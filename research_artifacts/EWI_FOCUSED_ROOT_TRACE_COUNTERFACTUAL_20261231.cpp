#include "ew_v17014/ew_analysis_engine.hpp"
#include "ew_v17014/ew_types.hpp"
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <sstream>
#include <string>
#include <unordered_map>
#include <vector>

using namespace ew::v17014;

static std::vector<std::string> Split(const std::string& s, char delim) {
    std::vector<std::string> out; std::stringstream ss(s); std::string item;
    while (std::getline(ss,item,delim)) out.push_back(item);
    return out;
}
static std::unordered_map<std::string,std::string> Fields(const std::string& s) {
    std::unordered_map<std::string,std::string> out;
    for (const auto& item: Split(s,'|')) { auto p=item.find('='); if(p!=std::string::npos) out[item.substr(0,p)]=item.substr(p+1); }
    return out;
}
static std::unordered_map<std::string,std::string> FieldsSpace(const std::string& s) {
    std::unordered_map<std::string,std::string> out; std::istringstream in(s); std::string item;
    while(in>>item){auto p=item.find('=');if(p!=std::string::npos)out[item.substr(0,p)]=item.substr(p+1);} return out;
}
static std::vector<std::string> Csv(const std::string& s) { return Split(s,','); }
static int FindBar(const std::vector<datetime>& times, datetime t) {
    auto it=std::lower_bound(times.begin(),times.end(),t);
    return (it!=times.end() && *it==t) ? static_cast<int>(it-times.begin()) : -1;
}
static std::vector<SEWSwing> ParentSwings(const std::vector<int>& bars,
    const std::vector<datetime>& times,
    const std::unordered_map<int,SEWPivotRec>& byBar) {
    std::vector<SEWSwing> out;
    for(int b:bars){auto it=byBar.find(b); if(it==byBar.end()) throw std::runtime_error("pivot not found for bar "+std::to_string(b));
        SEWSwing s; s.bar=b; s.price=it->second.price; s.isHigh=it->second.isHigh;
        s.confirmedBar=FindBar(times,it->second.confirmedTime); s.calibration=it->second.calibration; out.push_back(s); }
    return out;
}
int main(int argc,char**argv){
    if(argc!=4){std::cerr<<"usage: ew_focused_root_trace_counterfactual <24m.csv> <full_24m_probe.log> <minSwingBars>\n";return 2;}
    const double minSwingBars = std::stod(argv[3]);
    if (!std::isfinite(minSwingBars) || minSwingBars < 0.0) throw std::runtime_error("minSwingBars must be finite and non-negative");
    SEWMarketData data; data.symbol="XAUUSD_HF_PUBLIC"; data.timeframe=15; data.point=0.001; data.digits=3; data.lastBarClosed=true;
    std::ifstream csv(argv[1]); if(!csv) throw std::runtime_error("cannot open CSV");
    std::string line; std::getline(csv,line);
    while(std::getline(csv,line)){ if(line.empty())continue; auto c=Csv(line); if(c.size()<5)continue;
        data.time.push_back(static_cast<datetime>(std::stoll(c[0])/1000));
        data.high.push_back(std::stod(c[2])); data.low.push_back(std::stod(c[3])); data.close.push_back(std::stod(c[4])); }
    std::unordered_map<datetime,int> barByTime; barByTime.reserve(data.time.size());
    for(int i=0;i<(int)data.time.size();++i) barByTime[data.time[(size_t)i]]=i;
    std::vector<SEWPivotRec> pivots; std::unordered_map<int,SEWPivotRec> byBar;
    std::ifstream log(argv[2]); if(!log) throw std::runtime_error("cannot open Full log");
    while(std::getline(log,line)) if(line.rfind("PIVOT_CALIBRATION ",0)==0){
        auto f=FieldsSpace(line.substr(std::string("PIVOT_CALIBRATION ").size()));
        SEWPivotRec p; p.pivotId=std::stoull(f.at("pivotId")); p.extremeTime=std::stoll(f.at("extremeTime"));
        p.confirmedTime=std::stoll(f.at("confirmedTime")); p.price=std::stod(f.at("price"));
        p.isHigh=(std::stoi(f.at("isHigh"))!=0); p.confirmed=true;
        auto& m=p.calibration; m.profileId=std::stoull(f.at("profileId"));
        m.windowStart=std::stoll(f.at("windowStart")); m.windowEnd=std::stoll(f.at("windowEnd"));
        m.windowRange=std::stod(f.at("windowRange")); m.averageLogRange=std::stod(f.at("averageLogRange"));
        m.threshold=std::stod(f.at("threshold")); m.floorThreshold=std::stod(f.at("floorThreshold"));
        m.sampleBars=std::stoi(f.at("sampleBars")); m.completeWindow=std::stoi(f.at("completeWindow"))!=0;
        m.lookaheadBars=std::stoi(f.at("lookaheadBars")); m.causalAtConfirmation=(m.lookaheadBars==0 && m.completeWindow);
        int b=FindBar(data.time,p.extremeTime); if(b<0) throw std::runtime_error("pivot time missing in CSV");
        pivots.push_back(p); byBar[b]=p;
    }
    std::cout<<"INPUT rows="<<data.time.size()<<" pivots="<<pivots.size()<<" first="<<data.time.front()<<" last="<<data.time.back()<<"\n";
    SEWConfig cfg; EWProductionConfig(cfg); cfg.swingMethod=EW_SWING_LEGACY; cfg.useLog=true;
    cfg.tolerance=0.12; cfg.topSens=0.10; cfg.subSens=0.16; cfg.minSwingBars=minSwingBars;
    std::cout << "COUNTERFACTUAL minSwingBars=" << cfg.minSwingBars << " subSens=" << cfg.subSens << " topSens=" << cfg.topSens << "\n";
    cfg.minParentBars=12; cfg.maxDegrees=3; cfg.maxValidationDepth=3; cfg.validateSubstructure=true;
    cfg.enableTriangles=true; cfg.enableCombinations=false; cfg.hysteresis=0.15;
    cfg.tradeDegree=1; cfg.minRR=1.3; cfg.causalLegacyCalibrationDays=90;
    cfg.maxSubTests=0; cfg.maxAnchors=0; cfg.maxCandidatesPerLeg=0;
    CEWElliottAnalysisEngine engine(cfg);

    auto g3=ParentSwings({43953,44189,45993,46205,46871,47237},data.time,byBar);
    const double a3=std::abs(g3[1].price-g3[0].price), b3=std::abs(g3[2].price-g3[1].price), c3=std::abs(g3[3].price-g3[2].price);
    auto r3=engine.TraceFocusedParent(data,pivots,g3,3,1,-1,b3/a3,c3/a3,0,0);
    std::cout<<"TRACE_GROUP=G3_RUNNING_TRIANGLE\n"; for(const auto& x:r3.traceLines)std::cout<<x<<"\n";

    auto g5=ParentSwings({51101,51840,52026,52125},data.time,byBar);
    const double a5=std::abs(g5[1].price-g5[0].price), b5=std::abs(g5[2].price-g5[1].price), c5=std::abs(g5[3].price-g5[2].price);
    auto r5=engine.TraceFocusedParent(data,pivots,g5,2,0,-1,b5/a5,c5/a5,0,0);
    std::cout<<"TRACE_GROUP=G5_CORRECTION\n"; for(const auto& x:r5.traceLines)std::cout<<x<<"\n";

    auto g6=ParentSwings({52125,52614},data.time,byBar);
    auto r6=engine.TraceFocusedParent(data,pivots,g6,1,0,1,0.0,0.0,0,0);
    std::cout<<"TRACE_GROUP=G6_IN_PROGRESS_IMPULSE_W1\n"; for(const auto& x:r6.traceLines)std::cout<<x<<"\n";
    return 0;
}
