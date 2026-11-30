window.BENCHMARK_DATA = {
  "lastUpdate": 1796051105091,
  "repoUrl": "https://github.com/davesnx/ache",
  "entries": {
    "ache cost per request": [
      {
        "commit": {
          "author": {
            "email": "dsnxmoreno@gmail.com",
            "name": "David Sancho",
            "username": "davesnx"
          },
          "committer": {
            "email": "noreply@github.com",
            "name": "GitHub",
            "username": "web-flow"
          },
          "distinct": true,
          "id": "414831d33887a4675671b833bf5da4c7f755551d",
          "message": "Merge pull request #28 from davesnx/t-bench-main\n\nBenchmark history: per-request cost of the ache servers on GitHub Pages, with backfill; bench.yml by hand",
          "timestamp": "2026-11-30T15:57:32+01:00",
          "tree_id": "7f5aaf80539342c0e7a2946aefce19e9a53829be",
          "url": "https://github.com/davesnx/ache/commit/414831d33887a4675671b833bf5da4c7f755551d"
        },
        "date": 1796051104379,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 19196,
            "unit": "instr/req",
            "extra": "requests=66353 minor_gcs=208 major_gcs=28"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 768.4,
            "unit": "words/req",
            "extra": "requests=66353 minor_gcs=208 major_gcs=28"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 34.82,
            "unit": "words/req",
            "extra": "requests=66353 minor_gcs=208 major_gcs=28"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 72903,
            "unit": "instr/req",
            "extra": "requests=19937 minor_gcs=314 major_gcs=126"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 2654,
            "unit": "words/req",
            "extra": "requests=19937 minor_gcs=314 major_gcs=126"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 363.13,
            "unit": "words/req",
            "extra": "requests=19937 minor_gcs=314 major_gcs=126"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 40938,
            "unit": "instr/req",
            "extra": "requests=42508 minor_gcs=184 major_gcs=52"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 976.9,
            "unit": "words/req",
            "extra": "requests=42508 minor_gcs=184 major_gcs=52"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 105.87,
            "unit": "words/req",
            "extra": "requests=42508 minor_gcs=184 major_gcs=52"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 219103,
            "unit": "instr/req",
            "extra": "requests=7272 minor_gcs=408 major_gcs=163"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 8843.9,
            "unit": "words/req",
            "extra": "requests=7272 minor_gcs=408 major_gcs=163"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 373.56,
            "unit": "words/req",
            "extra": "requests=7272 minor_gcs=408 major_gcs=163"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 4360875,
            "unit": "instr/req",
            "extra": "requests=844 minor_gcs=64 major_gcs=23"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 8514.8,
            "unit": "words/req",
            "extra": "requests=844 minor_gcs=64 major_gcs=23"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 490.5,
            "unit": "words/req",
            "extra": "requests=844 minor_gcs=64 major_gcs=23"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 19842,
            "unit": "instr/req",
            "extra": "requests=65248 minor_gcs=143 major_gcs=15"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 545.7,
            "unit": "words/req",
            "extra": "requests=65248 minor_gcs=143 major_gcs=15"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 20.85,
            "unit": "words/req",
            "extra": "requests=65248 minor_gcs=143 major_gcs=15"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 98937,
            "unit": "instr/req",
            "extra": "requests=11672 minor_gcs=223 major_gcs=27"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 4693.3,
            "unit": "words/req",
            "extra": "requests=11672 minor_gcs=223 major_gcs=27"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 159.7,
            "unit": "words/req",
            "extra": "requests=11672 minor_gcs=223 major_gcs=27"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 41159,
            "unit": "instr/req",
            "extra": "requests=45834 minor_gcs=150 major_gcs=36"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 754.7,
            "unit": "words/req",
            "extra": "requests=45834 minor_gcs=150 major_gcs=36"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 75.79,
            "unit": "words/req",
            "extra": "requests=45834 minor_gcs=150 major_gcs=36"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 217712,
            "unit": "instr/req",
            "extra": "requests=8475 minor_gcs=449 major_gcs=167"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3375.2,
            "unit": "words/req",
            "extra": "requests=8475 minor_gcs=449 major_gcs=167"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 293.85,
            "unit": "words/req",
            "extra": "requests=8475 minor_gcs=449 major_gcs=167"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 4335625,
            "unit": "instr/req",
            "extra": "requests=851 minor_gcs=58 major_gcs=22"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3288.8,
            "unit": "words/req",
            "extra": "requests=851 minor_gcs=58 major_gcs=22"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 334.6,
            "unit": "words/req",
            "extra": "requests=851 minor_gcs=58 major_gcs=22"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 102928,
            "unit": "instr/req",
            "extra": "requests=16247 minor_gcs=306 major_gcs=49"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 4533.2,
            "unit": "words/req",
            "extra": "requests=16247 minor_gcs=306 major_gcs=49"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 269.91,
            "unit": "words/req",
            "extra": "requests=16247 minor_gcs=306 major_gcs=49"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 229207,
            "unit": "instr/req",
            "extra": "requests=6303 minor_gcs=314 major_gcs=66"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 10324.3,
            "unit": "words/req",
            "extra": "requests=6303 minor_gcs=314 major_gcs=66"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 622.56,
            "unit": "words/req",
            "extra": "requests=6303 minor_gcs=314 major_gcs=66"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 137846,
            "unit": "instr/req",
            "extra": "requests=14014 minor_gcs=291 major_gcs=74"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 4747.5,
            "unit": "words/req",
            "extra": "requests=14014 minor_gcs=291 major_gcs=74"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 489.73,
            "unit": "words/req",
            "extra": "requests=14014 minor_gcs=291 major_gcs=74"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 799376,
            "unit": "instr/req",
            "extra": "requests=2354 minor_gcs=439 major_gcs=138"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 33549,
            "unit": "words/req",
            "extra": "requests=2354 minor_gcs=439 major_gcs=138"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 1366.06,
            "unit": "words/req",
            "extra": "requests=2354 minor_gcs=439 major_gcs=138"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 4844785,
            "unit": "instr/req",
            "extra": "requests=668 minor_gcs=95 major_gcs=14"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 34182.2,
            "unit": "words/req",
            "extra": "requests=668 minor_gcs=95 major_gcs=14"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 1311.94,
            "unit": "words/req",
            "extra": "requests=668 minor_gcs=95 major_gcs=14"
          }
        ]
      }
    ]
  }
}