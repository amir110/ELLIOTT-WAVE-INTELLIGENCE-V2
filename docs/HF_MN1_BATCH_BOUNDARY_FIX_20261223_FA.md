# MN1 streaming boundary fix — 2026-12-23

The real May-2021 Hugging Face Parquet partition (1,156,740 observed ticks) showed that a calendar month spanning multiple 250,000-row batches could be emitted before the next month bucket was observed. The converter previously emitted a pending MN1 bucket even when the new batch contained no later bucket.

The pending bucket is now kept open and merged until a later calendar-month bucket is observed. A real-data regression test was added at scripts/tests/test_hf_mn1_batch_boundary.py. It asserts exactly one May-2021 MN1 bar at timestamp 1619827200000.

Result: REAL_MAY_2021_MN1_BATCH_BOUNDARY_PASS ticks=1156740 bars=1.

Only the Python data converter/test changed. C++ production source, MQL5 source, ABI 0x00020008 and source_reference are unchanged.
