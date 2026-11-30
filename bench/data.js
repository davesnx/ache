window.BENCHMARK_DATA = {
  "lastUpdate": 1796051261005,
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
      },
      {
        "commit": {
          "author": {
            "name": "David Sancho Moreno",
            "username": "davesnx",
            "email": "dsnxmoreno@gmail.com"
          },
          "committer": {
            "name": "David Sancho Moreno",
            "username": "davesnx",
            "email": "dsnxmoreno@gmail.com"
          },
          "id": "5e470414aa3167c47939fba4f23aae222dee3e70",
          "message": "Rename Reqd to Request_descriptor and Respd to Response_descriptor",
          "timestamp": "2026-11-17T15:43:49Z",
          "url": "https://github.com/davesnx/ache/commit/5e470414aa3167c47939fba4f23aae222dee3e70"
        },
        "date": 1796051239883,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 12288,
            "unit": "instr/req",
            "extra": "requests=107126 minor_gcs=225 major_gcs=17"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 530.2,
            "unit": "words/req",
            "extra": "requests=107126 minor_gcs=225 major_gcs=17"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 13.04,
            "unit": "words/req",
            "extra": "requests=107126 minor_gcs=225 major_gcs=17"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 28396,
            "unit": "instr/req",
            "extra": "requests=43344 minor_gcs=209 major_gcs=4"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1250.8,
            "unit": "words/req",
            "extra": "requests=43344 minor_gcs=209 major_gcs=4"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 55.55,
            "unit": "words/req",
            "extra": "requests=43344 minor_gcs=209 major_gcs=4"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 37574,
            "unit": "instr/req",
            "extra": "requests=51751 minor_gcs=151 major_gcs=9"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 739.4,
            "unit": "words/req",
            "extra": "requests=51751 minor_gcs=151 major_gcs=9"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 13.72,
            "unit": "words/req",
            "extra": "requests=51751 minor_gcs=151 major_gcs=9"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 96799,
            "unit": "instr/req",
            "extra": "requests=16505 minor_gcs=552 major_gcs=36"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 4945.8,
            "unit": "words/req",
            "extra": "requests=16505 minor_gcs=552 major_gcs=36"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 177.29,
            "unit": "words/req",
            "extra": "requests=16505 minor_gcs=552 major_gcs=36"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 16821,
            "unit": "instr/req",
            "extra": "requests=86080 minor_gcs=177 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 518.7,
            "unit": "words/req",
            "extra": "requests=86080 minor_gcs=177 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 12.46,
            "unit": "words/req",
            "extra": "requests=86080 minor_gcs=177 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 60988,
            "unit": "instr/req",
            "extra": "requests=18903 minor_gcs=210 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2768.9,
            "unit": "words/req",
            "extra": "requests=18903 minor_gcs=210 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 70.91,
            "unit": "words/req",
            "extra": "requests=18903 minor_gcs=210 major_gcs=19"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 42662,
            "unit": "instr/req",
            "extra": "requests=45376 minor_gcs=131 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 727.7,
            "unit": "words/req",
            "extra": "requests=45376 minor_gcs=131 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 17.7,
            "unit": "words/req",
            "extra": "requests=45376 minor_gcs=131 major_gcs=9"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 185056,
            "unit": "instr/req",
            "extra": "requests=10433 minor_gcs=572 major_gcs=225"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2905.7,
            "unit": "words/req",
            "extra": "requests=10433 minor_gcs=572 major_gcs=225"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 269.07,
            "unit": "words/req",
            "extra": "requests=10433 minor_gcs=572 major_gcs=225"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 20760,
            "unit": "instr/req",
            "extra": "requests=58774 minor_gcs=156 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 666.7,
            "unit": "words/req",
            "extra": "requests=58774 minor_gcs=156 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 17.01,
            "unit": "words/req",
            "extra": "requests=58774 minor_gcs=156 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 50690,
            "unit": "instr/req",
            "extra": "requests=26733 minor_gcs=267 major_gcs=11"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2561.4,
            "unit": "words/req",
            "extra": "requests=26733 minor_gcs=267 major_gcs=11"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 25.58,
            "unit": "words/req",
            "extra": "requests=26733 minor_gcs=267 major_gcs=11"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 46545,
            "unit": "instr/req",
            "extra": "requests=39110 minor_gcs=137 major_gcs=11"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 875.9,
            "unit": "words/req",
            "extra": "requests=39110 minor_gcs=137 major_gcs=11"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 22.63,
            "unit": "words/req",
            "extra": "requests=39110 minor_gcs=137 major_gcs=11"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 82922,
            "unit": "instr/req",
            "extra": "requests=18261 minor_gcs=634 major_gcs=28"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1425.9,
            "unit": "words/req",
            "extra": "requests=18261 minor_gcs=634 major_gcs=28"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 126.66,
            "unit": "words/req",
            "extra": "requests=18261 minor_gcs=634 major_gcs=28"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "name": "David Sancho Moreno",
            "username": "davesnx",
            "email": "dsnxmoreno@gmail.com"
          },
          "committer": {
            "name": "David Sancho Moreno",
            "username": "davesnx",
            "email": "dsnxmoreno@gmail.com"
          },
          "id": "b15b57eae8db8378053256a990378689d99db742",
          "message": "Core: bound pending output, close after a plain 2xx to CONNECT and add CONNECT tunnels to respond_with_upgrade, catch pipelined handler exceptions, time body reads after a complete response",
          "timestamp": "2026-11-17T17:11:45Z",
          "url": "https://github.com/davesnx/ache/commit/b15b57eae8db8378053256a990378689d99db742"
        },
        "date": 1796051251308,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 12503,
            "unit": "instr/req",
            "extra": "requests=104239 minor_gcs=225 major_gcs=17"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 545.8,
            "unit": "words/req",
            "extra": "requests=104239 minor_gcs=225 major_gcs=17"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 12.94,
            "unit": "words/req",
            "extra": "requests=104239 minor_gcs=225 major_gcs=17"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 28547,
            "unit": "instr/req",
            "extra": "requests=41790 minor_gcs=208 major_gcs=4"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1296.5,
            "unit": "words/req",
            "extra": "requests=41790 minor_gcs=208 major_gcs=4"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 54.95,
            "unit": "words/req",
            "extra": "requests=41790 minor_gcs=208 major_gcs=4"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 37744,
            "unit": "instr/req",
            "extra": "requests=51682 minor_gcs=153 major_gcs=8"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 755,
            "unit": "words/req",
            "extra": "requests=51682 minor_gcs=153 major_gcs=8"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 13.23,
            "unit": "words/req",
            "extra": "requests=51682 minor_gcs=153 major_gcs=8"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 102491,
            "unit": "instr/req",
            "extra": "requests=16128 minor_gcs=540 major_gcs=43"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 4925.1,
            "unit": "words/req",
            "extra": "requests=16128 minor_gcs=540 major_gcs=43"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 222.15,
            "unit": "words/req",
            "extra": "requests=16128 minor_gcs=540 major_gcs=43"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 17101,
            "unit": "instr/req",
            "extra": "requests=84800 minor_gcs=177 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 527.7,
            "unit": "words/req",
            "extra": "requests=84800 minor_gcs=177 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 12.58,
            "unit": "words/req",
            "extra": "requests=84800 minor_gcs=177 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 62454,
            "unit": "instr/req",
            "extra": "requests=19210 minor_gcs=220 major_gcs=22"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2848,
            "unit": "words/req",
            "extra": "requests=19210 minor_gcs=220 major_gcs=22"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 79.95,
            "unit": "words/req",
            "extra": "requests=19210 minor_gcs=220 major_gcs=22"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 42958,
            "unit": "instr/req",
            "extra": "requests=45088 minor_gcs=132 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 736.7,
            "unit": "words/req",
            "extra": "requests=45088 minor_gcs=132 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 17.85,
            "unit": "words/req",
            "extra": "requests=45088 minor_gcs=132 major_gcs=9"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 534438,
            "unit": "instr/req",
            "extra": "requests=3264 minor_gcs=251 major_gcs=90"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 12896.8,
            "unit": "words/req",
            "extra": "requests=3264 minor_gcs=251 major_gcs=90"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 1531.71,
            "unit": "words/req",
            "extra": "requests=3264 minor_gcs=251 major_gcs=90"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 20941,
            "unit": "instr/req",
            "extra": "requests=58296 minor_gcs=158 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 679.8,
            "unit": "words/req",
            "extra": "requests=58296 minor_gcs=158 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 17.39,
            "unit": "words/req",
            "extra": "requests=58296 minor_gcs=158 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 50917,
            "unit": "instr/req",
            "extra": "requests=26335 minor_gcs=266 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2583.5,
            "unit": "words/req",
            "extra": "requests=26335 minor_gcs=266 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 26.48,
            "unit": "words/req",
            "extra": "requests=26335 minor_gcs=266 major_gcs=12"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 46758,
            "unit": "instr/req",
            "extra": "requests=38567 minor_gcs=137 major_gcs=11"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 889.4,
            "unit": "words/req",
            "extra": "requests=38567 minor_gcs=137 major_gcs=11"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 23.1,
            "unit": "words/req",
            "extra": "requests=38567 minor_gcs=137 major_gcs=11"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 253257,
            "unit": "instr/req",
            "extra": "requests=5768 minor_gcs=323 major_gcs=132"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 7637.7,
            "unit": "words/req",
            "extra": "requests=5768 minor_gcs=323 major_gcs=132"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 337.32,
            "unit": "words/req",
            "extra": "requests=5768 minor_gcs=323 major_gcs=132"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "name": "David Sancho Moreno",
            "username": "davesnx",
            "email": "dsnxmoreno@gmail.com"
          },
          "committer": {
            "name": "David Sancho Moreno",
            "username": "davesnx",
            "email": "dsnxmoreno@gmail.com"
          },
          "id": "4b32049d39c44a341b742a9825400401266b267c",
          "message": "Merge branch 't-fix-lwt' into t-fix-all\n\n* t-fix-lwt:\n  ache-lwt: yield to the event loop after a read that completes at once; 17 KiB TLS channel buffers",
          "timestamp": "2026-11-17T17:11:52Z",
          "url": "https://github.com/davesnx/ache/commit/4b32049d39c44a341b742a9825400401266b267c"
        },
        "date": 1796051260625,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 14964,
            "unit": "instr/req",
            "extra": "requests=87132 minor_gcs=248 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 712,
            "unit": "words/req",
            "extra": "requests=87132 minor_gcs=248 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.5,
            "unit": "words/req",
            "extra": "requests=87132 minor_gcs=248 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 42202,
            "unit": "instr/req",
            "extra": "requests=32101 minor_gcs=341 major_gcs=128"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1756.5,
            "unit": "words/req",
            "extra": "requests=32101 minor_gcs=341 major_gcs=128"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 164.76,
            "unit": "words/req",
            "extra": "requests=32101 minor_gcs=341 major_gcs=128"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 40758,
            "unit": "instr/req",
            "extra": "requests=46221 minor_gcs=170 major_gcs=16"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 920.8,
            "unit": "words/req",
            "extra": "requests=46221 minor_gcs=170 major_gcs=16"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 26.59,
            "unit": "words/req",
            "extra": "requests=46221 minor_gcs=170 major_gcs=16"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 178195,
            "unit": "instr/req",
            "extra": "requests=9539 minor_gcs=548 major_gcs=231"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7777.9,
            "unit": "words/req",
            "extra": "requests=9539 minor_gcs=548 major_gcs=231"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 347.61,
            "unit": "words/req",
            "extra": "requests=9539 minor_gcs=548 major_gcs=231"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 17104,
            "unit": "instr/req",
            "extra": "requests=84576 minor_gcs=176 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 527.7,
            "unit": "words/req",
            "extra": "requests=84576 minor_gcs=176 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 12.6,
            "unit": "words/req",
            "extra": "requests=84576 minor_gcs=176 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 62439,
            "unit": "instr/req",
            "extra": "requests=19135 minor_gcs=219 major_gcs=22"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2848,
            "unit": "words/req",
            "extra": "requests=19135 minor_gcs=219 major_gcs=22"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 79.98,
            "unit": "words/req",
            "extra": "requests=19135 minor_gcs=219 major_gcs=22"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 42962,
            "unit": "instr/req",
            "extra": "requests=44943 minor_gcs=131 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 736.7,
            "unit": "words/req",
            "extra": "requests=44943 minor_gcs=131 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 17.81,
            "unit": "words/req",
            "extra": "requests=44943 minor_gcs=131 major_gcs=9"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 533270,
            "unit": "instr/req",
            "extra": "requests=3358 minor_gcs=257 major_gcs=92"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 12895.5,
            "unit": "words/req",
            "extra": "requests=3358 minor_gcs=257 major_gcs=92"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 1528.17,
            "unit": "words/req",
            "extra": "requests=3358 minor_gcs=257 major_gcs=92"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 20936,
            "unit": "instr/req",
            "extra": "requests=57903 minor_gcs=157 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 679.8,
            "unit": "words/req",
            "extra": "requests=57903 minor_gcs=157 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 17.39,
            "unit": "words/req",
            "extra": "requests=57903 minor_gcs=157 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 50935,
            "unit": "instr/req",
            "extra": "requests=26809 minor_gcs=270 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2583.5,
            "unit": "words/req",
            "extra": "requests=26809 minor_gcs=270 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 26.41,
            "unit": "words/req",
            "extra": "requests=26809 minor_gcs=270 major_gcs=12"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 46738,
            "unit": "instr/req",
            "extra": "requests=38749 minor_gcs=137 major_gcs=11"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 889.2,
            "unit": "words/req",
            "extra": "requests=38749 minor_gcs=137 major_gcs=11"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 22.91,
            "unit": "words/req",
            "extra": "requests=38749 minor_gcs=137 major_gcs=11"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 252452,
            "unit": "instr/req",
            "extra": "requests=5976 minor_gcs=334 major_gcs=136"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 7639.9,
            "unit": "words/req",
            "extra": "requests=5976 minor_gcs=334 major_gcs=136"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 336.98,
            "unit": "words/req",
            "extra": "requests=5976 minor_gcs=334 major_gcs=136"
          }
        ]
      }
    ]
  }
}