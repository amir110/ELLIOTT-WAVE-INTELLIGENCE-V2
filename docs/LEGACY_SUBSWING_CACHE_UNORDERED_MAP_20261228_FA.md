# LEGACY Child Swing cache: unordered_map research optimization — 2026-12-28

## تغییر
در مسیر Causal LEGACY، cache مربوط به Child Swing با کلید دقیق پنج‌جزئی
`(startBar,endBar,startIsHigh,startConfirmationBar,DoubleBits(causalSensitivity))`
از `std::map` به `std::unordered_map` با Hash ترکیبی اختصاصی تبدیل شد. ساختار کلید و equality آن بدون تغییر مانده؛ تنها container lookup تغییر کرده است. ساختار Cache در `SAlternateCountReplayState` نیز به همان alias تغییر داده شد تا capture/restore نوع یکسان داشته باشد.

این Cache فقط با `find`، `emplace`، کپی کامل در alternate replay state و `clear` استفاده می‌شود؛ هیچ iteration یا تصمیم رتبه‌بندی بر ترتیب keyها متکی نیست. هیچ Candidate، Anchor، Degree، Validation، ترتیب جست‌وجو، Pivot یا قانون Elliott تغییر نکرده است.

## دلیل انتخاب
Profile صحیح 24M پس از Resolver sparse index نشان داد `std::map<tuple<int,int,bool,int,uint64_t>, vector<SEWSwing>>::find` حدود 2,410,169 فراخوانی و 2.60% self time در sample دارد. این یک hotspot محلی و محدود است؛ تغییر الگوریتم جست‌وجو یا pruning در این گام لازم نبود.

## Build و Tests
- clean Release build: تمام 39 build actions کامل شدند (یک invocation پس از رسیدن به محدودیت tool متوقف شد و بقیهٔ 17 action با همان clean build tree تکمیل شدند).
- Probe و Foundation targets به‌صورت جداگانه ساخته شدند.
- CTest: 6/6 PASS.
- Foundation: PASS.
- Patch فقط header را تغییر می‌دهد؛ منبع DLL/ABI behavior تعمداً دست‌نخورده است.
- Probe SHA-256: `a22684ae6bbcb5f543eec2999a164afb72889d9f09e7295302cbde5e662a315a`.
- Patch SHA-256: `a7122bf12b943bafa3e8ae7ef49f3c25ac16ee99044a699b84c131c55d48075b`.
- Source header SHA-256: `04443dfd22b0cc9b4874c868e1326b7fb5ed78fa18d596b963bb5ab9d92edad7`.

## Exact-output 12M
- Input: 29,429 rows; SHA-256 `2d0368ff571a26d3a8a9715c3559938d03e53678f7b8b7e75405820656a4b36c`.
- Duration 441.068s; Exit=0; `PROBE_COMPLETE`; success=1; Search/Validation complete; incomplete=0.
- Raw log: 735,824 bytes / 1,978 lines; SHA-256 `6cb00546ede32027c5a5e14159a90ed62ee8c30bf26b67db6be77ed10da0062c`.
- Raw log is byte-identical to the accepted reference; normalized Engine payload is 1,975 lines with SHA-256 `fa0d267910db49e90ff0d95858839a7f84d71c79e7c3d88e80e2cd32ff6ff49b`.
- Previous single 12M run on the same baseline chain with std::map took 526.599s (Resolver-index report). The 441.068s run is faster, but this comparison is unpaired. Performance gain is therefore NOT yet accepted; exact-output preservation is PASS.

## 24M
The matching canonical 24M replay is underway at the time this report is prepared; no result is inferred until the process exits and emits the final status.


## Replay نهایی 24M
- همان CSV canonical مشاهده‌شده، 52,982 ردیف و SHA-256=`2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff` با Probe binary SHA-256=`a22684ae6bbcb5f543eec2999a164afb72889d9f09e7295302cbde5e662a315a` اجرا شد.
- Duration=900.023s؛ Exit=124؛ سقف بیرونی 900 ثانیه. هیچ SNAPSHOT/ENGINE_SUMMARY/PROBE_COMPLETE صادر نشد.
- Raw log=99 bytes/1 line؛ SHA-256=`1511e276053892ddf4c9b8b218e546637cad6a84931d1bb7b7d9fcbe38e07df0`.
- وضعیت `INCOMPLETE_TIMEOUT` است؛ این اجرا نه رد ساختار است و نه Root/Count acceptance. تبدیل map به unordered_map با وجود حفظ کامل خروجی 12M، گیت مقیاس 24M را باز نکرد.
- اجرای عین همین Binary تکرار نشود. قبل از انتخاب اصلاح بعدی باید Profile تازه روی همین نسخه گرفته شود.
