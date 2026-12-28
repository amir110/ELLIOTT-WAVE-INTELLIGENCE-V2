#!/usr/bin/env python3
"""Rebuild exact observed XAUUSD M15 24M slice; no synthetic bars."""
import argparse,csv,datetime as dt,hashlib,json
from pathlib import Path
SOURCE="6b33f21ac2ed8636eb4064c0eeb33dbc6e15480ed1bcbdd061ba956f608c086"
OUTPUT="2d15377d547c1d350fd7031dce8b0ffa912b6ccea616dc4270e976670b947bff"
START=dt.datetime(2024,2,18,tzinfo=dt.timezone.utc)
ANALYSIS=dt.datetime(2024,5,18,tzinfo=dt.timezone.utc)
SNAPSHOT=dt.datetime(2026,5,18,tzinfo=dt.timezone.utc)
def sha(p):
 h=hashlib.sha256()
 with open(p,"rb") as f:
  for b in iter(lambda:f.read(1048576),b""):h.update(b)
 return h.hexdigest()
def main():
 p=argparse.ArgumentParser();p.add_argument("source_csv",type=Path);p.add_argument("output_csv",type=Path);p.add_argument("--metadata",type=Path);a=p.parse_args()
 if sha(a.source_csv)!=SOURCE:p.error("source SHA mismatch")
 lo=int(START.timestamp()*1000);hi=int(SNAPSHOT.timestamp()*1000);n=0;first=last=None
 a.output_csv.parent.mkdir(parents=True,exist_ok=True)
 with a.source_csv.open(newline="",encoding="utf-8") as si,a.output_csv.open("w",newline="",encoding="utf-8") as so:
  r=csv.reader(si);w=csv.writer(so,lineterminator="\n");hdr=next(r)
  if not hdr or hdr[0]!="timestamp":p.error("unexpected timestamp column")
  w.writerow(hdr)
  for row in r:
   if row and lo<=int(row[0])<=hi:
    w.writerow(row);n+=1;ts=int(row[0]);first=ts if first is None else first;last=ts
 if n!=52982 or sha(a.output_csv)!=OUTPUT:p.error("row count/output SHA mismatch")
 with a.output_csv.open(newline="",encoding="utf-8") as f:
  r=csv.reader(f);next(r);times=[int(x[0]) for x in r if x]
 gaps=[(b-a)//1000 for a,b in zip(times,times[1:]) if b-a>2700000]
 meta={"dataset":"CarlosSilva1/xauusd-ticks","revision":"d14fc64dc3b0452732e60662d94b500a6bb3d534","license":"CC-BY-4.0","source_sha256":SOURCE,"rows":n,"first_bar_utc":dt.datetime.fromtimestamp(first/1000,dt.timezone.utc).isoformat(),"last_bar_utc":dt.datetime.fromtimestamp(last/1000,dt.timezone.utc).isoformat(),"warmup_start_utc":START.isoformat(),"analysis_start_utc":ANALYSIS.isoformat(),"snapshot_utc":SNAPSHOT.isoformat(),"gaps_over_45min":len(gaps),"max_gap_seconds":max(gaps),"synthetic_bars":0,"interpolation":0,"resampling":0,"gap_fill":0,"csv_file":a.output_csv.name,"csv_bytes":a.output_csv.stat().st_size,"csv_sha256":OUTPUT}
 m=a.metadata or a.output_csv.with_suffix(".meta.json");m.write_text(json.dumps(meta,indent=2)+"\n",encoding="utf-8");print(json.dumps(meta,indent=2))
if __name__=="__main__":main()
