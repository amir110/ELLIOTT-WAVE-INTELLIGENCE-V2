#include "ew_v17014/ew_legacy_calibration.hpp"
#include <algorithm>
#include <cmath>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <limits>
#include <sstream>
#include <stdexcept>
#include <string>
#include <unordered_map>
#include <vector>

using namespace ew::v17014;

static std::vector<std::string> Split(const std::string& s, char d) {
    std::vector<std::string> out; std::stringstream ss(s); std::string x;
    while (std::getline(ss, x, d)) out.push_back(x); return out;
}
struct PivotRow { int bar=-1; double price=0; bool isHigh=false; int confirmedBar=-1; datetime confirmedTime=0; };
static std::unordered_map<std::string,std::string> Fields(const std::string& s) {
    std::unordered_map<std::string,std::string> out; std::istringstream in(s); std::string x;
    while(in>>x){auto p=x.find('=');if(p!=std::string::npos)out[x.substr(0,p)]=x.substr(p+1);} return out;
}
static bool Same(const PivotRow& a,const PivotRow& b){return a.bar==b.bar && a.isHigh==b.isHigh && std::abs(a.price-b.price)<=1e-9;}
static const std::vector<int> kRootBoundaries={
  27712,28379,28691,29275,31266,32168,39588,41745,43953,44189,45993,
  46205,46871,47237,48038,49422,51101,51840,52026,52125,52614
};
int main(int argc,char**argv){
  if(argc!=4){std::cerr<<"usage: ew_top_level_swing_sensitivity <24m.csv> <full_24m_probe.log> <minSwingBars>\n";return 2;}
  const double floor=std::stod(argv[3]); if(!std::isfinite(floor)||floor<0) throw std::runtime_error("invalid floor");
  std::vector<datetime> times; std::vector<double> high,low,close;
  std::ifstream csv(argv[1]); if(!csv)throw std::runtime_error("cannot open CSV");
  std::string line;std::getline(csv,line);
  while(std::getline(csv,line)){if(line.empty())continue;auto c=Split(line,',');if(c.size()<5)continue;
    times.push_back(static_cast<datetime>(std::stoll(c[0])/1000));high.push_back(std::stod(c[2]));low.push_back(std::stod(c[3]));close.push_back(std::stod(c[4]));}
  if(times.empty())throw std::runtime_error("empty CSV");
  std::unordered_map<datetime,int> barByTime;for(int i=0;i<(int)times.size();++i)barByTime[times[i]]=i;

  // The Full Return contains two causal profiles. Select the known Top profile.
  constexpr unsigned long long kBaselineTopProfile=2902831312692864325ULL;
  std::vector<PivotRow> baseline;
  std::ifstream ret(argv[2]);if(!ret)throw std::runtime_error("cannot open Full Return log");
  while(std::getline(ret,line)){
    if(line.rfind("PIVOT_CALIBRATION ",0)!=0)continue;
    auto f=Fields(line.substr(std::string("PIVOT_CALIBRATION ").size()));
    if(std::stoull(f.at("profileId"))!=kBaselineTopProfile)continue;
    const datetime t=std::stoll(f.at("extremeTime"));auto it=barByTime.find(t);if(it==barByTime.end())throw std::runtime_error("baseline pivot missing in CSV");
    auto ct=barByTime.find(std::stoll(f.at("confirmedTime")));
    baseline.push_back({it->second,std::stod(f.at("price")),std::stoi(f.at("isHigh"))!=0,ct==barByTime.end()?-1:ct->second,std::stoll(f.at("confirmedTime"))});
  }
  std::sort(baseline.begin(),baseline.end(),[](auto&a,auto&b){return a.bar<b.bar;});

  CEWLegacyCalibrationProfiles profiles;
  if(!profiles.Build(times,high,low,90,true))throw std::runtime_error("calibration profile build failed");
  int readyBars=0, floorDominates=0;
  double minSensitivityFloorRatio=std::numeric_limits<double>::infinity();
  for(int i=0;i<(int)times.size();++i){
    const auto* point=profiles.At(i); if(!point || point->averageLogRange<=0.0) continue;
    ++readyBars;
    const double sensitivityTerm=0.10*point->windowRange;
    const double ratio=sensitivityTerm/point->averageLogRange;
    minSensitivityFloorRatio=std::min(minSensitivityFloorRatio,ratio);
    if(floor*point->averageLogRange>=sensitivityTerm) ++floorDominates;
  }
  std::cout << "TOP_FLOOR_ACTIVITY|minSwingBars=" << floor
            << "|readyBars=" << readyBars << "|floorDominatesBars=" << floorDominates
            << "|min_topSensitivityTerm_over_averageLogRange=" << minSensitivityFloorRatio << "\n";
  SEWSwing first;
  if(!EWFindFirstCausalLegacySwing(high,low,profiles,0,(int)times.size()-1,0.10,floor,true,first))throw std::runtime_error("first swing not found");
  std::vector<SEWSwing> built;
  const int n=EWBuildCausalLegacySwings(high,low,profiles,first.bar,(int)times.size()-1,first.isHigh,
       0.10,floor,true,built,first.confirmedBar,&first.calibration);
  std::vector<PivotRow> actual;
  for(const auto&s:built)if(s.confirmedBar>=0&&s.calibration.causalAtConfirmation&&s.calibration.lookaheadBars==0)
     actual.push_back({s.bar,s.price,s.isHigh,s.confirmedBar,times[(size_t)s.confirmedBar]});
  std::sort(actual.begin(),actual.end(),[](auto&a,auto&b){return a.bar<b.bar;});

  int shared=0, removed=0, added=0, confirmationDiff=0;
  std::vector<bool> matched(actual.size(),false);
  for(const auto& b:baseline){bool found=false;for(size_t i=0;i<actual.size();++i)if(Same(b,actual[i])){found=true;matched[i]=true;++shared;if(b.confirmedTime!=actual[i].confirmedTime)++confirmationDiff;break;}if(!found)++removed;}
  for(bool m:matched)if(!m)++added;
  int rootExact=0;
  std::cout<<std::setprecision(12);
  std::cout<<"SUMMARY|minSwingBars="<<floor<<"|bars="<<times.size()<<"|baselineTopPivots="<<baseline.size()
           <<"|builtConfirmedTopPivots="<<actual.size()<<"|sharedExact="<<shared<<"|removedFromBaseline="<<removed
           <<"|addedVsBaseline="<<added<<"|confirmationTimeDiffOnExact="<<confirmationDiff
           <<"|builderReturnCount="<<n<<"|provisional="<<(int)built.size()-(int)actual.size()<<"\n";
  for(int b:kRootBoundaries){
    const auto it=std::find_if(actual.begin(),actual.end(),[&](const PivotRow& p){return p.bar==b;});
    const auto bi=std::find_if(baseline.begin(),baseline.end(),[&](const PivotRow& p){return p.bar==b;});
    if(it!=actual.end())++rootExact;
    std::cout<<"ROOT_BOUNDARY|bar="<<b<<"|baselinePresent="<<(bi!=baseline.end()?1:0)
             <<"|variantExactPresent="<<(it!=actual.end()?1:0);
    if(it!=actual.end())std::cout<<"|price="<<it->price<<"|side="<<(it->isHigh?"HIGH":"LOW")<<"|confirmedBar="<<it->confirmedBar;
    if(bi!=baseline.end())std::cout<<"|baselinePrice="<<bi->price<<"|baselineConfirm="<<bi->confirmedBar;
    std::cout<<"\n";
    if(it==actual.end()){
      const PivotRow* nearest=nullptr;int dist=999999;
      for(const auto&p:actual)if(p.isHigh==bi->isHigh){int d=std::abs(p.bar-b);if(d<dist){dist=d;nearest=&p;}}
      if(nearest)std::cout<<"ROOT_BOUNDARY_NEAREST|bar="<<b<<"|sameSideNearestBar="<<nearest->bar<<"|barDelta="<<(nearest->bar-b)<<"|price="<<nearest->price<<"|side="<<(nearest->isHigh?"HIGH":"LOW")<<"\n";
    }
  }
  std::cout<<"ROOT_EXACT_SUMMARY|boundaries="<<kRootBoundaries.size()<<"|exactPresent="<<rootExact<<"\n";
  std::cout<<"BASELINE_TOP_PIVOTS_BEGIN\n";
  for(const auto&p:baseline)std::cout<<"BASELINE_TOP_PIVOT|bar="<<p.bar<<"|price="<<p.price<<"|side="<<(p.isHigh?"HIGH":"LOW")<<"|confirmedBar="<<p.confirmedBar<<"\n";
  std::cout<<"BASELINE_TOP_PIVOTS_END\nACTUAL_TOP_PIVOTS_BEGIN\n";
  for(const auto&p:actual)std::cout<<"ACTUAL_TOP_PIVOT|bar="<<p.bar<<"|price="<<p.price<<"|side="<<(p.isHigh?"HIGH":"LOW")<<"|confirmedBar="<<p.confirmedBar<<"\n";
  std::cout<<"ACTUAL_TOP_PIVOTS_END\n";
  return 0;
}