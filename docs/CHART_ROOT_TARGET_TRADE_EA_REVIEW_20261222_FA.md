# بررسی چارت، Target، Trade و EA — ۲۲ دسامبر ۲۰۲۶

گزارش کامل و لاگ‌های آزمون در بستهٔ تحویل همین تاریخ و فایل‌های Library ذخیره شده‌اند. این گزارش خلاصهٔ یافته‌های مهم است.

## ورودی‌های بازار

داده‌ها CSV خام MT5 Broker هستند؛ بدون دادهٔ مصنوعی، resampling، interpolation یا gap-fill.

- XAUUSD M5: 139,357 rows؛ تا 2026-12-18 13:30 broker-server time؛ SHA-256: bc1d58d10d9d3391333c662b6b6c56005af42494be94cef28c3111f9ff62a8eb.
- XAUUSD M15: 46,504 rows؛ تا 2026-12-18 13:15 broker-server time؛ SHA-256: 5d8bf040ef12c0f030dffc223515816293f645a3dafa4b85447a6e1ab481e499.

## نتایج Target و Trade

Sweep بیست‌ویک Snapshot با گام ۳۰ روز و Warm-up برابر ۱۲۰ روز:

| روش / ورودی | Snapshot کامل | Snapshot دارای Target | Target records | Trade available | Trade valid |
|---|---:|---:|---:|---:|---:|
| M15 LEGACY | 21/21 | 3 | 12 | 5 | 1 |
| M15 RANGE_FRACTION | 21/21 | 2 | 8 | 2 | 1 |
| M5 LEGACY، آخرین ۱۲۰ روز | 4/4 | 0 | 0 | 0 | 0 |

در M15/LEGACY، ۷ مورد از ۱۲ Target یک قیمت واقعی در محدودهٔ تلورانس داشتند و ۵ مورد به‌درستی به شکل Projection باقی ماندند. در انتهای تاریخچهٔ موجود (۱۸ دسامبر)، Trade Advisor یک SELL LIMIT معتبر در وضعیت Pending ساخت: Entry 4163.9742، Stop 4703.5072، TP1 3037.7846، TP2 2499.8919، TP3 1823.7705، RR1 2.087 و RR2 3.084. این Setup تاریخی است و سفارش EA اجرا نشده است.

LogScale tolerance بازبینی شد: طول لگ مرجع نیز در مختصات لگاریتمی است؛ بنابراین شرط فاصلهٔ log-price با یک درصد از طول log-leg هم‌واحد است. هشدار قبلی دربارهٔ ناسازگاری واحدها درست نبود. تست رگرسیون برای in-tolerance / out-of-tolerance اضافه شد.

## Competing Root و Renderer

Indicator اکنون COMPETING_ROOT را مستقل از ALTERNATE رسم می‌کند؛ Root challenger دارای رنگ/برچسب جدا و Anchor tooltip است و زیر draw cap اولویت دارد. در replay آخرین ۱۶۰۰ کندل CSV، M15 دارای ۱۴ Seed یک‌پیوتی و M5 دارای ۵۹ Seed یک‌پیوتی و ۴۳ زوج Pivot متوالی روی یک کندل بود. زوج هم‌زمان به Count زمان‌مند تبدیل نمی‌شود.

## MDF و EA

MDF اکنون از monotonic window deques، stable canonical sort، indexed cluster/pivot lookup و cache بازهٔ دقیق در هر Analyze استفاده می‌کند. خروجی Probe در Baseline/Candidate روی ۱۶۰۰ کندل خام M5 و M15 بایت‌به‌بایت برابر بود. اجرای MDF بزرگ با maxSubTests=3000 صریحاً INCOMPLETE است و Trade را مسدود نگه می‌دارد؛ اجرای exhaustive بزرگ هنوز گلوگاه Child Hierarchy دارد.

EA اصلاح شد تا تحلیل MTF را در هر کندل HTF فقط یک بار انجام دهد، همهٔ HTFهای فعال را در مجوز معامله بررسی کند و کلید هندسهٔ سفارش را از کلید بازاریابی مجدد Setup جدا کند تا تغییر status/progress/MTF موجب سفارش تکراری نشود. Trading در پیش‌فرض خاموش است.

## آزمون و تحویل

- GCC Release build: PASS.
- CTest: 3/3 PASS.
- Foundation و Alternate Count model tests: PASS.
- MQL5 static delimiter scan: 28 files PASS؛ BOM تکراری وجود ندارد.
- 16 فایل source_reference بدون تغییر.
- ABI ثابت: 0x00020008.
- Parity suite سه‌تایم‌فریمی تکرار نشد؛ Smoke Test تکراری و Project-wide ASan/UBSan نیز ادعا نمی‌شود.
- سورس جدید Indicator/EA/C++ نیازمند Windows x64 build و MetaEditor compile مجدد است؛ تأیید کاربر مربوط به بستهٔ قبلی بود.

دفتر کار اصلی: PROJECT_WORKLOG.md
