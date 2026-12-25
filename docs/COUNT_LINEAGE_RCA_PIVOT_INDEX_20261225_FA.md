# RCA زنجیرهٔ Count و آزمایش Pivot Time Index — ۲۵ دسامبر ۲۰۲۶

## تصمیم اجرایی
- پنج Lookback در Snapshot واحد 2026-05-18، XAUUSD M15، روش LEGACY و Capture کامل اجرا شدند. هر پنج Search و Validation کامل، Resource exhaustion=0 و Budget Stop=0 داشتند.
- Root/Count به Lookback حساس است، اما این به‌تنهایی اثبات Bug یا تعیین Root صحیح نیست.
- RCA برای مسیرهای 3Y–5Y نشان می‌دهد Parent مشترک 212 کندلی به‌دلیل نبود زنجیرهٔ مستقیم فرزندِ کامل و Confirmed unresolved است؛ A زیر حداقل طول است، B فرزندهای direct ولی Provisional دارد و C دو فرضیهٔ direct دارد که زیرساختارشان کامل نشده.
- RCA دوساله جداست: W5 والد حدود 293.7% W1 بوده، نزدیک‌ترین Fib=261.8% و deviation≈12.17% خارج تلورانس؛ ABC بعدی هم Provisional است.
- Pivot side-index فقط در شاخهٔ آزمایشی Build/CTest شد؛ سود MDF ناچیز و ATR بلندمدت هنوز Timeout بود. ادغام در v0.2.139 انجام نشد.
- M1 2011–2024 و Tick-level replay به‌علت عدم دسترسی شبکه به فایل خام NOT RUN باقی مانده‌اند.

## پنج Lookback مشترک
| افق | Bars | Pivots | Waves | Validation starts | زمان | Anchor UTC |
|---|---:|---:|---:|---:|---:|---|
| 1Y | 23,179 | 8,914 | 167 | 507 | 12.414s | 2025-05-29 01:15 |
| 2Y | 47,104 | 14,937 | 200 | 461 | 23.078s | 2024-06-07 20:00 |
| 3Y | 70,830 | 6,674 | 84 | 149 | 5.213s | 2025-10-20 19:45 |
| 4Y | 94,465 | 13,368 | 84 | 160 | 9.393s | 2023-05-03 22:00 |
| 5Y | 117,821 | 23,112 | 145 | 324 | 28.736s | 2021-08-08 22:45 |

ATTEMPT_RESULT_NOT_SELECTED در خروجی Candidate refinement را نباید با analysis success/complete یکی گرفت.

## RCA مشترک 3Y/4Y/5Y
Parent segment: 2026-01-28 23:30 UTC تا 2026-02-02 06:30 UTC، 212 کندل M15، قیمت 5596.805→4401.038. در 3Y/4Y در G1/C و در 5Y در G2/C قرار دارد.

- A شش کندل است؛ حداقل طول فرزند 12 کندل است و Candidate فرزند مستقیم هم‌مرز ندارد.
- B بیست‌ویک کندل است. Candidateهای مستقیم این Parent identity وجود دارند اما Provisional اند: ID 12423665209218330195، Preferred با reason mask 90؛ ID 2673898095090789390، Alternate با reason mask 74. Candidateهای Zigzag تأییدشدهٔ هم‌بازه در سطح Degree 0 و با Parent identity خالی‌اند؛ بنابراین فرزند مستقیم این Parent محسوب نمی‌شوند.
- C صدوهشتادوپنج کندل است. Candidate مستقیم Impulse با ID 4315476539767052199 و Ending Diagonal با ID 6594183633162802905 هر دو Provisional، reason mask 26 هستند؛ زیرموج‌های داخلی هنوز حل نشده‌اند.
- Candidateهای هم‌بازهٔ Confirmed در Root-level یا Root رقیب، زنجیرهٔ مستقیم این Parent را تکمیل نمی‌کنند. competingRoot=1 عضویت در Capture ریشه‌ای غیر از Root منتخب را نشان می‌دهد.

نتیجه: مانع، فقدان کلی Candidate در B/C نیست؛ مانع زنجیرهٔ فرزند مستقیمِ کامل و تأییدشده است. ارتقای خودکار Candidate هم‌بازه از Root-level یا Root رقیب، خطر شکستن Parent identity و Count lineage دارد و انجام نشده است.

## RCA جداگانه 2Y
Primary hierarchy در 2Y یک Impulse والد از 2024-06-07 تا 2026-01-28 دارد. W5/W1≈2.9367 (293.7%)، نزدیک‌ترین Fib برابر 261.8% و deviation≈12.17% خارج تلورانس است. در ABC بعدی، موتور B را حدود 60.6% retrace (نزدیک 61.8%) ثبت می‌کند؛ C حدود 37.3% طول A است و از نسبت مرجع فاصله دارد. پس B مناسب به‌تنهایی برای معتبرکردن ABC کافی نیست و والد Impulse نیز تأیید کامل ندارد.

## Membership و Parent identity
ابزار تشخیصی ستون‌های parent_node_id، parent_identity_key، degree، segment bounds، preferredSelected و competingRoot را افزود. فرزند مستقیم باید با Parent identity/Degree درست match شود. Candidate هم‌بازه با degree=0 و Parent identity خالی، فرزند آن Parent نیست—even اگر Pattern و زمان مشابه داشته باشد.

## Pivot Time Index پژوهشی
Side-index مرتب بر پایه extremeTime با tie-breaker شناسهٔ Pivot، بدون تغییر ترتیب Ledger اصلی، در شاخهٔ جداگانه پیاده‌سازی شد. Build کامل و CTest=6/6 PASS در همان شاخه.

| Probe | SHA-256 مشترک پایه و آزمایشی |
|---|---|
| ATR30D | 87dc163e2b8971a07dfd9d0639879b261b2d221102cbd4d54ce5b059382137d4 |
| MDF30D | 5089d1fcb1771f1d0ee9bed6162710211ae2750b6bd4ca64bd1531a655faa005 |
| Legacy2Y | 6b5d3f49bc71cd0d38193256823a8dfdecee3bb9b025ffa5b9f97dd6a0c80a0e |
| Legacy3Y | 86e81af4016bd163bb96d71893aad7225b142916d5ac9565a80409ca0aaf67da |
| Legacy5Y | d86472dae7dfb6dc2627b750aabbe32c0de40e124738d780bfc21cf3f4c7e74f |

سه‌تکراری: ATR30D از میانگین 2.647s به 2.487s (6.05%)؛ MDF30D از 1.317s به 1.313s (0.25%، ناچیز). Legacy2Y≈11.68% سریع‌تر؛ Legacy3Y≈0.78%. Legacy5Y baseline پرنوسان است. M15/ATR/1Y در baseline و candidate هر دو در سقف 90 ثانیه Timeout شدند و خروجی کامل نساختند. بنابراین این تغییر وارد Release نمی‌شود.

## داده‌های دریافت‌نشده
Dataset ta4500/xauusd حدود 4.21M ردیف M1 از 2011-11-01 تا 2024-01-03 با OHLC/Tick Volume و مجوز CC-BY-4.0 دارد؛ Spread ندارد و timezone نامشخص است. Parquet همان Dataset هم شناسایی شد، اما دریافت فایل در محیط اجرا به DNS error رسید؛ M1 Probe اجرا نشده است.
Dataset CarlosSilva1/xauusd-ticks حاوی Timestamp و Bid/Ask خام است، ولی فایل Tick محلی در اختیار این نوبت نبود؛ Tick-level replay اجرا نشده است. منبع: کارت‌های Hugging Face.
- M1 فقط برای market-structure-only مجاز است.
- هیچ ترتیب intrabar از OHLC حدس زده نشده است.

## وضعیت رسمی
Release رسمی v0.2.139 / ABI 0x00020009 و ZIP آن بدون تغییر باقی مانده‌اند. Candidate diagnostics و side-index صرفاً پژوهشی‌اند. Parity سه‌پروفایلی و Smoke gate تکرار نشده‌اند. گام بعد: trace رتبه‌بندی Rootهای رقیب و سپس native M1 و Tick replay پس از رفع مانع دریافت.
