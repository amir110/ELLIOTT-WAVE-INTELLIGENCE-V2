# ریشه‌یابی ساختار فرزند Root در دادهٔ واقعی M15 — ۲۶ دسامبر ۲۰۲۶

**خط پایهٔ رسمی:** `v0.2.139` — ABI `0x00020009`  
**هدف:** ادامهٔ RCA مربوط به Count Lineage و علت تأیید نشدن شاخهٔ اصلاحی G2، بدون بازاجرای Parity/Smoke و بدون تغییر Release.

## Source و مرزبندی

Source/Patch شاخهٔ پژوهشی ABI `0x0002000A` همچنان در Workspace/GitHub قابل بازیابی نیست؛ این گزارش آن را بازسازی‌شده یا تأییدشده فرض نمی‌کند. برای ادامهٔ RCA، Source رسمی v0.2.139 از ZIP رسمی بازیابی و فقط در کپی محلی Instrumentation تشخیصی اضافه شد. منطق Search، Ranking، Validation، قانون Elliott، Trade، ABI یا Release تغییر نکرد و تغییرات تشخیصی به Source رسمی منتقل نشدند.

## داده و تنظیمات

- Dataset: `CarlosSilva1/xauusd-ticks`, Revision `d14fc64dc3b0452732e60662d94b500a6bb3d534`, License `CC-BY-4.0`.
- XAUUSD/M15، Snapshot `2026-05-18 00:00 UTC`.
- Slice: 47,104 کندل؛ SHA-256 `854a53f117da97c9c4a22f50a069b03c71c0597f0b2c26af5a93482932c99171`.
- فایل مادر M15 SHA-256 `6b33f21ac2ed8636eb4064c0eeb33dbc6e154c80ed1bcbdd061ba956f608c086`.
- UTC epoch milliseconds، Bid/Ask مستقل؛ بدون Synthetic Bar، Resampling، Interpolation یا Gap Fill. تعداد 515 گپ بیش از سه کندل حفظ شد؛ بزرگ‌ترین گپ 263,700 ثانیه.
- `topSens=0.1`، `subSens=0.16`، `minSwingBars=2.5`، `maxSubTests=0`، `maxAnchors=0`، `maxCandidatesPerLeg=0`، روش `LEGACY`، Quote-aware Bid/Ask.

## Build و اجرای Probe

- CMake Build کامل همهٔ Targetهای کپی تشخیصی: موفق.
- CTest: `5/5 PASS`. اجرای اولیهٔ CTest قبل از ساخته‌شدن Executableهای Test صرفاً Not Run بود؛ پس از Build کامل دوباره اجرا شد.
- اجرای Probe: Exit=0، حدود 5.10s، حداکثر RSS حدود 65,572KB.
- `success=1`، `searchComplete=1`، `validationComplete=1`، `status=OK`.
- 3,342 Pivot؛ 191 Wave (190 completed)؛ 24 Validated؛ 167 Provisional؛ 1 In-progress؛ Budget Stop صفر.
- `rootRefinementAttempts=1`، `rootRefinementImproved=0` و نتیجه `ATTEMPT_RESULT_NOT_SELECTED`. این Attempt دارای 10 Leg کامل و 5 Leg تأییدشده بود.
- `tradeAvailable=0` و `tradeValid=0`؛ هیچ مجوز معامله صادر نشد.

## نتیجهٔ Trace مستقیم G2

| درخواست | بازهٔ Bar | نتیجه | Unresolved | Budget |
|---|---:|---|---:|---:|
| `CORRECTION_A_MOTIVE5` | 40115..40327 | `-5 / UNRESOLVED_CANDIDATE` | 1 | 0 |
| `CORRECTION_A_CORRECTIVE3` | 40115..40327 | `-5 / UNRESOLVED_CANDIDATE` | 1 | 0 |
| `CORRECTION_B` | 40327..40517 | `1 / RESOLVED` | 0 | 0 |
| `CORRECTION_C` | 40517..40670 | `-5 / UNRESOLVED_CANDIDATE` | 1 | 0 |

در Candidate اصلاحی بررسی‌شده، A در هر دو مسیر حل‌نشده است، B در درخواست مستقیم Resolve شده و C حل‌نشده مانده است. Deltaهای Budget، Short و Range در سطح این چهار درخواست مستقیم صفر بودند.

## علت یکسان‌بودن ReasonMask خروجی A/B/C

در `CEWCountOfferer::Offer` علت‌های Validation فرزند روی ماسک سطح Candidate به‌شکل OR جمع می‌شوند. در `ew_wave_output.cpp`، Waveهای Correction (`kind=2`) وضعیت و `validationReasonMask` والد را به همهٔ اجزای A/B/C منتقل می‌کنند؛ override مستقل Leg فعلاً برای kind1/kind3 وجود دارد، نه kind2.

ازاین‌رو هر سه Wave در Root با ماسک `26 = SHORT | NO_CANDIDATE | CANDIDATE_UNRESOLVED` دیده می‌شوند، هرچند درخواست مستقیم B برابر RESOLVED بوده است. این محدودیت سطح گزارش‌دهی است و به‌تنهایی اثبات Bug در تصمیم Trade نیست. Fail-Closed بودن Parent اصلاحی تا تأیید کل A/B/C حفظ می‌شود.

## Trace فرزندان و حداقل طول

- G2:A: تعداد 12 Candidate، شامل 10 Provisional و 2 Rejected.
- G2:B: تعداد 7 Candidate اصلاحی، همگی Provisional.
- G2:C: تعداد 5 Candidate، شامل 2 Provisional و 3 Rejected.
- یک Candidate در A با Pivot bars `40115,40178,40209,40283,40288,40327` دارای Leg spanهای `63,31,74,5,39` است؛ Leg چهارم 5 کندل است، کمتر از `minParentBars=12`.
- یک Candidate در C با Pivot bars `40517,40530,40540,40589,40610,40670` دارای Leg spanهای `13,10,49,21,60` است؛ Leg دوم 10 کندل است، کمتر از حداقل 12.

این نمونه‌ها نشان می‌دهند برخی تقسیم‌بندی‌های فرزند Leg کوتاه دارند؛ اما کل بازهٔ والد کوتاه نیست. در سایر تقسیم‌بندی‌ها نیز NO_CANDIDATE یا CANDIDATE_UNRESOLVED دیده می‌شود.

## Count Lineage و تطبیق تاریخی

فایل قبلی `G2_child_candidates_parent_trace_24M_fixed12M.csv` همان بازهٔ زمانی/قیمتی 2026-01-28 23:30 تا 2026-02-02 06:30 UTC، از 5596.805 تا 4401.038 را در یک Branch/Method متفاوت ثبت کرده است. آنجا این حرکت با هویت D0/Label C/Running Triangle آمده بود؛ در اجرای رسمی v0.2.139/24M اکنون به‌عنوان G2:A از Candidate اصلاحی بالاتر دیده می‌شود. این دو Count را نباید ادغام کرد. تغییر Parent/Degree/Label با Context نشان می‌دهد مسئلهٔ Count Lineage و Context sensitivity همچنان باز است.

## وضعیت و ادامه

- **Probe 24M:** PASS / COMPLETE از نظر Search و Validation.
- **Root refinement:** INCOMPLETE / NOT SELECTED.
- **Trade Permission:** DENIED (Fail-Closed).
- **Release:** بدون تغییر؛ ZIP رسمی v0.2.139 SHA-256 `bda5ab54aac9d5eaa3c68aec5e611b5edb991dfe5eae52755bef5bbe7efdb1c2`.
- هیچ Candidate یا Release جدید ساخته نشد؛ گیت MT5 تأییدشدهٔ کاربر تکرار نشد.
- گام بعد: Instrumentation عمقی درخواست‌های تو‌در‌توی A و C روی همین Snapshot و Hash، سپس تطبیق Parent/Count lineage با Contextهای 3Y/4Y/5Y قبلاً اجراشده؛ بدون تکرار ماتریس.

### شواهد

- Probe log SHA-256 `2c765e4e0375db8e39e6653501c8ce7fd582acf95f47087878c43a4aa519eab6`.
- Child-candidate trace CSV SHA-256 `50c5b6271d108aeacc3576f49917ead254d30cd01abaaa7dd5e77f8060774043`.
- Direct-component trace CSV SHA-256 `b9faaed8bdd39e5b464c14b8a5fd026152a15647f6268ac642f77c09065b25ed`.
- Sub-build request trace CSV SHA-256 `76785441b3b70b7e9e4b63548cd1f3d1f302375a9fc1d3dfc77696a5d84f9bb1`.
- CMake full-build SHA-256 `640562d3eaa62d63045c7214adb7e4da322a36a4c7206015094b455601a01f6b`.
- CTest log SHA-256 `9bf77c78505c64f1b730f36fbc56f76d92c44a6074e353845ea457f3651565fc`.
