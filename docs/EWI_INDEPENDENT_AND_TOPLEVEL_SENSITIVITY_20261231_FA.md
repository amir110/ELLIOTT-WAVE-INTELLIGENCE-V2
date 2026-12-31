# سنجش کف کالیبراسیون روی گروه‌های مستقل و Pivotهای Top — ۳۱ دسامبر ۲۰۲۶

## هدف و محدوده
این مرحله دو کنترل مکمل را به counterfactual قبلی اضافه می‌کند:
1. سه گروه کامل و قبلاً معتبر از Full Return با مقادیر minSwingBars برابر 2.5، 1.5 و 1.0 دوباره از مسیر TraceFocusedParent بررسی شدند.
2. دنبالهٔ کامل Swingهای Top از OHLC با توابع causal LEGACY بازسازی شد تا اثر کف بر Pivotهای اصلی و مرزهای Root سنجیده شود.

این‌ها Focused replay و بازسازی Swing هستند؛ Full Analysis جدید، Full 24M، Root promotion یا تغییر Production نیستند.

## ورودی‌های ثابت
- XAUUSD M15 CSV SHA-256: 2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff
- Full Return/Pivot Ledger SHA-256: 6889d5c5899ff2e7ba1f80a1feab8a38b6a6dcd2daec5c2f3fd6446705037b95
- Source snapshot SHA-256: ade1ba223eeecd04a68f149c4325d0629e2f2edf64461d82d5b5886afe4e39af
- تعداد کندل‌ها: 52,982
- تنظیمات ثابت: subSens=0.16، topSens=0.10، useLog=true، calibration window=90 days؛ فقط minSwingBars تغییر کرد.
- Parent pivots با completeWindow=1 و lookaheadBars=0 کنترل شدند.

## گروه‌های مستقل
| گروه | نوع | Pivot bars | وضعیت در Full Return |
|---|---|---|---|
| G1 | Zigzag | 27712, 28379, 28691, 29275 | 3/3 موج معتبر |
| G2 | Impulse | 29275, 31266, 32168, 39588, 41745, 43953 | 5/5 موج معتبر |
| G4 | Running Flat | 47237, 48038, 49422, 51101 | 3/3 موج معتبر |

این گروه‌ها از Parentهای unresolved در G3/G5/G6 جدا هستند. اعتبار آن‌ها به معنی پذیرفته‌شدن Root-refinement attempt که در Full Return با ATTEMPT_RESULT_NOT_SELECTED مشخص شده نیست.

## وضعیت Parent و زیرموج‌ها
در هر سه کف، هر سه Parent status=1 داشتند و تمام یازده زیرموج مستقیم structureValidated=true بودند:
- G1 Zigzag: سه زیرموج معتبر در هر سه کف؛ variant=2 ثابت.
- G2 Impulse: پنج زیرموج معتبر در هر سه کف؛ variant=0 ثابت.
- G4 Running Flat: سه زیرموج معتبر در هر سه کف؛ variant=2 ثابت.

## رشد و پایداری Alternateها
SIDEWAYS_TRIANGLE_PROBE از Alternateهای عادی کنار گذاشته شد. هندسه‌ها با fingerprint شامل role، بازه، kind، diagonal، تعداد نقاط، variant، patternBit و توالی دقیق Pivotها یکتا شدند.

| شاخص | کف 2.5 | کف 1.5 | کف 1.0 |
|---|---:|---:|---:|
| Alternate records | 1,204 | 1,978 | 2,388 |
| هندسهٔ مستقل | 607 | 831 | 878 |
| هندسهٔ مستقل معتبر در سطح ساختار | 594 | 822 | 872 |
| درخواست زیرساختاری | 21,722 | 35,412 | 43,336 |
| ساخت Swing | 1,795 | 2,479 | 2,754 |
| Validation candidate records | 4,559 | 8,032 | 10,004 |
| زمان اجرای سه گروه | 1.54 s | 2.16 s | 3.18 s |

از کف 2.5 به 1.5، هندسه‌های مستقل 36.9% افزایش یافتند و درخواست‌های child حدود 63.0% بیشتر شدند. از 1.5 به 1.0، هندسه‌های مستقل فقط 5.7% افزایش یافتند، در حالی که درخواست‌های child حدود 22.4% بیشتر شدند. این نشانهٔ بازده نزولی 1.0 در این مجموعه است.

سهم هندسه‌های مستقل با structureValidated=1 به‌ترتیب 97.9%، 98.9% و 99.3% بود. این فقط اعتبار محلی Candidate در این سه Parent است؛ معادل صحت count، degree یا Root نیست.

### حفظ هویت هندسه‌ها
Retention هندسه‌های دقیق کف قبلی که در کف بعدی نیز با همان fingerprint باقی ماندند:

| گروه | 2.5 به 1.5 | 1.5 به 1.0 | 2.5 به 1.0 |
|---|---:|---:|---:|
| G1 Zigzag | 87.7% | 77.4% | 70.1% |
| G2 Impulse | 72.1% | 89.2% | 64.8% |
| G4 Running Flat | 67.0% | 98.1% | 68.8% |

پس Parent validation در این سه گروه پایدار است، اما فضای Alternate داخلی کاملاً ثابت نیست.

## بازسازی Swingهای Top
Runner دوم توابع EWFindFirstCausalLegacySwing و EWBuildCausalLegacySwings را با topSens=0.10، پنجرهٔ 90 روزه و OHLC اصلی فراخوانی کرد.

- در کف پایهٔ 2.5، هر 276 Pivot ذخیره‌شده در Full Return از نظر bar، قیمت، سمت و زمان تأیید دقیقاً بازتولید شد.
- در کف 1.5 و 1.0 نیز همان 276 Pivot بدون حذف، اضافه یا اختلاف زمان تأیید بازسازی شدند.
- هر 21 مرز Root در هر سه مقدار حفظ شدند.
- 47,104 کندل دارای پروفایل کالیبراسیون آماده بودند؛ در هیچ‌کدام کف بر topSens × windowRange غلبه نکرد.
- کمترین نسبت topSens × windowRange / averageLogRange برابر 4.55351 بود. بنابراین کف حتی در مقدار 2.5 در مسیر Top فعال نبود.

در این Snapshot تغییر کف، دنبالهٔ Top Pivotها را تغییر نداد؛ اثر اندازه‌گیری‌شده در Resolver زیرموج‌ها و فضای Alternateهاست.

## جمع‌بندی
1. 276/276 Pivot اصلی و 21/21 مرز Root در هر سه کف ثابت ماندند.
2. سه گروه مستقل Zigzag، Impulse و Running Flat با تمام 11 زیرموج مستقیم در هر سه مقدار معتبر ماندند.
3. مقدار 1.5 نسبت به 2.5 Alternateهای مستقل بیشتری تولید می‌کند؛ مقدار 1.0 در برابر 1.5 فقط 5.7% هندسهٔ تازه می‌افزاید اما درخواست‌های child را 22.4% زیاد می‌کند.
4. هویت بعضی Alternateها تغییر می‌کند؛ اعتبار محلی به‌تنهایی معیار انتخاب کف یا count نیست.
5. 1.5 فقط گزینهٔ پژوهشی مناسب‌تری برای مرحلهٔ بعد است. 2.5 baseline رسمی باقی می‌ماند؛ هیچ تنظیم Production تغییر نمی‌کند.

## وضعیت پذیرش
- کامپایل دو Runner پژوهشی: PASS.
- سه replay روی گروه‌های Parent مستقل: کامل.
- سه بازسازی Top Swing روی 52,982 کندل: کامل.
- بازتولید baseline: 276/276 دقیق.
- مرزهای Root: 21/21 دقیق در هر سه مقدار.
- Full Analysis/Full 24M، CTest، Parity، MT5، Release و ABI gate اجرا نشدند.
- Root کلی همچنان 13/20 معتبر و 7 unresolved است؛ Count Lineage باز است.

کد Runnerها، شش لاگ و manifest در آرشیو EWI_INDEPENDENT_ROOT_SENSITIVITY_TRACE_20261231.zip نگهداری شده‌اند. Hashها در فایل نتایج پژوهشی ثبت شده‌اند.