# ELLIOTT WAVE INTELLIGENCE V2 — Project Work Log

> Central, append-only working record. Update this file after every meaningful action, decision, test, delivery, or repository change. Do not overwrite historical findings; append dated entries and correct mistakes with an explicit correction note.

## 1. Project identity and purpose

- Project: **ELLIOTT WAVE INTELLIGENCE V2**.
- Current engineering activity: migrating the engine from the original MQL5 implementation to C++ and checking behavioral parity between the two engines.
- Profitability remains the ultimate practical criterion, while Elliott Wave structural correctness remains mandatory.
- The current parity work must distinguish structural equivalence from mere matching counters. A PASS must not be declared while required validation is incomplete.

## 2. Authoritative versions — preserve

The user explicitly designated these two versions as the only versions to retain:

1. **Original MQL5 project:** version **1.70.14**. This is the source/reference implementation for the C++ migration.
2. **Last package delivered to the user:** `ElliottWave_MQL5_v1.70.14_CPP_Migration_v0.2.1.zip`.

Important:
- The delivered ZIP is an artifact delivered to the user; it was not present in the GitHub repository inventory checked on 2026-12-13.
- The original MQL5 source tree was also not present in the GitHub repository inventory checked on 2026-12-13.
- Do not delete, rename, rewrite, or replace either authoritative version.
- Do not assume that a similarly named package is identical. Preserve the exact delivered package and original MQL5 1.70.14.
- No obsolete version package/source was identified in the repository inventory on 2026-12-13; therefore no version files were deleted in that cleanup pass.

## 3. Preservation rules

The following are **not cleanup targets** and must be retained unless the user explicitly authorizes otherwise:

- Architecture, technical design, implementation-plan, Elliott Wave theory, pivot/swing, Fibonacci, and other project reference documents.
- Research notes and documents intentionally reserved for later review.
- Original parity logs, diagnostic traces, test inputs, and test reports, including failed, incomplete, or superseded runs. They are evidence and must not be silently removed or edited.
- The original MQL5 1.70.14 and the exact delivered migration ZIP.
- Any file whose role/version cannot be established confidently. Mark it for review instead of deleting it.

## 4. Repository inventory — checked 2026-12-13

Repository: `amir110/ELLIOTT-WAVE-INTELLIGENCE-V2`  
Branch inspected: `main`  
Branch head at inspection: `3199a222a3f4e0818478c6c3e8c9c010375d0d54`  
Branches visible: `main` only.  
GitHub Releases endpoint: no releases returned.

The recursive repository tree contained 15 entries: one attributes file, 14 log files, and no source-code packages, MQL5 source tree, ZIP archives, or project reference documents.

### Root-level files

| File | Treatment |
|---|---|
| `.gitattributes` | Preserve |
| `EWCoreParityTest.log` | Preserve original log |
| `EWCoreParityTest_XAUUSD_H1_20261211_153207_5600625.log` | Preserve |
| `EWCoreParityTest_XAUUSD_H1_20261211_155449_6962625.log` | Preserve |
| `EWCoreParityTest_XAUUSD_H1_20261211_172324_12277343.log` | Preserve |
| `EWCoreParityTest_XAUUSD_H1_20261211_175038_13911671.log` | Preserve |
| `EWCoreParityTest_XAUUSD_H1_20261211_193620_20253671.log` | Preserve |
| `EWCoreParityTest_XAUUSD_H1_20261212_121943_80456312.log` | Preserve |

### Multi-timeframe test folder

Folder: `EWCoreParityTest_XAUUSD_MN1_W1_H4_M30_M15_M5/`

All seven logs below are preserved, unchanged:

| Timeframe | File |
|---|---|
| D1 | `EWCoreParityTest_XAUUSD_D1_20261213_125545_169017968.log` |
| H4 | `EWCoreParityTest_XAUUSD_H4_20261213_125531_169004546.log` |
| M15 | `EWCoreParityTest_XAUUSD_M15_20261213_125443_168956562.log` |
| M30 | `EWCoreParityTest_XAUUSD_M30_20261213_125517_168990187.log` |
| M5 | `EWCoreParityTest_XAUUSD_M5_20261213_125504_168977437.log` |
| MN1 | `EWCoreParityTest_XAUUSD_MN1_20261213_125603_169036218.log` |
| W1 | `EWCoreParityTest_XAUUSD_W1_20261213_125553_169025796.log` |

The folder name mentions MN1, W1, H4, M30, M15, M5; the actual current set also includes D1. Preserve the folder and all seven files.

### Cleanup result

- Repository-wide recursive tree inspection completed.
- No extra version folders, MQL5 source packages, ZIP archives, or duplicate project versions were found in this repository snapshot.
- **Deleted files: 0.**
- **Renamed files: 0.**
- **Modified existing logs: 0.**
- Reason: all existing files were project test evidence or repository metadata, and the two authoritative version artifacts were not stored in this repository. Deleting logs would violate the preservation requirement.

## 5. Migration and parity status known before this log

The following status was carried forward from the prior project investigation and must be treated as the latest known diagnostic baseline until newer logs are fully analyzed:

- Original/reference engine: MQL5 **1.70.14**.
- Delivered migration package: `ElliottWave_MQL5_v1.70.14_CPP_Migration_v0.2.1.zip`.
- A prior XAUUSD H1 run used 1,500 bars.
- In that run, Pivot Ledger event count was 368 in both engines and key counters matched, but completion was false; this is **not** a final parity PASS.
- Earlier diagnostics reported `sourceComplete=false`, `cppComplete=false`, `rootValidatedLegs=0`, and differing validation traces. These indicate incomplete validation despite some matching counters.
- A previously identified cache-key issue involved using revision 118 instead of final revision 120. Verify the current code path and test evidence before assuming it is resolved.
- Do not report final parity as PASS until source and C++ completion, root validation, validation trace parity, wave structures, Fibonacci targets, and trade setups have been compared successfully.

## 6. Open technical work

1. Investigate why `rootValidatedLegs=0` and why the run reports `complete=false`.
2. Fix the validation completion path without weakening Elliott Wave hard rules.
3. Compare actual Wave structures between MQL5 and C++ (not only counts).
4. Compare Fibonacci forward-projection/target levels and their accepted actual-price anchors.
5. Compare Trade Setup outputs, including entry, stop-loss, take-profit, and eligibility/validation conditions.
6. Confirm cache revision/key consistency (the previously observed 118-versus-120 issue).
7. Analyze the seven 2026-12-13 multi-timeframe logs individually and record their exact outcomes here. Their presence is confirmed; their detailed contents/outcomes have not yet been verified in this cleanup pass.
8. Keep original logs intact. Any new analysis should be written as a separate summary, never by editing the original log.

## 7. Operating procedure for future work

For each meaningful work session, append an entry containing:

- Date/time (local time if known).
- Exact source/package version and commit or SHA where available.
- Files inspected, changed, added, or deleted (with exact paths).
- Reason for each change.
- Commands/tests and their actual inputs.
- Results with exact counts, statuses, and failure reasons.
- Whether the result is PASS, FAIL, INCOMPLETE, or NOT RUN. Never use PASS for partial counter parity.
- Remaining risks and the next concrete action.

For repository cleanup:
1. Inventory the complete recursive tree and branches first.
2. Classify every candidate as authoritative source, delivered package, reference document, research material, test evidence, or obsolete version.
3. Delete only items positively identified as obsolete versions and only when neither authoritative version nor a future-reference document/evidence item.
4. Record each exact deletion path and resulting commit SHA here.
5. If classification is uncertain, do not delete.

## 8. Session history

### 2026-12-13 — Repository inspection and safe cleanup assessment

- Inspected the `main` branch and recursive Git tree.
- Confirmed one branch (`main`) and no GitHub releases.
- Counted 14 existing parity logs and one `.gitattributes` file.
- Confirmed seven new multi-timeframe logs for D1, H4, M15, M30, M5, MN1, and W1.
- Confirmed that the repository snapshot does not contain either the original MQL5 source tree or the delivered ZIP package.
- No files were deleted or altered because all discovered files are test evidence or repository metadata, not obsolete version packages.
- Created this central work log to make future actions and results traceable.
- Next: analyze the seven multi-timeframe reports, then locate the actual storage location of project source/package versions before performing any version-file deletion outside this repository.
