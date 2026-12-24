# اصلاح هندسهٔ Stop در Triangle E — نسخهٔ 0.2.138

## علت و اصلاح
در شاخهٔ Triangle E از `CEWTradeAdvisor::BuildSetup`، متن توضیحی Stop را پشت انتهای موج C قرار می‌داد، اما کد `PlaceStop` و `SetInvalidation` را با قیمت Entry پیش‌بینی‌شدهٔ E فراخوانی می‌کرد. این مرجع اشتباه باعث Stop بسیار نزدیک و RR غیرواقعی می‌شد.

در v0.2.138 مرجع هر دو به انتهای مشاهده‌شدهٔ C منتقل شده است:
- `cExtreme = UnLn(direction * vC)`
- `PlaceStop(tradeDir, cExtreme, entry)`
- `SetInvalidation(tradeDir, cExtreme, "triangle C extreme")`

Entry، TPها، Targets، Pivot/Search، Validation، Root/Count، قواعد Elliott و ABI تغییر نکرده‌اند.

## شاهد Quote-aware واقعی
منبع: `CarlosSilva1/xauusd-ticks`، revision `d14fc64dc3b0452732e60662d94b500a6bb3d534`، مجوز CC-BY-4.0، OHLC مشتق‌شده از Tickهای مشاهده‌شدهٔ Bid/Ask در UTC. M15 شامل 32,818 کندل از 2025-01-01 تا 2026-05-22 است؛ بدون synthetic bar، interpolation، gap-fill یا resampling.

Snapshot نهایی RANGE_FRACTION، 2026-05-22:
| فیلد | v0.2.137 | v0.2.138 |
|---|---:|---:|
| Entry | 4384.10451898 | 4384.10451898 |
| Stop | 4377.73272620 | 4091.90320723 |
| Invalidation | 4384.10451898 | 4098.275 |
| TP1 / TP2 / TP3 | 4706.5563 / 4917.6234 / 5279.3156 | بدون تغییر |
| RR1 / RR2 | 50.6061 / 83.7314 | 1.1035 / 1.8259 |

Setup همچنان Pending و منتظر Entry است؛ Fill یا سفارش زنده‌ای انجام نشده. چهار Target basis معتبر داشتند؛ یک قیمت واقعی پذیرفته شد و سه سطح هنوز Projection بودند. موج‌های A تا D Validate شده‌اند و E هنوز در حال شکل‌گیری است.

## حفظ خروجی ساختاری
RANGE_FRACTION rolling با گام 30 روز و warm-up برابر 120 روز: 14/14 Snapshot کامل. پس از حذف صرفاً فیلدهای Trade، هر 193 خط ساختاری با v0.2.137 برابر بود: 14 Snapshot، 146 Wave و 4 Target، به‌علاوهٔ Root/Count/Validation بدون اختلاف.

## ساخت و تست
- GCC 14.2 / Ninja clean Release: 34/34 مرحله موفق.
- CTest: 3/3 PASS.
- standalone Foundation: PASS؛ Regression جدید برای Stop/Invalidation/RR در Triangle E.
- ABI: `0x00020008`.
- تغییر کد نسبت به v0.2.137 فقط در `src/ew_trade_advisor.cpp` و تست `tests/ew_v17014_foundation_tests.cpp` است. MQL5 consumers و `source_reference/` بدون تغییرند.

ATR/MDF روی پنجرهٔ 30روزه و SMC روی 30/120 روز اجراهای کامل جداگانه دارند؛ SMC روی 120 روز 0 از 17 ساختار کامل Root-eligible را Validate کرد. اجرای طولانی MDF/ATR/SMC به سقف زمانی محیط رسید و `INCOMPLETE_TIMEOUT` است، نه PASS. Windows x64/MSVC، MetaEditor و اجرای زندهٔ MT5 هنوز نیازمند تأییدند.

گزارش کامل و لاگ‌ها در بستهٔ Evidence v0.2.138 و در بخش انتهایی `PROJECT_WORKLOG.md` ثبت شده‌اند.
