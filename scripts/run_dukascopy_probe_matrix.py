#!/usr/bin/env python3
"""Run market-structure-only Probe windows on raw Dukascopy BID OHLC."""
from __future__ import annotations
import argparse, csv, datetime as dt, hashlib, json, re, subprocess, time
from pathlib import Path

TFS = {"M5":5, "M15":15, "H1":60, "H4":240, "D1":1440, "MN1":43200}
WINDOWS = {"1Y":"2025-12-23", "2Y":"2024-12-23", "3Y":"2023-12-23",
           "5Y":"2021-12-23", "FULL":"2021-01-01"}
METHODS = ("LEGACY", "RANGE_FRACTION", "ATR", "SMC", "MDF")
HEADER = b"timestamp,open,high,low,close"

def digest(path: Path) -> str:
    h=hashlib.sha256()
    with path.open("rb") as f:
        for b in iter(lambda:f.read(1024*1024), b""): h.update(b)
    return h.hexdigest()

def select_rows(source: Path, output: Path, start: str, end: str) -> dict:
    begin=int(dt.datetime.fromisoformat(start).replace(tzinfo=dt.timezone.utc).timestamp()*1000)
    finish=int(dt.datetime.fromisoformat(end).replace(tzinfo=dt.timezone.utc).timestamp()*1000)
    output.parent.mkdir(parents=True,exist_ok=True)
    count=0; first=last=None; prev=-1
    with source.open("rb") as src, output.open("wb") as dst:
        header=src.readline()
        if header.strip().lstrip(b"\xef\xbb\xbf") != HEADER: raise ValueError(f"Bad CSV header: {source}")
        dst.write(header)
        for n,line in enumerate(src,2):
            if not line.strip(): continue
            stamp=int(line.split(b",",1)[0])
            if stamp<=prev: raise ValueError(f"Non-increasing source timestamps at {source}:{n}")
            prev=stamp
            if begin<=stamp<finish:
                dst.write(line); count+=1
                first=stamp if first is None else first; last=stamp
    if count<50:
        output.unlink(missing_ok=True)
        raise ValueError(f"Too few actual source rows in {start}:{end}: {count}")
    return {"rows":count,"first_epoch_ms":first,"last_epoch_ms":last,"sha256":digest(output)}

def summary_from(text: str) -> dict:
    match=re.search(r"PROBE_COMPLETE\s+([^\n]+)",text)
    data=re.search(r"^DATA\s+([^\n]+)$",text,re.M)
    result={"probe_complete":bool(match),"data_line":data.group(1) if data else None,
            "probe_summary":match.group(1) if match else None}
    if match:
        result.update(dict(re.findall(r"(\w+)=([^\s]+)",match.group(1))))
    return result

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument("--data-dir",type=Path,required=True)
    ap.add_argument("--probe",type=Path,required=True)
    ap.add_argument("--preset",type=Path,required=True)
    ap.add_argument("--out-dir",type=Path,required=True)
    ap.add_argument("--to-exclusive",default="2026-12-23")
    ap.add_argument("--timeframes",nargs="+",choices=TFS,default=list(TFS))
    ap.add_argument("--windows",nargs="+",choices=WINDOWS,default=list(WINDOWS))
    ap.add_argument("--methods",nargs="+",choices=METHODS,default=["LEGACY"])
    ap.add_argument("--rolling-step-days",type=int,default=0)
    ap.add_argument("--warmup-days",type=int,default=120)
    ap.add_argument("--timeout-seconds",type=int,default=1800)
    ap.add_argument("--continue-on-error",action="store_true")
    a=ap.parse_args()
    end=dt.date.fromisoformat(a.to_exclusive)
    a.out_dir.mkdir(parents=True,exist_ok=True)
    window_dir=a.out_dir/"windows"; log_dir=a.out_dir/"logs"; log_dir.mkdir(parents=True,exist_ok=True)
    records=[]
    for tf in a.timeframes:
        src=a.data_dir/f"XAUUSD_{tf}_DUKASCOPY_BID_20210101_{end:%Y%m%d}.csv"
        if not src.is_file():
            records.append({"tf":tf,"status":"MISSING_INPUT","input":str(src)})
            if not a.continue_on_error: break
            continue
        for win in a.windows:
            start=dt.date.fromisoformat(WINDOWS[win])
            sliced=window_dir/f"{tf}_{win}_{end:%Y%m%d}.csv"
            try: meta=select_rows(src,sliced,start.isoformat(),end.isoformat())
            except Exception as e:
                records.append({"tf":tf,"window":win,"status":"SLICE_FAILED","error":str(e)})
                if not a.continue_on_error: break
                continue
            for method in a.methods:
                stem=f"{tf}_{win}_{method}"; log=log_dir/f"{stem}.log"
                cmd=[str(a.probe),str(sliced),"--timeframe",str(TFS[tf]),
                     "--symbol","XAUUSD_DUKASCOPY","--point","0.01","--digits","2",
                     "--set-file",str(a.preset),"--method",method,"--market-structure-only"]
                if a.rolling_step_days:
                    cmd += ["--step-days",str(a.rolling_step_days),"--warmup-days",str(a.warmup_days)]
                else: cmd += ["--final-only"]
                started=time.monotonic()
                try:
                    p=subprocess.run(cmd,text=True,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,
                                     timeout=a.timeout_seconds,check=False)
                    elapsed=round(time.monotonic()-started,3)
                    log.write_text(p.stdout,encoding="utf-8")
                    parsed=summary_from(p.stdout)
                    status="PASS" if p.returncode==0 and parsed["probe_complete"] else "PROBE_FAILED"
                    rec={"tf":tf,"window":win,"method":method,"status":status,"exit_code":p.returncode,
                         "seconds":elapsed,"input_rows":meta["rows"],"input_sha256":meta["sha256"],
                         "log":str(log),**parsed}
                except subprocess.TimeoutExpired as e:
                    elapsed=round(time.monotonic()-started,3)
                    partial=e.stdout or ""
                    if isinstance(partial,bytes): partial=partial.decode("utf-8",errors="replace")
                    log.write_text(partial+f"\nPROBE_TIMEOUT after {a.timeout_seconds}s; status=INCOMPLETE\n",encoding="utf-8")
                    rec={"tf":tf,"window":win,"method":method,"status":"INCOMPLETE_TIMEOUT",
                         "seconds":elapsed,"input_rows":meta["rows"],"input_sha256":meta["sha256"],"log":str(log)}
                records.append(rec)
                print(f"{rec['status']:20} {tf:3} {win:4} {method:16} rows={meta['rows']:,}",flush=True)
                if rec["status"]!="PASS" and not a.continue_on_error: break
            if records[-1]["status"]!="PASS" and not a.continue_on_error: break
        if records and records[-1]["status"]!="PASS" and not a.continue_on_error: break
    report={"source":"DUKASCOPY_PUBLIC_BID","time_basis":"UTC_EPOCH_MILLISECONDS",
            "trade_mode":"SUPPRESSED_BID_ONLY","max_sub_tests":0,
            "synthetic_bars":0,"interpolation":0,"gap_filling":0,"resampling":0,"runs":records}
    out=a.out_dir/"probe_matrix_summary.json"
    out.write_text(json.dumps(report,indent=2,ensure_ascii=False)+"\n",encoding="utf-8")
    fields=sorted({k for r in records for k in r})
    with (a.out_dir/"probe_matrix_summary.csv").open("w",encoding="utf-8",newline="") as f:
        w=csv.DictWriter(f,fieldnames=fields); w.writeheader(); w.writerows(records)
    print(f"SUMMARY {out}")

if __name__=="__main__": main()
