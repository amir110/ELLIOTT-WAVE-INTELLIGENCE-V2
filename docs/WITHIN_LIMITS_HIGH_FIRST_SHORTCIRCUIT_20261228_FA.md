# High-first short-circuit در WithinLimits — گزارش ۲۸ دسامبر ۲۰۲۶

## تغییر و تصمیم
تنها فایل تغییرکرده `src/ew_count_evaluator.cpp` و تابع `CEWRangeExtremaIndex::WithinLimits` است. ابتدا MaxHigh ارزیابی می‌شود و در صورت رد شدن، خواندن MinLow از Sparse Table انجام نمی‌شود. نتیجهٔ بولی دقیقاً معادل شرط قبلی `maxHigh <= highLimit && minLow >= lowLimit` است؛ هیچ Pivot، Candidate، Degree، Validation، ترتیب جست‌وجو یا قانون Elliott تغییر نکرد.

Patch SHA-256=`e70c96f48117a98aa33acb1d25d7fa1691aaa0a9af14c2d202e1eadfb64af31f`؛ Source SHA-256=`1eb816c01278ab1aa7ed2c5f47565c14cf9edcb8d2d91ffaf6e774c9c239b6be`؛ Probe SHA-256=`596733aabc852663f53bab7982ff3b36ef9a5ea7d0821fb99260ef9522d58e61`.

## Profiling
Baseline شش-Patchی بدون Sideways Memo: sample=30s؛ Child Swing construction حدود 2.05s cumulative؛ ResolveSubOptions=54.74s و SearchMode=73.08s cumulative (تودرتو)؛ ResolveSubRequest حدود 13.2M فراخوانی؛ WithinLimits حدود 30.49M فراخوانی. gprof Self-time: ImpulseFromW1 9.52%، MergeSwingLedger 7.26%، WithinLimits 6.22%، EWFib_Pick 5.37%، LegsConsistent 4.15%، Quality 3.96%، FindIndexTimeSide 2.83%.

## Build/Test
v0.2.139 + شش Patch پژوهشی Causal LEGACY، Child cache، Profile، Triangle/VUnchecked، Sparse RMQ و Pivot Lookup Cache؛ Sideways Memo حذف شد. GCC 14.2.0، CMake 3.31.6، Release؛ build=39/39 PASS؛ CTest=6/6 PASS؛ Foundation PASS؛ patch dry-run PASS. Hashها در `evidence/WITHIN_LIMITS_BUILD_CTEST_20261228.txt` ثبت‌اند.

## Paired 12M
Input=29,429 bars؛ SHA=`2d0368ff571a26d3a8a9715c3559938d03e53678f7b8b7e75405820656a4b36c`؛ Snapshot=2026-05-18؛ warm-up=90D؛ LEGACY/Parent-scoped Child؛ همهٔ Anchor/Candidate/Sub-test caps صفر.

| جفت | ترتیب | Baseline | High-first | بهبود |
|---|---|---:|---:|---:|
| 1 | baseline سپس optimized | 467.441s | 448.301s | 4.095% |
| 2 | optimized سپس baseline | 470.622s | 446.827s | 5.056% |
| میانگین | ترتیب معکوس | 469.032s | 447.564s | 4.577% |

هر چهار اجرا PROBE_COMPLETE، Search/Validation کامل، incomplete=0 و Budget Stop=0 بودند. Engine payload هر چهار اجرا byte-identical: 1,975 خط؛ SHA=`fa0d267910db49e90ff0d95858839a7f84d71c79e7c3d88e80e2cd32ff6ff49b`.

## Replay تأییدی 12M
523.674s، Exit=0، PROBE_COMPLETE، Search/Validation کامل، incomplete=0. Raw log SHA=`6cb00546ede32027c5a5e14159a90ed62ee8c30bf26b67db6be77ed10da0062c`، 735,824 bytes/1,978 lines. چون مسیر مطلق preset در CONFIG فرق دارد، raw hash متفاوت است؛ Engine payload filter شامل SNAPSHOT، WAVE، PIVOT_CALIBRATION_SUMMARY، PIVOT_CALIBRATION، ENGINE_SUMMARY و PROBE_COMPLETE است و دقیقاً 1,975 خط با SHA=`fa0d267910db49e90ff0d95858839a7f84d71c79e7c3d88e80e2cd32ff6ff49b` تولید می‌کند. Gate صحیح بر Engine payload است نه raw runner log.

Snapshot: 1,955 pivots؛ 1,951 causal-confirmed؛ 217 waves؛ 216 completed؛ 19 validated؛ 198 provisional؛ 1 in-progress. Root=17 complete/10 validated/7 unresolved: G2 A/C/E؛ G4 A/B/C؛ G5 W1. Targets=0، TradeAdvisor suppressed.

## ورودی 24M
52,982 مشاهدهٔ M15؛ 9,563,768 bytes؛ SHA=`2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff`. Source مادر SHA=`6b33f21ac2ed8636eb4064c0eeb33dbc6e15480ed1bcbdd061ba956f608c086`. First bar=2024-02-18T23:00Z؛ تحلیل از 2024-05-18؛ Snapshot=2026-05-18؛ 579 gaps بیش از 45min؛ max gap=263,700s؛ synthetic/interpolation/resampling/gap-fill صفر. یک CSV هم‌نام با Hash متفاوت کنار گذاشته شد.

## Gate 24M و ادامه
Runner اصلاح‌شده SHA خروجی Engine 12M را با 1,975 خط و مقدار مرجع بالا کنترل می‌کند؛ سپس SHA ورودی canonical 24M را کنترل می‌کند. Sideways Memo از زنجیره حذف است. High-first فقط برای research probe پذیرفته است؛ 24M هنوز اجرا نشده و Count/Root همچنان OPEN است. Release رسمی v0.2.139/ABI 0x00020009 بدون تغییر می‌ماند.
