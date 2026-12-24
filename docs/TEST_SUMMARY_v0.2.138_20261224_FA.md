# خلاصه آزمون v0.2.138 — 2026-12-24

- Clean GCC 14.2/Ninja Release build: تمام 34 مرحله PASS.
- CTest: 3/3 PASS.
- standalone ew_v17014_foundation_tests: PASS با سه regression Triangle-E.
- M15 HF quote-aware RANGE_FRACTION rolling: 14/14 کامل؛ 4 Target، یک Target با actual-price match، یک Trade setup معتبر اما Pending.
- همهٔ 193 خط ساختاری baseline و candidate پس از حذف فیلدهای Trade یکسان؛ 14 Snapshot، 146 Wave، 4 Target.
- Triangle-E: Entry=4384.1045، invalidation=C=4098.275، Stop=4091.9032، TP1=4706.5563، TP2=4917.6234، TP3=5279.3156، RR2=1.8259. Pending/waiting-for-entry؛ هیچ Fill یا سفارش زنده‌ای وجود ندارد.
- Full-history final-only LEGACY: 32,818 bars، complete؛ 12,154 pivots، 241 waves، 45 validated، 196 provisional، 1 in-progress؛ no Target/Trade at final cutoff.
- ATR 30D: complete, 529 pivots/13 waves/0 validated. MDF 30D: complete, 464 pivots/32 waves/19 validated, no selected Root. SMC 120D: complete, 87 pivots/18 waves/0 validated.
- Long-history ATR/MDF/SMC timeouts remain INCOMPLETE_TIMEOUT, not PASS.
- ABI 0x00020008; MQL5/source_reference unchanged. Windows x64, MetaEditor and MT5 runtime still pending.
