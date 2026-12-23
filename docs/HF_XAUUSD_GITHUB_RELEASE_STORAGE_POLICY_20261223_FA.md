# راهنمای نگهداری دادهٔ Tick عمومی XAUUSD در GitHub

## پیشنهاد ذخیره‌سازی

برای این Snapshot عمومی Hugging Face، نگهداری یک نسخهٔ دقیق و ثابت در همان مخزن پروژه مفید است: دسترسی پایدار، checksum قابل راستی‌آزمایی، attribution و استفادهٔ دوباره در آزمایش‌ها.

اما فایل‌های خام نباید وارد Git source history شوند:
- مجموع دادهٔ Parquet حدود 2.65GB است.
- GitHub به فایل‌های Git عادی بالای 100MiB اجازه نمی‌دهد و بالای 50MiB هشدار می‌دهد.
- مخزن‌های کوچک سریع‌تر clone و نگهداری می‌شوند؛ GitHub ایده‌آل را زیر 1GB و کمتر از 5GB را قویاً توصیه می‌کند.

مسیر منتخب: **GitHub Release Assets** در همین مخزن عمومی. این فایل‌ها از Git history جدا هستند و برای توزیع باینری‌های حجیم طراحی شده‌اند. هر Release asset باید زیر 2GiB باشد؛ مجموع اندازهٔ Release محدودیت ثابت ندارد. ده shard فعلی (حدود 166 تا 288MB) هر کدام در این حد جا می‌شوند.

GitHub Actions artifacts تنها برای انتقال/CI مناسب‌اند، نه مرجع نگهداری دائمی: برای مخزن عمومی retention بین 1 تا 90 روز است؛ artifactهای فعلی raw تا 2027-03-23 و فایل‌های کمکی تا 2026-12-30 expiry دارند.

## منبع و attribution

Dataset: https://huggingface.co/datasets/CarlosSilva1/xauusd-ticks
Author/owner shown on source: CarlosSilva1
Dataset card license declaration: CC-BY-4.0
Pinned revision: d14fc64dc3b0452732e60662d94b500a6bb3d534

Release notes should include:
- Dataset title and source URL.
- CarlosSilva1 as dataset attribution.
- CC-BY-4.0 link: https://creativecommons.org/licenses/by/4.0/
- Exact immutable revision above.
- Statement that raw Parquet partitions are redistributed unchanged inside ZIP shards; only archive packaging/manifests are added by this project.
- A note that this is a public aggregated feed, not the user's broker history.

## Files and integrity

Ten shard ZIPs, 174 original Parquet files, 286,823,542 Tick rows, 2,652,343,193 Parquet bytes. Their exact sizes and SHA-256 values are maintained in:
`EWTargetCoverage/HF_XAUUSD_PUBLIC_DATA/HF_XAUUSD_RAW_SHARD_MANIFEST_20261223.json`

Do not replace an existing shard under the same name. A dataset update must use a new revision identifier, a new manifest and a new release tag.

## Current status (2026-12-23)

The ten raw shard artifacts exist in GitHub Actions but are temporary, expiring 2027-03-23. The two temporary download workflows have been removed. No Release asset release has yet been created. Therefore long-term GitHub Release retention is recommended but not yet completed.
