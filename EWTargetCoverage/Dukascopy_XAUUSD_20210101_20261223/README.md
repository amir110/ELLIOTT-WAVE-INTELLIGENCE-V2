# XAUUSD Dukascopy long-history research data — PRIVATE PROCESSING ONLY

No raw Dukascopy data is committed to this public repository, attached as a public artifact, or shared for public download.

The project may use Dukascopy's publicly documented Historical Price Data S3 access for the user's own non-commercial research, subject to the applicable Dukascopy terms and the Requester Pays billing model. The official Dukascopy Wiki documents the S3 bucket `cfg-public-proper-wallaby` in `eu-west-1`, AWS CLI/Boto3 access, and Requester Pays requests:
https://wiki.dukascopy.com/en/development/data-export/

The intended private workflow is:
- obtain only XAUUSD data for the required date range;
- process it in an ephemeral, private execution runner;
- do not commit or upload raw `.bi5`, ticks, OHLC CSVs, or data archives;
- retain only aggregate test summaries, completion status, runtime, counts and checksums that do not expose raw price history;
- remove temporary raw files when the job ends.

`manifest.json` in this folder is a repository-distribution notice, not a market-data manifest. It does not imply that private research use is prohibited.

The official S3 guide describes daily LZMA-compressed tick files with Bid/Ask prices and volumes and specifies the Requester Pays mechanism. XAUUSD point scaling still has to be independently validated before any decoded prices are trusted; the official guide warns that commodity point values vary.

Any private Dukascopy analysis remains separate from the user's MT5 broker data. Never splice the feeds. BID/ASK tick records may support separate Bid/Ask market-structure analysis, but broker-specific parity and executable order geometry must use the user's broker feed.
