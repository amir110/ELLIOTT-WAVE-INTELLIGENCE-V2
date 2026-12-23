# راهنمای نگهداری دادهٔ Tick عمومی XAUUSD در GitHub

## تصمیم نهایی: GitHub Release Assets

برای این Snapshot عمومی Hugging Face، نگهداری نسخهٔ ثابت در همان مخزن پروژه انتخاب شد؛ اما فایل‌های خام وارد Git source history نشدند. محل ماندگار آن‌ها GitHub Release Assets است.

Release منتشرشده:
https://github.com/amir110/ELLIOTT-WAVE-INTELLIGENCE-V2/releases/tag/hf-xauusd-ticks-2021-2026-v1

- Tag: `hf-xauusd-ticks-2021-2026-v1`
- Release ID: `494608222`
- Published: 2026-12-23T13:17:11Z
- 10 ZIP shards + 1 SHA-256 inventory = 11 assets
- همهٔ 11 دارایی state=uploaded دارند.
- SHA-256 هر 10 ZIP با Manifest ثابت و Hashهای محلی برابر است.
- پس از تأیید Release، تمام 12 Actions artifact موقت حذف شدند؛ شمار artifactهای Actions اکنون صفر است.

## چرا Release، نه Git history یا Actions artifacts؟

- مجموع Parquet خام حدود 2.65GB است. قرار دادن چنین حجمی در Git source history، clone و نگهداری نسخه‌های پروژه را بی‌جهت سنگین می‌کند.
- هر 10 shard جداگانه زیر 2GiB هستند و می‌توانند به‌عنوان Release Asset نگهداری شوند.
- Actions artifacts برای انتقال/CI استفاده شدند؛ در مخزن عمومی تاریخ انقضای آن‌ها حداکثر 90 روز است و برای نگهداری بلندمدت مناسب نیستند.
- فایل‌های خام در Git commit یا branch عادی قرار نگرفته‌اند؛ فقط Manifest و اسناد پژوهش در Git نگهداری می‌شوند.

## منبع و attribution

Dataset: https://huggingface.co/datasets/CarlosSilva1/xauusd-ticks  
Attribution: CarlosSilva1  
License declared by dataset card: CC-BY-4.0  
License: https://creativecommons.org/licenses/by/4.0/  
Pinned revision: `d14fc64dc3b0452732e60662d94b500a6bb3d534`

Release notes include the dataset title and source URL, attribution, CC-BY-4.0 link, exact revision, statement that original Parquet content was repackaged byte-for-byte inside ZIPs, and note that the public aggregated feed is not the user's MT5 broker.

## داده و یکپارچگی

- 286,823,542 Tick rows
- 174 Parquet partitions
- 2,652,343,193 Parquet bytes
- UTC: 2021-05-24T00:00:00.256Z تا 2026-05-22T20:59:59.132Z
- Bid/Ask prices and Bid/Ask volumes
- Point used for validation: 0.001 / 3 digits

Inventory:
`EWTargetCoverage/HF_XAUUSD_PUBLIC_DATA/HF_XAUUSD_RAW_SHARD_MANIFEST_20261223.json`

Do not replace an existing shard under the same name. A dataset update must use a new source revision, new manifest and new Release tag.
