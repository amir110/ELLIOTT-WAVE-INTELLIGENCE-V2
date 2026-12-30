# زیرساخت Trace هدفمند Root / Count Lineage — ۳۰ دسامبر ۲۰۲۶

## تصمیم و دامنه

بر مبنای Full Return جدید و RCA ثبت‌شده، گام بعد اجرای ماتریس Lookback یا تکرار Full نیست. Trace باید روی سه Parent/Segment مشخص‌شده از همان Snapshot و همان CSV بیست‌وچهارماهه محدود شود:

| هدف | بازهٔ Bar | تفسیر اولیه از Source |
|---|---:|---|
| G3_RUNNING_TRIANGLE_PARENT | 43953–47237 | Running Triangle؛ اجزای A/C/E دارای Resolver status unresolved |
| G5_CORRECTION_PARENT | 51101–52125 | Parent اصلاحی A/B/C؛ ماسک خروجی سه جزء از Parent به ارث می‌رسد |
| G6_IN_PROGRESS_IMPULSE_PARENT | 52125–52944 | Parent Impulse در حال تشکیل؛ W1 جزء تکمیل‌شده داخل Parent ناقص است |

این تفسیرها از Source و Full Return استخراج شده‌اند؛ Trace مستقیم resolver هنوز اجرا نشده و نباید به‌عنوان علت نهایی failure گزارش شوند.

## پیاده‌سازی تشخیصی

Patch پژوهشی مستقل، Trace اختیاری و محدودی را اضافه می‌کند که فقط هنگام فعال‌سازی CLI روی بازه‌های هدف ثبت می‌شود. در هر session این موارد ثبت می‌شوند:

- شناسهٔ Parent، گروه/درجه، فاز Validation، نوع Pattern، نقش جزء، برچسب و بازهٔ کندلی؛
- Candidateهای ورودی/خروجی و وضعیت ساختاری، reason mask و توالی بازگشتی؛
- درخواست‌های ResolveSub در عمق‌های تو‌در‌تو، Parent/Child identity، policy status/reason، Resolver raw/final status؛
- cache path، fingerprint، نتیجهٔ cache و provisional cache، شمارنده‌های validation/cache و تغییرات آن‌ها؛
- علت تبدیل وضعیت Resolver به `CANDIDATE_UNRESOLVED`، در صورت رخ‌دادن آن در همان مسیر.

Trace در بافر مستقل ذخیره می‌شود و از `pivotMergeTraceEnabled_` استفاده نمی‌کند؛ بنابراین فعال‌سازی آن مسیر cache کالیبراسیون علّی فرزندان را خاموش نمی‌کند. سقف 16,384 فقط برای تعداد خطوط ذخیره‌شدهٔ Trace است و هیچ محدودیتی بر جست‌وجو، Anchor، Candidate یا Validation اعمال نمی‌کند. تعداد خطوط حذف‌شده نیز گزارش می‌شود.

گزینهٔ اختیاری `--root-lineage-trace-stop-after-targets` پس از آنکه تمام Parentهای هدف در جریان جست‌وجو مشاهده و sessionهای آن‌ها ثبت شدند، Probe را با وضعیت صریح `ROOT_LINEAGE_TRACE_EARLY_STOP` متوقف می‌کند. خروجی این حالت عمداً `complete=0`، فاقد Root acceptance و غیرقابل‌استفاده برای پذیرش Full است. این یک توقف تشخیصی است، نه یک نتیجهٔ Search کامل.

## اعتبارسنجی محلی کد

- Patch بر درخت دقیق post-Patch-11 که از Kit اصلاح‌شده بازیابی و ساخته شد، با `patch --dry-run --fuzz=0` و Apply سخت‌گیرانه موفق شد.
- شش فایل خروجی پس از Apply، byte-identical با Source کامپایل‌شده بودند.
- Release CMake build برای `ew_legacy_real_market_tests` و `ew_target_coverage_probe` موفق شد.
- CTest: `6/6 PASS`.
- آزمون واقعی بازار: `REAL_MARKET_ONLY: PASS checks=272` روی Fixture موجود 82-bar.
- آزمون جدید حالت Early-Stop بررسی می‌کند که خروجی با `ROOT_LINEAGE_TRACE_EARLY_STOP` و `complete=false` برگردد و هیچ Waveی به‌عنوان Root پذیرفته‌شده صادر نشود.

این شواهد، Build و رفتار کنترل‌شدهٔ زیرساخت Trace را تأیید می‌کنند؛ به‌تنهایی تکمیل Trace روی M15/24M را تأیید نمی‌کنند.

## وضعیت اجرای Trace روی دادهٔ 24M

CSV دقیق گزارش از آرشیو شواهد موجود بازیابی شد و SHA-256 آن با Return برابر است:

`2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff`

فرمان هدفمند با هر سه Parent و گزینهٔ Early-Stop در محیط اجرای این نوبت آغاز/آزمایش شد، اما اجرای کامل به‌دلیل سقف زمانی اجرای فرمان در این محیط خاتمه پیدا نکرد و Trace نهاییِ این سه Parent تولید نشد. بنابراین:

- وضعیت Trace واقعی 24M: **NOT COMPLETED / NO TRACE RESULT**.
- کاربر برای اجرای Full چندساعتهٔ دیگری درخواست نشده است.
- قابلیت Early-Stop برای Fixture تست شده؛ رسیدن به هر سه بازه در جست‌وجوی واقعی 24M و زمان موردنیاز هنوز اثبات نشده است.
- تا ثبت Trace مستقیم، نتیجهٔ Source-level دربارهٔ G3/G5/G6 فقط فرضیهٔ تشخیصی مستند است؛ هیچ threshold، قانون Elliott، Ranking یا Root-selection policy نباید برای تغییر وضعیت r16 دست‌کاری شود.

## Patch و بازتولید

فایل در مخزن:

`research_artifacts/ROOT_LINEAGE_TARGETED_TRACE_20261230.patch.gz.base64`

- Git blob SHA فایل Base64: `d10801e28d5c78efa38757078ff516af3dc2a47d`
- SHA-256 Patch بازشده: `9b6e3cc0eca3d5a6132276e24c39ac2a2f4c8dfd10628ecfccc81e983656a4c1`
- SHA-256 فایل gzip: `5ce48072a552fd3bb4dc65cbbaf83b98057254547634116152d94ce59384481c`

ابتدا فایل را از Base64 و gzip خارج کنید:

```bash
base64 -d research_artifacts/ROOT_LINEAGE_TARGETED_TRACE_20261230.patch.gz.base64 \
  | gzip -dc > /tmp/ROOT_LINEAGE_TARGETED_TRACE_20261230.patch
```

سپس از ریشهٔ درخت Source دقیق post-Patch-11، با همان مسیر نسبی Headerهای Patch:

```bash
patch --dry-run --batch --fuzz=0 -p2 -d "$SRC" \
  < /tmp/ROOT_LINEAGE_TARGETED_TRACE_20261230.patch
patch --batch --fuzz=0 -p2 -d "$SRC" \
  < /tmp/ROOT_LINEAGE_TARGETED_TRACE_20261230.patch
cmake -S "$SRC" -B "$BUILD" -DCMAKE_BUILD_TYPE=Release
cmake --build "$BUILD" --target ew_legacy_real_market_tests ew_target_coverage_probe -j1
ctest --test-dir "$BUILD" --output-on-failure
```

برای اجرای Trace، آرگومان‌های پایهٔ همان Full استفاده می‌شوند و این گزینه‌ها به فرمان اضافه می‌شوند:

```bash
--root-lineage-trace G3_RUNNING_TRIANGLE_PARENT:43953:47237 \
--root-lineage-trace G5_CORRECTION_PARENT:51101:52125 \
--root-lineage-trace G6_IN_PROGRESS_IMPULSE_PARENT:52125:52944 \
--root-lineage-trace-stop-after-targets
```

Patch به درخت دقیق post-Patch-11 وابسته است. ZIP پایهٔ Source و Kit کامل هنوز به‌عنوان Release asset مستقل در GitHub ذخیره نشده‌اند؛ بنابراین وجود Patch در مخزن به‌تنهایی به معنی بستهٔ کاملاً مستقل و قابل‌بازتولید نیست.

## مرز آثار و پذیرش

- فقط شش فایل Source تشخیصی در کپی پژوهشی تغییر کرده‌اند؛ ABI و Release رسمی `v0.2.139 / 0x00020009` دست‌نخورده‌اند.
- هیچ تغییری در قوانین/اعتبارسنجی Elliott، Search ranking، Root selection، budget، داده یا منطق معامله انجام نشده است.
- DLL، MetaEditor، MT5 runtime و Parity gate تأییدشده تکرار نشده‌اند.
- Root / Count Lineage acceptance همچنان **OPEN** است.
- Target / Projection و Trade Geometry طبق اولویت Worklog مراحل بعدی هستند؛ این Trace آن گیت‌ها را جایگزین نمی‌کند.
