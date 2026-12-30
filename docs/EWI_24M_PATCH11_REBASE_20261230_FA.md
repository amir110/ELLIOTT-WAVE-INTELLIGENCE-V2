# گزارش بازپایه‌گذاری Patch 11 و بازتولید زنجیره — ۳۰ دسامبر ۲۰۲۶

## مبنای بازتولید

این کار از فایل‌های همان Kit تحویلی قبلی بازیابی شد؛ هیچ سورس یا فایل تازه‌ای از کاربر درخواست نشد.

- Base: \`source/ElliottWave_MQL5_v1.70.14_CPP_Migration_v0.2.139.zip\`
- Base SHA-256: \`bda5ab54aac9d5eaa3c68aec5e611b5edb991dfe5eae52755bef5bbe7efdb1c2\`
- Patch 01–05: آرشیو داخلی \`PATCH_CHAIN_CORE.zip\`، SHA-256=\`c5c6bec0fdec13ea2be1ead36c3d427e10e439dcd9ffaedb3564c8bb22391f70\`
- Patch 06–10: همان Blobهای Commit ثابت \`b804b9fd4eeff3fa8651cd24a397995f2c53c7ea\`؛ Git blob SHAها در Runner و فایل‌های پچ پین شده‌اند.

## بازتولید خطای کاربر

هر ده Patch اول با Hash اصلی کنترل شدند و با همان ترتیب و Context Repair محدود Runner روی Base اعمال شدند. Patchهای 08 تا 10 با \`tolerated_context_mismatches=0\` تعمیر Context شدند.

سپس Patch 11 اصلی با Git blob SHA=\`d027088e06bf47bb4774243fda83412c5b40078b\` و \`fuzz=0\` روی همین درخت واقعی dry-run شد. همان شکست گزارش‌شده توسط کاربر بازتولید شد:

- \`ew_types.hpp\`: Hunk 1 failed.
- \`ew_analysis_engine.hpp\`: Hunk 2 و 4 failed؛ Hunk 3 با offset موفق.
- \`ew_impulse_search.hpp\`: Hunk 1 با offset موفق.
- \`ew_analysis_engine.cpp\`: Hunk 7 failed.
- \`ew_v17014_foundation_tests.cpp\`: Hunk 2 با offset موفق.

علت، اختلاف Context در چند declaration بود: آرایهٔ \`validationPhaseRequestOrigins\` و map مربوط به terminal signature در Source به‌شکل تک‌خطی بودند، اما Patch 11 اولیه شکل چندخطی دیگری را انتظار داشت. محل درج جزئیات Root نیز باید روی Context واقعی قرار می‌گرفت. Base و Patchهای 01–10 سالم بودند؛ Patch 11 اولیه با درخت واقعی سازگار نبود.

## اصلاح

Patch 11 بر پایهٔ همان Source دقیق پس از Patch 10 بازسازی شد؛ محتوای منطقی تغییرات حفظ شده و فقط Context/Hunkها با فایل‌های واقعی منطبق شدند.

- فایل: \`patches/11_DIAGNOSTICS_ROOT_LINEAGE_WIDE_COUNTERS_REBASED.patch\`
- Git blob SHA-1: \`ffbbe468a662df85c48ceb1fe79c8c20f016d8a1\`
- SHA-256: \`f165f06dd69bfd65c61452f50d228c89db5cbf0b68f6d14e2e176d0ba8813ba3\`
- پنج فایل تغییرکرده: \`ew_types.hpp\`، \`ew_analysis_engine.hpp\`، \`ew_impulse_search.hpp\`، \`ew_analysis_engine.cpp\` و \`ew_v17014_foundation_tests.cpp\`.
- \`patch --dry-run --batch --fuzz=0\`: PASS.
- Apply با \`fuzz=0\`: PASS.
- هر پنج فایل خروجی با درخت بازپایه‌گذاری‌شده بایت‌به‌بایت برابر شدند.

## دامنهٔ تغییر

- شمارنده‌های تجمعی diagnostics به \`std::uint64_t\` ارتقا می‌یابند تا سرریز signed int در گزارش‌ها رفع شود.
- جزئیات Root منتخب و refinement attempt در فیلدهای مجزا گزارش می‌شوند.
- هیچ Search/Validation/Ranking rule، budget، candidate/Root selection، دادهٔ بازار، ABI یا Production v0.2.139 تغییر نمی‌کند.

## اعتبارسنجی

- Base SHA و تمام Patchهای 01–10: PASS.
- Patch 11 rebased strict dry-run/apply با \`fuzz=0\`: PASS.
- CMake Release configure/build: PASS.
- هدف \`ew_target_coverage_probe\`: PASS.
- هدف \`ew_v17014_foundation_tests\`: Build/Run PASS.
- CTest: 6/6 PASS.
- Hash utility tests: PASS.
- Context repair tests: 9/9 PASS.
- Data hash pin contract: PASS.
- Runner/probe configuration contract: 8/8 PASS.
- Patch 11 pin/placement/zero-fuzz contract: PASS.

## ارتباط با Full Return قبلی

Full Return کاربر با SHA-256=`5335c4dac89d43dde2f8e9a1bf709acf595d4b4d7e9f5baf3b9c79a519fb48ed` مبنای تاریخی تحلیل است؛ Full 24M در این اصلاح تکرار نشده است.

تطبیق با Source دقیق روشن کرد که ابزار Probe مقدار `SNAPSHOT.rootValidation` را مستقیماً از `diagnostics.rootLegValidationDetail` چاپ می‌کند. چون `rootLegValidationBasis=ROOT_REFINEMENT_ATTEMPT` است، detail بیست‌تایی و هفت unresolved آن متعلق به refinement attempt ردشده است، نه Root منتخب:

- G3:A، G3:C و G3:E — `CANDIDATE_UNRESOLVED`.
- G5:A، G5:B و G5:C — `SHORT | NO_CANDIDATE | CANDIDATE_UNRESOLVED`.
- G6:W1 — `CANDIDATE_UNRESOLVED`.

Root منتخب فقط با شمارنده‌ها مشخص است: ۲۰ leg کامل و ۱۳ معتبر. WAVE records سیزده موج معتبر Root و یک موج در حال پیشرفت را نشان می‌دهند، اما هویت هفت unresolved متعلق به Root منتخب را کامل ثبت نمی‌کنند. در نتیجه برای تفکیک دو جمعیت یک Full 24M دیگر با Patch 11 بازپایه‌گذاری‌شده لازم است تا `selectedRootLegValidationDetail` و `rootRefinementAttemptLegValidationDetail` جداگانه ثبت شوند؛ Profile 120s جایگزین Full نیست.

شمارنده‌های ۳۲بیتی قبلی نیز overflow کرده‌اند. Full 24M و Profile 120s در این اصلاح تکرار نشده‌اند. داده‌های معتبر قبلی در WSL باید حفظ و در اجرای بعدی با Hash کنترل و reuse شوند.
