# ثبت جامع وضعیت پنجرهٔ تحلیل، کالیبراسیون علّی و پایداری Count — ۲۸ دسامبر ۲۰۲۶

## جایگاه این سند و مرجع پروژه

- این سند ضمیمهٔ عملیاتی `PROJECT_WORKLOG.md` در شاخهٔ اصلی `main` است.
- `main` تنها مرجع جاری دفتر کار، ترتیب ادامهٔ کار و وضعیت تأییدشدهٔ پروژه است. شاخه‌های پژوهشی برای نگهداری تاریخچهٔ Source/Patch و شواهد خام هستند؛ وضعیت آن‌ها فقط پس از تطبیق به Worklog در main منتقل می‌شود.
- شاخهٔ پژوهشی `research/causal-legacy-sideways-memo-20261228` در زمان این ثبت ۶۱ Commit جلو و ۳۸ Commit عقب‌تر از main است. به‌علت واگرایی، ادغام کامل Branch انجام نشد. فقط گزارش‌ها، Patchها و شواهد موردنیاز، با حفظ محتوای فایل‌ها، به main منتقل شده‌اند.
- این ثبت مستندات و نگهداری شواهد است، نه تغییر کد Production و نه تأیید Market Acceptance.

## ۱. مسئلهٔ اصلی: وابستگی Count به پنجرهٔ تحلیل

RCA مورخ ۲۵ دسامبر نشان داد علت upstream حساسیت Lookback در کد رسمی v0.2.139، وابستگی آستانهٔ Swing بالادستی به دامنهٔ کل تاریخچهٔ ورودی است. در `src/ew_analysis_engine.cpp`، `averageLogRange_` روی تمام کندل‌های ورودی محاسبه می‌شود و `windowRange` از High/Low دامنهٔ جست‌وجوی Top به‌دست می‌آید. آستانهٔ هر Scale از رابطهٔ زیر ساخته می‌شود:

`threshold = max(topSens * scaleFactor * windowRange, minSwingBars * averageLogRange_)`

در نتیجه تغییر ابتدای تاریخچه، پیش از Root ranking، Swing/Pivot set و Candidate universe را تغییر می‌دهد؛ سپس Degree، Anchor و Parent/Child lineage عوض می‌شوند. تغییر Recency، High-Price Bias یا Root score بعد از این مرحله، Pivotهای متفاوت را یکسان نمی‌کند.

### شاهد هم‌پایان پنج Lookback

برای XAUUSD M15 و Snapshot ثابت `2026-05-18T00:00:00Z`، در همان Segment مشترک ۲۱۲ کندلی از `2026-01-28 23:30 UTC` تا `2026-02-02 06:30 UTC`:

| Lookback | Top threshold | Candidateهای همان Segment | Degree 0 / Degree 1 | Confirmed / Provisional |
|---|---:|---:|---:|---:|
| 1Y | 0.05451037 | 65 | 65 / 0 | 24 / 41 |
| 2Y | 0.08951177 | 64 | 62 / 2 | 23 / 41 |
| 3Y | 0.11287100 | 46 | 43 / 3 | 13 / 33 |
| 4Y | 0.12430405 | 34 | 31 / 3 | 8 / 26 |
| 5Y | 0.12430405 | 53 | 50 / 3 | 14 / 39 |

Threshold از 1Y تا 4Y بیش از ۲٫۲۸ برابر شده است، درحالی‌که Segment انتهایی یکسان است. بنابراین تشخیص علت پنجره مبتنی بر دادهٔ واقعی و تغییر Candidate universe است، نه حدس دربارهٔ Root score.

### سه مفهوم متفاوت Window

1. **Data/Context window:** تاریخچه‌ای که برای کشف کامل ساختار و تأیید Pivot/Parent لازم است.
2. **Calibration window:** پنجرهٔ زمانی مستقل و علّی برای محاسبهٔ volatility/range آستانه‌ها؛ نباید با کل طول دلخواه فایل یکی گرفته شود.
3. **Evaluation/Active window:** بازه‌ای که ساختار جاری، Projection و Trade eligibility در آن سنجیده می‌شود.

این سه مفهوم باید مستقل و صریح باقی بمانند. همچنین باید بین History-dependent threshold و محدودسازی Legacy recent-window search تمایز گذاشت؛ عامل RCA اصلی، مورد اول است.

## ۲. اصلاحات پژوهشی اجراشده

### ۲.۱ کالیبراسیون علّی Top-level LEGACY

- Rolling calendar calibration اضافه شد؛ هر کندل فقط از اطلاعات همان کندل و گذشته استفاده می‌کند.
- پروفایل شامل زمان شروع/پایان، window range، average log range، threshold، floor، تعداد کندل و شناسهٔ پروفایل است.
- Metadata Pivot در زمان تأیید فریز می‌شود. برای Pivot تأییدشده، بازتحلیل با Context بزرگ‌تر نباید سابقهٔ Calibration را بازنویسی کند.
- آزمون‌های no-lookahead، overlap-context، metadata freeze و Preview exclusion اضافه شدند.

### ۲.۲ تعمیم به Child و تمام Degreeهای LEGACY

- پروفایل علّی به درخواست‌های `BuildSubSwings` و تمام Degreeهای مسیر LEGACY تعمیم یافت.
- Child range به محدودهٔ Parent محدود می‌شود و از ابتدای تاریخچهٔ بازار به‌صورت جهانی محاسبه نمی‌شود.
- Child Pivot قبل از تأیید Pivot آغازین Parent نهایی نمی‌شود.
- Cache پروفایل برای یک تحلیل از Context موجود تا Snapshot ساخته می‌شود و درخواست Child با EndBar متفاوت نباید از دادهٔ آینده یا Cache کوتاه‌تر استفاده کند.
- این تعمیم هنوز فقط برای LEGACY است؛ ATR، MDF، Range Fraction و SMC در این مدل علّی نیستند.

### ۲.۳ مرز چپ و گسترش تطبیقی Context

- ساختار ناقص در ابتدای تاریخچه باید `LEFT_BOUNDARY_INCOMPLETE` بگیرد؛ Parent ناقص نباید Confirmed تلقی شود.
- Root fingerprint فقط وقتی معتبر است که تمام Legهای کامل Root تأیید شده باشند.
- پذیرش Context به دو انتقال متوالی با Snapshot انتهایی ثابت و fingerprint یکسان نیاز دارد.
- Timeout، Resource exhaustion، Root تغییرکرده، Root unresolved یا boundary incomplete، زنجیرهٔ پایداری را Reset می‌کند.
- در شاخهٔ پژوهشی، ABI `0x0002000A` و API درخواست Context اضافه شد؛ میزبان MQL5 پژوهشی از تاریخ پیشنهادی شروع زودتر برای `CopyRates` تاریخ‌محور استفاده می‌کند و Trade flags را تا پذیرش Root پاک نگه می‌دارد.
- Build C++ پژوهشی و CTest برابر `6/6 PASS` بوده‌اند؛ MQL static scan برابر ۱۸ فایل و صفر مورد بوده است. بااین‌حال Windows/MSVC، MetaEditor و MT5 runtime برای ABI پژوهشی `0x0002000A` اجرا نشده‌اند. این شاخه MetaTrader-validated نیست.

## ۳. شواهد بازار پس از اصلاح

دادهٔ M15 از Hugging Face `CarlosSilva1/xauusd-ticks`، revision `d14fc64dc3b0452732e60662d94b500a6bb3d534` با مجوز اعلام‌شدهٔ CC-BY-4.0 استفاده شده است. فایل مادر شامل 118,272 کندل M15 مشتق‌شده از Tickهای مشاهده‌شده و SHA-256 برابر `6b33f21ac2ed8636eb40662c4e0eb33dbc6e15480ed1bcbdd061ba956f608c086` است. Snapshot تمام تست‌های اصلی `2026-05-18T00:00:00Z` بوده است. در ورودی‌ها کندل مصنوعی، resampling، interpolation یا gap-fill ساخته نشده؛ شکاف‌های واقعی حفظ شده‌اند.

### 6M با Parent-scoped Child و Parent confirmation

- 17,419 کندل شامل warm-up؛ SHA-256 ورودی: `7aacf05de9c5d25e69e69f1de1b72283f27042e7f5c9200ab492d862dc03e70e`.
- Runtime اولیه 34.659s؛ پس از Child swing cache برابر 15.77s (کاهش گزارش‌شده 54.5%)، با امضای ساختاری برابر.
- 957 Pivot؛ 955 تأییدشده با Metadata علّی؛ 123 Wave؛ 122 کامل؛ 7 Validated؛ 116 Provisional؛ 1 In-progress.
- Root منتخب 12 Leg کامل، 6 Validated و 6 unresolved؛ Count پذیرفته نشده است.

### 12M پس از زنجیرهٔ Performance optimization

- 29,429 کندل؛ SHA-256: `2d0368ff571a26d3a8a9715c3559938d03e53678f7b8b7e75405820656a4b36c`.
- یک اجرای بهینه‌شدهٔ کامل در 358.53s ثبت شد: `PROBE_COMPLETE`، Search/Validation کامل، `incomplete=0`، Budget Stop صفر.
- بهینه‌سازی Triangle terminal fast path + VUnchecked خروجی ۱٬۹۷۹ خط Engine را با baseline دقیقاً برابر نگه داشت؛ زمان ثبت‌شده حدود 347s.
- Sparse Table OHLC range index یک Replay کامل 315s داشت؛ تمام ۱٬۹۷۷ خط Engine غیر-footer با اجرای مرجع برابر بود. CTest برابر 6/6 و Foundation PASS بودند.
- Pivot Lookup Cache در یک جفت اجرای مستقل روی همان ورودی/تنظیمات، baseline=614.728s و cache=519.565s ثبت کرد؛ بهبود همان جفت 95.163s (15.48%) بود. تمام ۱٬۹۷۹ خط Engine بعد از نرمال‌سازی path/footer برابر بودند؛ Hash نرمال‌شده در هر دو `c025bfa40d21f1b51e1dc9bbff7570e763b7ed261bc02a827c3dfc00f917737e` بود. این جفت benchmark را نباید با زمان 315s شاخهٔ Sparse Table به‌عنوان یک جفت واحد مقایسه کرد.
- وضعیت ساختاری 12M: 1,955 Pivot؛ 1,951 تأییدشده با Metadata علّی کامل؛ 217 Wave؛ 216 کامل؛ 19 Validated؛ 198 Provisional؛ 1 In-progress. Root منتخب 17 Leg کامل، 10 Validated و 7 unresolved دارد: G2 A/C/E، G4 A/B/C و G5 W1. Root/Count همچنان OPEN است. Targets=0 و TradeAdvisor در Probe ساختاری عمداً خاموش بوده است.

### 24M

- 52,982 کندل؛ SHA-256: `2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff`.
- Warm-up از `2024-02-18`، شروع Analysis از `2024-05-18`، Snapshot انتهایی `2026-05-18`. تعداد گپ‌های مشاهده‌شدهٔ بالای 45 دقیقه 579 و بیشینهٔ گپ 263,700 ثانیه است؛ هیچ gap-fill یا bar مصنوعی انجام نشده است.
- آخرین اجرای Pivot Cache در سقف بیرونی 900 ثانیه با Exit=124 متوقف شد. RSS پایانی مشاهده‌شده حدود 163,688 KB و CPU حدود 99.9% بود. هیچ `SNAPSHOT`، `ENGINE_SUMMARY` یا `PROBE_COMPLETE` نداشت؛ وضعیت `INCOMPLETE_TIMEOUT` است، نه رد ساختار.
- لاگ 24M با SHA-256 برابر `49f53e3ffb7dccc82ed72c0b89240a519387b755df1bacbd58d6bf3f28176bc9` نگهداری می‌شود.

### Sideways Resolver Memo — وضعیت نهایی قابل اتکا

- پروفایل 15ثانیه‌ای تعداد 273,352 درخواست Sideways غیرترمینال را نشان داد که فقط 54,659 زوج یکتا بر اساس `(from,to,ledgerRevision)` داشتند؛ 218,693 تکرار، حدود 79.9%.
- Memo محلی SearchMode بر اساس `(from,to,PivotLedger revision,validation phase,parent index)` اضافه شد. فقط نتیجه‌های پایدارِ موجود در Resolver cache authoritative ذخیره می‌شوند؛ نتایج provisional و budget-dependent ذخیره نمی‌شوند؛ درخواست‌های terminal خارج از Memo هستند.
- Patch روی baseline شش‌Patchی تمیز replay شد؛ Release Build، CTest `6/6 PASS` و Foundation PASS ثبت شده‌اند.
- اجرای دقیق 12M در زمان نگارش گزارش شروع شده بود، اما پس از قطع محیط، لاگ و process در Workspace بعدی قابل بازیابی نبودند. **هیچ نتیجهٔ نهایی، PROBE_COMPLETE، برابری خروجی یا بهبود زمان برای Sideways Memo ادعا نمی‌شود.** وضعیت آن از نظر replay برابر `NOT VERIFIED / NOT ACCEPTED` است، نه PASS و نه رد ساختاری.
- Baseline پذیرش همان خروجی 12M برابر ۱٬۹۷۹ خط Engine و Hash نرمال‌شدهٔ `c025bfa40d21f1b51e1dc9bbff7570e763b7ed261bc02a827c3dfc00f917737e` است.

## ۴. معنای وضعیت Root refinement

`ATTEMPT_RESULT_NOT_SELECTED` به معنی نبود Root اولیه نیست. در این پیاده‌سازی، Root اولیه قبلاً انتخاب شده است؛ سپس تلاش دوم برای Refinement اجرا می‌شود، اما نتیجهٔ تلاش دوم جای Root قبلی را نمی‌گیرد. در گزارش‌ها باید این دو مجموعه شمارنده جدا بمانند:

- `rootRefinementCompletedLegs / rootRefinementValidatedLegs`
- `selectedRootCompletedLegs / selectedRootValidatedLegs`

برای قبول Count، همهٔ Legهای کامل Root منتخب باید تأیید شوند و fingerprint معتبر و غیرصفر در دو گسترش متوالی Context ثابت بماند.

## ۵. فایل‌ها و شواهد نگهداری‌شده در main

این commit اسناد و Patchهای قبلاً موجود در شاخهٔ پژوهشی را به main اضافه می‌کند تا Worklog اصلی و مواد قابل‌بازیابی در یک مرجع مرکزی نگهداری شوند:

- گزارش‌های Build replay، causal child، Child cache، execution resume، performance profiling، Triangle fast path، Sparse RMQ، Pivot Lookup Cache و Sideways Memo در `docs/`.
- Patch اصلی Causal LEGACY، Patch Child Cache، Patchهای profile/Triangle/Sparse Table، Pivot Lookup Cache و Sideways Memo در مسیرهای اصلی/ `research_artifacts/`.
- لاگ‌های Build/CTest/dry-run، manifest Hashها، فایل مشخصات ورودی 24M و لاگ Timeout در `evidence/` و `research_artifacts/`.
- گزارش‌های پیشین `WINDOW_SENSITIVITY_RCA_20261225_FA.md`، `WINDOW_CALIBRATION_ADAPTIVE_CONTEXT_RESEARCH_20261226_FA.md` و `CAUSAL_LEGACY_ALL_DEGREES_MQL_CONTEXT_HOST_20261226_FA.md` که از قبل در main بودند، حفظ شده‌اند و دوباره‌نویسی نشده‌اند.

فایل‌های Patch و گزارش‌های تاریخی به‌عنوان شواهد پژوهشی نگهداری می‌شوند؛ وجود آن‌ها به‌معنی ادغام در Production یا تأیید بازار نیست.

## ۶. ترتیب ادامه و معیارهای پذیرش

1. از ZIP رسمی v0.2.139 و زنجیرهٔ Patchهای دقیقاً نگهداری‌شده در main، یک extraction تمیز و قابل‌بازتولید بساز؛ قبل از اعمال هر Patch، Hash و dry-run آن را بررسی کن.
2. Sideways Memo را روی همان 12M input، همان Snapshot، همان تنظیمات LEGACY / 90D / Parent-scoped Child و resource caps صفر اجرا کن. اجرای آن فقط وقتی پذیرفته است که `PROBE_COMPLETE`، Search/Validation کامل، `incomplete=0`، Budget Stop صفر و برابری دقیق تمام خطوط Engine با baseline تأیید شود. زمان اجرا و Hash لاگ نیز ثبت شود. اگر برابری شکست خورد، Memo رد می‌شود و baseline قبلی حفظ می‌شود.
3. فقط بعد از پذیرش exact-output 12M، گلوگاه فعلی را در صورت نیاز با پروفایل همان binary بررسی و سپس 24M را اجرا کن. نسخهٔ 24M که قبلاً 900 ثانیه Timeout شده، بدون تشخیص گلوگاه نباید عیناً تکرار شود.
4. روی Contextهای بزرگ‌تر، Pivotهای مشترک، Degree، Parent/Child identity، Root، Anchor و boundary state را مقایسه کن. دو transition متوالی با fingerprint برابر و بدون Timeout/Resource exhaustion شرط پذیرش پایداری است.
5. هیچ Anchor/Candidate/Sub-test cap یا کاهش Degree scope برای سریع‌شدن اضافه نشود؛ Resource exhaustion باید صریح باشد. هیچ ساختار provisional/unconfirmed اجازهٔ ساخت Trade Setup اجرایی ندارد.
6. بعد از حل گیت Window/Count طبق ترتیب پذیرش Worklog مرکزی، Target/Projection/Trade Geometry و Reward/Risk روی چرخه‌های مستقل و دادهٔ واقعی تکمیل شود؛ سپس پوشش ساختاری قدیمی‌تر و MDF/ATR بلندمدت بررسی گردد. SMC وارد این تحلیل Elliott نمی‌شود و صرفاً می‌تواند بعداً برای تأیید ورود استفاده شود.
7. Parity سه‌پروفایلی، Smoke و Build/MetaEditor/MT5 gate تأییدشدهٔ v0.2.139 تکرار نشوند. ABI پژوهشی 0x0002000A نیز تا تکمیل پذیرش موتور و یک Release یکپارچه، Production محسوب نشود.

## ۷. نتیجه و محدودیت ادعا

علت حساسیت پنجره در سطح Swing threshold شناسایی شده و اصلاح Calibration علّی در شاخهٔ پژوهشی تا Child و تمام Degreeهای LEGACY پیاده‌سازی شده است. اما 6M/12M نشان می‌دهند تکمیل محاسبات به‌تنهایی Root/Count را نمی‌پذیرد؛ 12M هنوز هفت Leg unresolved دارد، 24M Timeout شده و Sideways Memo replay هنوز تأیید نشده است. بنابراین **مسئلهٔ Window/Root/Count هنوز حل‌شده اعلام نمی‌شود**. Release رسمی v0.2.139 / ABI 0x00020009 همچنان دست‌نخورده است.



## پیگیری اجرایی ۲۸ دسامبر ۲۰۲۶ — نتیجهٔ نهایی Replay دوازده‌ماهه

پس از بازیابی Source و زنجیرهٔ دقیق Patchها از GitHub، دو Build مستقل از یک Base ساخته شد: زنجیرهٔ شش-Patchی بدون Sideways Memo و همان زنجیره با Patch هفتم Memo. هر دو Build و CTest برابر ۶/۶ PASS شدند؛ Foundation test نیز PASS شد.

داده، Snapshot و تنظیمات کاملاً مشترک بودند: 29,429 کندل M15، SHA ورودی 2d0368ff571a26d3a8a9715c3559938d03e53678f7b8b7e75405820656a4b36c، Snapshot=2026-05-18T00:00:00Z، روش LEGACY، Calibration=90D، Parent-scoped Child، minSwingBars=2.5 و تمام Anchor/Candidate/Sub-test caps صفر.

**نتیجهٔ محاسباتی هر دو اجرا کامل بود:** PROBE_COMPLETE، Search و Validation کامل، incomplete=0 و Budget Stop=0. هر دو دقیقاً 1,955 Pivot، 217 Wave، 19 Validated، 198 Provisional و یک Wave در حال تشکیل داشتند. Root منتخب 17 Leg کامل، 10 Validated و 7 unresolved داشت؛ بنابراین Root/Count همچنان پذیرفته نیست.

**مقایسهٔ خروجی PASS شد:** دو فایل لاگ، هرکدام 735,774 بایت و 1,978 خط، با cmp دقیقاً یکسان بودند. SHA-256 هر دو برابر 7a42d176aa6ab9b596e3f570e9faf97839f046a91db3de1669b1157874b24289 است؛ SHA خطوط Engine=fa0d267910db49e90ff0d95858839a7f84d71c79e7c3d88e80e2cd32ff6ff49b.

**اما بهبود Performance تأیید نشد:** اجرای Memo برابر 481.677 ثانیه و baseline برابر 467.441 ثانیه بود؛ در همین جفت Memo حدود 3.05% کندتر شد. چون فقط یک جفت اجرا داریم، این را regression قطعی آماری نمی‌نامیم؛ نتیجهٔ معتبر این است که سود عملکردی Demonstrated نیست. پس Memo برای اجرای 24M یا ادغام Production پذیرفته نمی‌شود و فقط به‌عنوان Patch پژوهشی/سابقه در main حفظ خواهد شد.

یک اختلاف با گزارش تاریخی قبلی نیز ثبت شود: گزارش پیشین Hash نرمال‌شدهٔ c025bfa40d21f1b51e1dc9bbff7570e763b7ed261bc02a827c3dfc00f917737e و 1,979 Engine lines را ذکر کرده، اما لاگ کامل آن اجرا پس از reset قابل بازیابی نبود. دو اجرای تازه هر دو 1,975 Engine lines دارند و به‌طور مستقیم با یکدیگر byte-identical هستند. Hash تاریخی بدون شواهد کامل قبلی جایگزین یا به‌زور با نتیجهٔ جدید برابر فرض نمی‌شود.

### تصمیم
- Sideways Memo: Build/Test PASS و exact-output PASS؛ Performance improvement NOT DEMONSTRATED؛ برای 24M و Production فعلاً رد/غیرقابل‌قبول از منظر Performance.
- گام بعد: Profiling تازه روی baseline شش-Patchی بدون Memo؛ تشخیص گلوگاه غالب پس از Pivot Lookup Cache و Sparse RMQ؛ بعد از بهینه‌سازی معنادار با exact-output، اجرای 24M.
- نتیجهٔ این Probe ساختاری است؛ TradeAdvisor خاموش بوده و Root هنوز هفت Leg unresolved دارد. هیچ مجوز Trade یا پذیرش Window/Count از این اجرا صادر نشده است.

جزئیات قابل‌ماشین‌خوانی در evidence/SIDEWAYS_MEMO_12M_PAIRED_REPLAY_20261228.json و Worklog شاخهٔ اصلی main ثبت شده است.
