window.BENCHMARK_DATA = {
  "lastUpdate": 1796289221117,
  "repoUrl": "https://github.com/davesnx/ache",
  "entries": {
    "ache cost per request": [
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
          "id": "d7acd0f23d94a673a1437f112e535f637b4b2e64",
          "message": "Merge branch 't-fix-miou' into t-fix-all\n\n* t-fix-miou:\n  ache-miou: end linger quietly on EOF with one deadline, keep accepting after temporary accept errors, abort Client.shutdown on a blocked write, report error_handler exceptions to on_error\n\n# Conflicts:\n#\tadapters/miou/ache_miou.ml",
          "timestamp": "2026-11-17T17:12:14Z",
          "url": "https://github.com/davesnx/ache/commit/d7acd0f23d94a673a1437f112e535f637b4b2e64"
        },
        "date": 1796051270757,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 14973,
            "unit": "instr/req",
            "extra": "requests=162533 minor_gcs=463 major_gcs=43"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 712.1,
            "unit": "words/req",
            "extra": "requests=162533 minor_gcs=463 major_gcs=43"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.57,
            "unit": "words/req",
            "extra": "requests=162533 minor_gcs=463 major_gcs=43"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 42134,
            "unit": "instr/req",
            "extra": "requests=58915 minor_gcs=637 major_gcs=244"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1755.8,
            "unit": "words/req",
            "extra": "requests=58915 minor_gcs=637 major_gcs=244"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 164.3,
            "unit": "words/req",
            "extra": "requests=58915 minor_gcs=637 major_gcs=244"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 40761,
            "unit": "instr/req",
            "extra": "requests=87613 minor_gcs=323 major_gcs=30"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 921,
            "unit": "words/req",
            "extra": "requests=87613 minor_gcs=323 major_gcs=30"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 26.75,
            "unit": "words/req",
            "extra": "requests=87613 minor_gcs=323 major_gcs=30"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 177667,
            "unit": "instr/req",
            "extra": "requests=18646 minor_gcs=1068 major_gcs=450"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7755.5,
            "unit": "words/req",
            "extra": "requests=18646 minor_gcs=1068 major_gcs=450"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 346.68,
            "unit": "words/req",
            "extra": "requests=18646 minor_gcs=1068 major_gcs=450"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 17093,
            "unit": "instr/req",
            "extra": "requests=149472 minor_gcs=312 major_gcs=22"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 527.7,
            "unit": "words/req",
            "extra": "requests=149472 minor_gcs=312 major_gcs=22"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 12.59,
            "unit": "words/req",
            "extra": "requests=149472 minor_gcs=312 major_gcs=22"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 62469,
            "unit": "instr/req",
            "extra": "requests=34760 minor_gcs=398 major_gcs=40"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2848,
            "unit": "words/req",
            "extra": "requests=34760 minor_gcs=398 major_gcs=40"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 79.98,
            "unit": "words/req",
            "extra": "requests=34760 minor_gcs=398 major_gcs=40"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 43007,
            "unit": "instr/req",
            "extra": "requests=80574 minor_gcs=235 major_gcs=17"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 736.7,
            "unit": "words/req",
            "extra": "requests=80574 minor_gcs=235 major_gcs=17"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 17.79,
            "unit": "words/req",
            "extra": "requests=80574 minor_gcs=235 major_gcs=17"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 534353,
            "unit": "instr/req",
            "extra": "requests=5984 minor_gcs=459 major_gcs=164"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 12905.1,
            "unit": "words/req",
            "extra": "requests=5984 minor_gcs=459 major_gcs=164"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 1535.59,
            "unit": "words/req",
            "extra": "requests=5984 minor_gcs=459 major_gcs=164"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21180,
            "unit": "instr/req",
            "extra": "requests=105427 minor_gcs=288 major_gcs=25"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 684.9,
            "unit": "words/req",
            "extra": "requests=105427 minor_gcs=288 major_gcs=25"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 18.84,
            "unit": "words/req",
            "extra": "requests=105427 minor_gcs=288 major_gcs=25"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 51839,
            "unit": "instr/req",
            "extra": "requests=53046 minor_gcs=546 major_gcs=24"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2641.4,
            "unit": "words/req",
            "extra": "requests=53046 minor_gcs=546 major_gcs=24"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 27.06,
            "unit": "words/req",
            "extra": "requests=53046 minor_gcs=546 major_gcs=24"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 47099,
            "unit": "instr/req",
            "extra": "requests=74374 minor_gcs=266 major_gcs=23"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 896.9,
            "unit": "words/req",
            "extra": "requests=74374 minor_gcs=266 major_gcs=23"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 25.03,
            "unit": "words/req",
            "extra": "requests=74374 minor_gcs=266 major_gcs=23"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 253298,
            "unit": "instr/req",
            "extra": "requests=11551 minor_gcs=648 major_gcs=264"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 7641.9,
            "unit": "words/req",
            "extra": "requests=11551 minor_gcs=648 major_gcs=264"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 339.77,
            "unit": "words/req",
            "extra": "requests=11551 minor_gcs=648 major_gcs=264"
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
          "id": "715de7abfd33df5abd0a42d23affa116d1c4761b",
          "message": "Merge branch 't-fix-eio' into t-fix-all\n\n* t-fix-eio:\n  ache-eio: end linger quietly on EOF with one deadline, keep accepting after temporary accept errors, report error_handler exceptions to on_error\n\n# Conflicts:\n#\tadapters/eio/ache_eio.ml\n#\tadapters/eio/test/test_ache_eio.ml",
          "timestamp": "2026-11-17T17:13:50Z",
          "url": "https://github.com/davesnx/ache/commit/715de7abfd33df5abd0a42d23affa116d1c4761b"
        },
        "date": 1796051279701,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 14948,
            "unit": "instr/req",
            "extra": "requests=116730 minor_gcs=332 major_gcs=30"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 711.8,
            "unit": "words/req",
            "extra": "requests=116730 minor_gcs=332 major_gcs=30"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.47,
            "unit": "words/req",
            "extra": "requests=116730 minor_gcs=332 major_gcs=30"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 42188,
            "unit": "instr/req",
            "extra": "requests=42199 minor_gcs=437 major_gcs=156"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1758.3,
            "unit": "words/req",
            "extra": "requests=42199 minor_gcs=437 major_gcs=156"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 165.09,
            "unit": "words/req",
            "extra": "requests=42199 minor_gcs=437 major_gcs=156"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 40818,
            "unit": "instr/req",
            "extra": "requests=59552 minor_gcs=219 major_gcs=21"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 921.9,
            "unit": "words/req",
            "extra": "requests=59552 minor_gcs=219 major_gcs=21"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 26.91,
            "unit": "words/req",
            "extra": "requests=59552 minor_gcs=219 major_gcs=21"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 177328,
            "unit": "instr/req",
            "extra": "requests=12754 minor_gcs=732 major_gcs=308"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7770.2,
            "unit": "words/req",
            "extra": "requests=12754 minor_gcs=732 major_gcs=308"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 346.34,
            "unit": "words/req",
            "extra": "requests=12754 minor_gcs=732 major_gcs=308"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 17069,
            "unit": "instr/req",
            "extra": "requests=100831 minor_gcs=210 major_gcs=14"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 527.7,
            "unit": "words/req",
            "extra": "requests=100831 minor_gcs=210 major_gcs=14"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 12.48,
            "unit": "words/req",
            "extra": "requests=100831 minor_gcs=210 major_gcs=14"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 62640,
            "unit": "instr/req",
            "extra": "requests=22721 minor_gcs=260 major_gcs=25"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2864,
            "unit": "words/req",
            "extra": "requests=22721 minor_gcs=260 major_gcs=25"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 76.47,
            "unit": "words/req",
            "extra": "requests=22721 minor_gcs=260 major_gcs=25"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 42938,
            "unit": "instr/req",
            "extra": "requests=58398 minor_gcs=170 major_gcs=12"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 736.7,
            "unit": "words/req",
            "extra": "requests=58398 minor_gcs=170 major_gcs=12"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 17.66,
            "unit": "words/req",
            "extra": "requests=58398 minor_gcs=170 major_gcs=12"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 533827,
            "unit": "instr/req",
            "extra": "requests=3862 minor_gcs=295 major_gcs=105"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 12922.1,
            "unit": "words/req",
            "extra": "requests=3862 minor_gcs=295 major_gcs=105"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 1527.87,
            "unit": "words/req",
            "extra": "requests=3862 minor_gcs=295 major_gcs=105"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 20925,
            "unit": "instr/req",
            "extra": "requests=76629 minor_gcs=207 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 679.6,
            "unit": "words/req",
            "extra": "requests=76629 minor_gcs=207 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 17.26,
            "unit": "words/req",
            "extra": "requests=76629 minor_gcs=207 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 51819,
            "unit": "instr/req",
            "extra": "requests=35447 minor_gcs=365 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2641.4,
            "unit": "words/req",
            "extra": "requests=35447 minor_gcs=365 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 27.06,
            "unit": "words/req",
            "extra": "requests=35447 minor_gcs=365 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 46725,
            "unit": "instr/req",
            "extra": "requests=47465 minor_gcs=168 major_gcs=14"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 888.8,
            "unit": "words/req",
            "extra": "requests=47465 minor_gcs=168 major_gcs=14"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 22.78,
            "unit": "words/req",
            "extra": "requests=47465 minor_gcs=168 major_gcs=14"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 253691,
            "unit": "instr/req",
            "extra": "requests=7602 minor_gcs=425 major_gcs=173"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 7638.4,
            "unit": "words/req",
            "extra": "requests=7602 minor_gcs=425 major_gcs=173"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 337.32,
            "unit": "words/req",
            "extra": "requests=7602 minor_gcs=425 major_gcs=173"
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
          "id": "463d992865594e6367c2459fd450012cd16dcc40",
          "message": "ache-eio, ache-miou: keep request-body reads direct; end a waiting body read with a receive shutdown when the response completes; finish shutdown when a body on_error raises",
          "timestamp": "2026-11-17T18:53:27Z",
          "url": "https://github.com/davesnx/ache/commit/463d992865594e6367c2459fd450012cd16dcc40"
        },
        "date": 1796051289601,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15034,
            "unit": "instr/req",
            "extra": "requests=158651 minor_gcs=453 major_gcs=43"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 713.5,
            "unit": "words/req",
            "extra": "requests=158651 minor_gcs=453 major_gcs=43"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.75,
            "unit": "words/req",
            "extra": "requests=158651 minor_gcs=453 major_gcs=43"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 42541,
            "unit": "instr/req",
            "extra": "requests=59857 minor_gcs=625 major_gcs=241"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1767.7,
            "unit": "words/req",
            "extra": "requests=59857 minor_gcs=625 major_gcs=241"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 165.74,
            "unit": "words/req",
            "extra": "requests=59857 minor_gcs=625 major_gcs=241"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 40767,
            "unit": "instr/req",
            "extra": "requests=88373 minor_gcs=326 major_gcs=30"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 921.5,
            "unit": "words/req",
            "extra": "requests=88373 minor_gcs=326 major_gcs=30"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 26.81,
            "unit": "words/req",
            "extra": "requests=88373 minor_gcs=326 major_gcs=30"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 179412,
            "unit": "instr/req",
            "extra": "requests=18247 minor_gcs=1048 major_gcs=442"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7799,
            "unit": "words/req",
            "extra": "requests=18247 minor_gcs=1048 major_gcs=442"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 353.06,
            "unit": "words/req",
            "extra": "requests=18247 minor_gcs=1048 major_gcs=442"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 17149,
            "unit": "instr/req",
            "extra": "requests=143776 minor_gcs=305 major_gcs=22"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 536.7,
            "unit": "words/req",
            "extra": "requests=143776 minor_gcs=305 major_gcs=22"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 12.83,
            "unit": "words/req",
            "extra": "requests=143776 minor_gcs=305 major_gcs=22"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 62110,
            "unit": "instr/req",
            "extra": "requests=33798 minor_gcs=386 major_gcs=37"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2857,
            "unit": "words/req",
            "extra": "requests=33798 minor_gcs=386 major_gcs=37"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 74.91,
            "unit": "words/req",
            "extra": "requests=33798 minor_gcs=386 major_gcs=37"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 43026,
            "unit": "instr/req",
            "extra": "requests=80896 minor_gcs=238 major_gcs=17"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 745.7,
            "unit": "words/req",
            "extra": "requests=80896 minor_gcs=238 major_gcs=17"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 17.88,
            "unit": "words/req",
            "extra": "requests=80896 minor_gcs=238 major_gcs=17"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 191332,
            "unit": "instr/req",
            "extra": "requests=18386 minor_gcs=1005 major_gcs=395"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2924.7,
            "unit": "words/req",
            "extra": "requests=18386 minor_gcs=1005 major_gcs=395"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 268.67,
            "unit": "words/req",
            "extra": "requests=18386 minor_gcs=1005 major_gcs=395"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21151,
            "unit": "instr/req",
            "extra": "requests=107362 minor_gcs=295 major_gcs=24"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 690.1,
            "unit": "words/req",
            "extra": "requests=107362 minor_gcs=295 major_gcs=24"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 18.02,
            "unit": "words/req",
            "extra": "requests=107362 minor_gcs=295 major_gcs=24"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 52103,
            "unit": "instr/req",
            "extra": "requests=52444 minor_gcs=552 major_gcs=25"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2697.4,
            "unit": "words/req",
            "extra": "requests=52444 minor_gcs=552 major_gcs=25"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 28.5,
            "unit": "words/req",
            "extra": "requests=52444 minor_gcs=552 major_gcs=25"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 47075,
            "unit": "instr/req",
            "extra": "requests=73772 minor_gcs=265 major_gcs=22"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 901.3,
            "unit": "words/req",
            "extra": "requests=73772 minor_gcs=265 major_gcs=22"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.25,
            "unit": "words/req",
            "extra": "requests=73772 minor_gcs=265 major_gcs=22"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 86897,
            "unit": "instr/req",
            "extra": "requests=33101 minor_gcs=1152 major_gcs=53"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1455.2,
            "unit": "words/req",
            "extra": "requests=33101 minor_gcs=1152 major_gcs=53"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 129.74,
            "unit": "words/req",
            "extra": "requests=33101 minor_gcs=1152 major_gcs=53"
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
          "id": "5565b2ee2f62ef188d30b4177eb3728db42bf151",
          "message": "Merge remote-tracking branch 'origin/main' into t-body-reads\n\n* origin/main:\n  Ache_lwt.Websocket.receive: a cancelled receive loses no message\n  docs: WebSocket section in ache.md, Ache_lwt.Websocket in ache-lwt.md, callback notes for Eio and Miou\n  Ache.Websocket: RFC 6455 server for text messages, with Ache_lwt.Websocket send/receive/close",
          "timestamp": "2026-11-17T18:53:36Z",
          "url": "https://github.com/davesnx/ache/commit/5565b2ee2f62ef188d30b4177eb3728db42bf151"
        },
        "date": 1796051301123,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15886,
            "unit": "instr/req",
            "extra": "requests=128900 minor_gcs=381 major_gcs=41"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 734.1,
            "unit": "words/req",
            "extra": "requests=128900 minor_gcs=381 major_gcs=41"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 24.96,
            "unit": "words/req",
            "extra": "requests=128900 minor_gcs=381 major_gcs=41"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 42090,
            "unit": "instr/req",
            "extra": "requests=57150 minor_gcs=595 major_gcs=224"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1763,
            "unit": "words/req",
            "extra": "requests=57150 minor_gcs=595 major_gcs=224"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 162.87,
            "unit": "words/req",
            "extra": "requests=57150 minor_gcs=595 major_gcs=224"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 42225,
            "unit": "instr/req",
            "extra": "requests=74766 minor_gcs=288 major_gcs=34"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 950.7,
            "unit": "words/req",
            "extra": "requests=74766 minor_gcs=288 major_gcs=34"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 34.93,
            "unit": "words/req",
            "extra": "requests=74766 minor_gcs=288 major_gcs=34"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 179926,
            "unit": "instr/req",
            "extra": "requests=14962 minor_gcs=859 major_gcs=363"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7827.8,
            "unit": "words/req",
            "extra": "requests=14962 minor_gcs=859 major_gcs=363"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 355.36,
            "unit": "words/req",
            "extra": "requests=14962 minor_gcs=859 major_gcs=363"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 17221,
            "unit": "instr/req",
            "extra": "requests=129152 minor_gcs=275 major_gcs=20"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 536.7,
            "unit": "words/req",
            "extra": "requests=129152 minor_gcs=275 major_gcs=20"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 13.58,
            "unit": "words/req",
            "extra": "requests=129152 minor_gcs=275 major_gcs=20"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 62136,
            "unit": "instr/req",
            "extra": "requests=23845 minor_gcs=273 major_gcs=26"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2857,
            "unit": "words/req",
            "extra": "requests=23845 minor_gcs=273 major_gcs=26"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 75.35,
            "unit": "words/req",
            "extra": "requests=23845 minor_gcs=273 major_gcs=26"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 43171,
            "unit": "instr/req",
            "extra": "requests=76736 minor_gcs=227 major_gcs=17"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 745.7,
            "unit": "words/req",
            "extra": "requests=76736 minor_gcs=227 major_gcs=17"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 19.15,
            "unit": "words/req",
            "extra": "requests=76736 minor_gcs=227 major_gcs=17"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 191361,
            "unit": "instr/req",
            "extra": "requests=17116 minor_gcs=936 major_gcs=368"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2923.6,
            "unit": "words/req",
            "extra": "requests=17116 minor_gcs=936 major_gcs=368"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 268.7,
            "unit": "words/req",
            "extra": "requests=17116 minor_gcs=936 major_gcs=368"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21251,
            "unit": "instr/req",
            "extra": "requests=99131 minor_gcs=273 major_gcs=22"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 693.6,
            "unit": "words/req",
            "extra": "requests=99131 minor_gcs=273 major_gcs=22"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 18.47,
            "unit": "words/req",
            "extra": "requests=99131 minor_gcs=273 major_gcs=22"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 52145,
            "unit": "instr/req",
            "extra": "requests=40454 minor_gcs=426 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2697.4,
            "unit": "words/req",
            "extra": "requests=40454 minor_gcs=426 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 28.49,
            "unit": "words/req",
            "extra": "requests=40454 minor_gcs=426 major_gcs=19"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 47137,
            "unit": "instr/req",
            "extra": "requests=59808 minor_gcs=215 major_gcs=18"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 903.6,
            "unit": "words/req",
            "extra": "requests=59808 minor_gcs=215 major_gcs=18"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.41,
            "unit": "words/req",
            "extra": "requests=59808 minor_gcs=215 major_gcs=18"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 86519,
            "unit": "instr/req",
            "extra": "requests=29982 minor_gcs=1043 major_gcs=47"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1448.8,
            "unit": "words/req",
            "extra": "requests=29982 minor_gcs=1043 major_gcs=47"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 126.6,
            "unit": "words/req",
            "extra": "requests=29982 minor_gcs=1043 major_gcs=47"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "name": "David Sancho",
            "username": "davesnx",
            "email": "dsnxmoreno@gmail.com"
          },
          "committer": {
            "name": "GitHub",
            "username": "web-flow",
            "email": "noreply@github.com"
          },
          "id": "c28c27cf2a18c55ed53d1eebd04c6ab6c3d08e7c",
          "message": "Merge pull request #2 from davesnx/t-ws-crista",
          "timestamp": "2026-11-26T01:07:23Z",
          "url": "https://github.com/davesnx/ache/commit/c28c27cf2a18c55ed53d1eebd04c6ab6c3d08e7c"
        },
        "date": 1796051312293,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 19311,
            "unit": "instr/req",
            "extra": "requests=76744 minor_gcs=241 major_gcs=32"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 767.9,
            "unit": "words/req",
            "extra": "requests=76744 minor_gcs=241 major_gcs=32"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 34.63,
            "unit": "words/req",
            "extra": "requests=76744 minor_gcs=241 major_gcs=32"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 72555,
            "unit": "instr/req",
            "extra": "requests=22975 minor_gcs=363 major_gcs=147"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 2652.9,
            "unit": "words/req",
            "extra": "requests=22975 minor_gcs=363 major_gcs=147"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 361.93,
            "unit": "words/req",
            "extra": "requests=22975 minor_gcs=363 major_gcs=147"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 50872,
            "unit": "instr/req",
            "extra": "requests=44178 minor_gcs=192 major_gcs=54"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 978.3,
            "unit": "words/req",
            "extra": "requests=44178 minor_gcs=192 major_gcs=54"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 106.36,
            "unit": "words/req",
            "extra": "requests=44178 minor_gcs=192 major_gcs=54"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 218656,
            "unit": "instr/req",
            "extra": "requests=9382 minor_gcs=527 major_gcs=210"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 8830.1,
            "unit": "words/req",
            "extra": "requests=9382 minor_gcs=527 major_gcs=210"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 374.27,
            "unit": "words/req",
            "extra": "requests=9382 minor_gcs=527 major_gcs=210"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 4246540,
            "unit": "instr/req",
            "extra": "requests=1018 minor_gcs=74 major_gcs=27"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 8330.7,
            "unit": "words/req",
            "extra": "requests=1018 minor_gcs=74 major_gcs=27"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 465.58,
            "unit": "words/req",
            "extra": "requests=1018 minor_gcs=74 major_gcs=27"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 19949,
            "unit": "instr/req",
            "extra": "requests=78530 minor_gcs=172 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 545.7,
            "unit": "words/req",
            "extra": "requests=78530 minor_gcs=172 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 20.54,
            "unit": "words/req",
            "extra": "requests=78530 minor_gcs=172 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 98876,
            "unit": "instr/req",
            "extra": "requests=12137 minor_gcs=231 major_gcs=27"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 4693.2,
            "unit": "words/req",
            "extra": "requests=12137 minor_gcs=231 major_gcs=27"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 158.86,
            "unit": "words/req",
            "extra": "requests=12137 minor_gcs=231 major_gcs=27"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 50997,
            "unit": "instr/req",
            "extra": "requests=43446 minor_gcs=142 major_gcs=34"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 754.8,
            "unit": "words/req",
            "extra": "requests=43446 minor_gcs=142 major_gcs=34"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 75.39,
            "unit": "words/req",
            "extra": "requests=43446 minor_gcs=142 major_gcs=34"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 217120,
            "unit": "instr/req",
            "extra": "requests=9977 minor_gcs=527 major_gcs=196"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3370.6,
            "unit": "words/req",
            "extra": "requests=9977 minor_gcs=527 major_gcs=196"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 292.83,
            "unit": "words/req",
            "extra": "requests=9977 minor_gcs=527 major_gcs=196"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 4379415,
            "unit": "instr/req",
            "extra": "requests=981 minor_gcs=66 major_gcs=25"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3278.4,
            "unit": "words/req",
            "extra": "requests=981 minor_gcs=66 major_gcs=25"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 320.99,
            "unit": "words/req",
            "extra": "requests=981 minor_gcs=66 major_gcs=25"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 102783,
            "unit": "instr/req",
            "extra": "requests=20003 minor_gcs=375 major_gcs=60"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 4531.2,
            "unit": "words/req",
            "extra": "requests=20003 minor_gcs=375 major_gcs=60"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 267.02,
            "unit": "words/req",
            "extra": "requests=20003 minor_gcs=375 major_gcs=60"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 229447,
            "unit": "instr/req",
            "extra": "requests=7402 minor_gcs=368 major_gcs=77"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 10323,
            "unit": "words/req",
            "extra": "requests=7402 minor_gcs=368 major_gcs=77"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 622.06,
            "unit": "words/req",
            "extra": "requests=7402 minor_gcs=368 major_gcs=77"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 147709,
            "unit": "instr/req",
            "extra": "requests=15749 minor_gcs=327 major_gcs=83"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 4743.6,
            "unit": "words/req",
            "extra": "requests=15749 minor_gcs=327 major_gcs=83"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 489.09,
            "unit": "words/req",
            "extra": "requests=15749 minor_gcs=327 major_gcs=83"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 796064,
            "unit": "instr/req",
            "extra": "requests=2896 minor_gcs=539 major_gcs=169"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 33462.2,
            "unit": "words/req",
            "extra": "requests=2896 minor_gcs=539 major_gcs=169"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 1356.01,
            "unit": "words/req",
            "extra": "requests=2896 minor_gcs=539 major_gcs=169"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 4878455,
            "unit": "instr/req",
            "extra": "requests=811 minor_gcs=117 major_gcs=16"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 34321.8,
            "unit": "words/req",
            "extra": "requests=811 minor_gcs=117 major_gcs=16"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 1266.29,
            "unit": "words/req",
            "extra": "requests=811 minor_gcs=117 major_gcs=16"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "name": "David Sancho",
            "username": "davesnx",
            "email": "dsnxmoreno@gmail.com"
          },
          "committer": {
            "name": "GitHub",
            "username": "web-flow",
            "email": "noreply@github.com"
          },
          "id": "9d120694c5220769fd9542ef67de9d9c400a3be9",
          "message": "Merge pull request #3 from davesnx/t-swar-scan\n\nScan field values and reason phrases 8 bytes at a time",
          "timestamp": "2026-11-26T02:05:26Z",
          "url": "https://github.com/davesnx/ache/commit/9d120694c5220769fd9542ef67de9d9c400a3be9"
        },
        "date": 1796051323339,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 19127,
            "unit": "instr/req",
            "extra": "requests=87702 minor_gcs=275 major_gcs=36"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 767.9,
            "unit": "words/req",
            "extra": "requests=87702 minor_gcs=275 major_gcs=36"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 34.6,
            "unit": "words/req",
            "extra": "requests=87702 minor_gcs=275 major_gcs=36"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 73352,
            "unit": "instr/req",
            "extra": "requests=25664 minor_gcs=409 major_gcs=164"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 2652.6,
            "unit": "words/req",
            "extra": "requests=25664 minor_gcs=409 major_gcs=164"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 366.57,
            "unit": "words/req",
            "extra": "requests=25664 minor_gcs=409 major_gcs=164"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 40941,
            "unit": "instr/req",
            "extra": "requests=58181 minor_gcs=252 major_gcs=71"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 977.5,
            "unit": "words/req",
            "extra": "requests=58181 minor_gcs=252 major_gcs=71"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 106,
            "unit": "words/req",
            "extra": "requests=58181 minor_gcs=252 major_gcs=71"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 218801,
            "unit": "instr/req",
            "extra": "requests=9563 minor_gcs=538 major_gcs=215"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 8834.9,
            "unit": "words/req",
            "extra": "requests=9563 minor_gcs=538 major_gcs=215"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 373.7,
            "unit": "words/req",
            "extra": "requests=9563 minor_gcs=538 major_gcs=215"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 4301297,
            "unit": "instr/req",
            "extra": "requests=1052 minor_gcs=77 major_gcs=27"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 8441,
            "unit": "words/req",
            "extra": "requests=1052 minor_gcs=77 major_gcs=27"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 530.1,
            "unit": "words/req",
            "extra": "requests=1052 minor_gcs=77 major_gcs=27"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 19787,
            "unit": "instr/req",
            "extra": "requests=89224 minor_gcs=196 major_gcs=20"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 545.8,
            "unit": "words/req",
            "extra": "requests=89224 minor_gcs=196 major_gcs=20"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 20.67,
            "unit": "words/req",
            "extra": "requests=89224 minor_gcs=196 major_gcs=20"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 99182,
            "unit": "instr/req",
            "extra": "requests=14526 minor_gcs=277 major_gcs=34"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 4693.2,
            "unit": "words/req",
            "extra": "requests=14526 minor_gcs=277 major_gcs=34"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 159.17,
            "unit": "words/req",
            "extra": "requests=14526 minor_gcs=277 major_gcs=34"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 41110,
            "unit": "instr/req",
            "extra": "requests=58239 minor_gcs=190 major_gcs=45"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 754.8,
            "unit": "words/req",
            "extra": "requests=58239 minor_gcs=190 major_gcs=45"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 75.28,
            "unit": "words/req",
            "extra": "requests=58239 minor_gcs=190 major_gcs=45"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 217140,
            "unit": "instr/req",
            "extra": "requests=10436 minor_gcs=552 major_gcs=205"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3371.7,
            "unit": "words/req",
            "extra": "requests=10436 minor_gcs=552 major_gcs=205"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 293.31,
            "unit": "words/req",
            "extra": "requests=10436 minor_gcs=552 major_gcs=205"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 4386664,
            "unit": "instr/req",
            "extra": "requests=1039 minor_gcs=72 major_gcs=27"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3268.4,
            "unit": "words/req",
            "extra": "requests=1039 minor_gcs=72 major_gcs=27"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 325.77,
            "unit": "words/req",
            "extra": "requests=1039 minor_gcs=72 major_gcs=27"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 102610,
            "unit": "instr/req",
            "extra": "requests=21851 minor_gcs=411 major_gcs=66"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 4534.8,
            "unit": "words/req",
            "extra": "requests=21851 minor_gcs=411 major_gcs=66"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 267.45,
            "unit": "words/req",
            "extra": "requests=21851 minor_gcs=411 major_gcs=66"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 229220,
            "unit": "instr/req",
            "extra": "requests=7992 minor_gcs=398 major_gcs=83"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 10324.3,
            "unit": "words/req",
            "extra": "requests=7992 minor_gcs=398 major_gcs=83"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 623.58,
            "unit": "words/req",
            "extra": "requests=7992 minor_gcs=398 major_gcs=83"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 137600,
            "unit": "instr/req",
            "extra": "requests=17806 minor_gcs=369 major_gcs=94"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 4741.5,
            "unit": "words/req",
            "extra": "requests=17806 minor_gcs=369 major_gcs=94"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 486.92,
            "unit": "words/req",
            "extra": "requests=17806 minor_gcs=369 major_gcs=94"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 798955,
            "unit": "instr/req",
            "extra": "requests=2970 minor_gcs=556 major_gcs=175"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 33545.1,
            "unit": "words/req",
            "extra": "requests=2970 minor_gcs=556 major_gcs=175"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 1358.75,
            "unit": "words/req",
            "extra": "requests=2970 minor_gcs=556 major_gcs=175"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 4854735,
            "unit": "instr/req",
            "extra": "requests=839 minor_gcs=121 major_gcs=17"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 34176.3,
            "unit": "words/req",
            "extra": "requests=839 minor_gcs=121 major_gcs=17"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 1257.31,
            "unit": "words/req",
            "extra": "requests=839 minor_gcs=121 major_gcs=17"
          }
        ]
      },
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
            "name": "David Sancho",
            "username": "davesnx",
            "email": "dsnxmoreno@gmail.com"
          },
          "committer": {
            "name": "GitHub",
            "username": "web-flow",
            "email": "noreply@github.com"
          },
          "id": "21e08ade46d5b352847df99493eec7cff97426a2",
          "message": "Merge pull request #6 from davesnx/t-lwt-cost\n\nache-lwt: cheaper timeouts, lingering close and connection setup; Encoder keeps its grown write buffer",
          "timestamp": "2026-11-30T15:24:40Z",
          "url": "https://github.com/davesnx/ache/commit/21e08ade46d5b352847df99493eec7cff97426a2"
        },
        "date": 1796063378044,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 16198,
            "unit": "instr/req",
            "extra": "requests=81534 minor_gcs=226 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 691.2,
            "unit": "words/req",
            "extra": "requests=81534 minor_gcs=226 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.71,
            "unit": "words/req",
            "extra": "requests=81534 minor_gcs=226 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 42723,
            "unit": "instr/req",
            "extra": "requests=31687 minor_gcs=324 major_gcs=118"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1779,
            "unit": "words/req",
            "extra": "requests=31687 minor_gcs=324 major_gcs=118"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 155.1,
            "unit": "words/req",
            "extra": "requests=31687 minor_gcs=324 major_gcs=118"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 32468,
            "unit": "instr/req",
            "extra": "requests=56652 minor_gcs=205 major_gcs=20"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 899.9,
            "unit": "words/req",
            "extra": "requests=56652 minor_gcs=205 major_gcs=20"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 27.13,
            "unit": "words/req",
            "extra": "requests=56652 minor_gcs=205 major_gcs=20"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 181690,
            "unit": "instr/req",
            "extra": "requests=9739 minor_gcs=558 major_gcs=235"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7499.5,
            "unit": "words/req",
            "extra": "requests=9739 minor_gcs=558 major_gcs=235"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 360.76,
            "unit": "words/req",
            "extra": "requests=9739 minor_gcs=558 major_gcs=235"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 4197583,
            "unit": "instr/req",
            "extra": "requests=896 minor_gcs=67 major_gcs=25"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7064.6,
            "unit": "words/req",
            "extra": "requests=896 minor_gcs=67 major_gcs=25"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 453.39,
            "unit": "words/req",
            "extra": "requests=896 minor_gcs=67 major_gcs=25"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 19759,
            "unit": "instr/req",
            "extra": "requests=75296 minor_gcs=166 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 545.7,
            "unit": "words/req",
            "extra": "requests=75296 minor_gcs=166 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 20.82,
            "unit": "words/req",
            "extra": "requests=75296 minor_gcs=166 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 99090,
            "unit": "instr/req",
            "extra": "requests=13093 minor_gcs=249 major_gcs=30"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 4694.2,
            "unit": "words/req",
            "extra": "requests=13093 minor_gcs=249 major_gcs=30"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 159.11,
            "unit": "words/req",
            "extra": "requests=13093 minor_gcs=249 major_gcs=30"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 41164,
            "unit": "instr/req",
            "extra": "requests=49340 minor_gcs=161 major_gcs=39"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 754.8,
            "unit": "words/req",
            "extra": "requests=49340 minor_gcs=161 major_gcs=39"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 75.63,
            "unit": "words/req",
            "extra": "requests=49340 minor_gcs=161 major_gcs=39"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 217158,
            "unit": "instr/req",
            "extra": "requests=9268 minor_gcs=489 major_gcs=182"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3373.2,
            "unit": "words/req",
            "extra": "requests=9268 minor_gcs=489 major_gcs=182"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 291.95,
            "unit": "words/req",
            "extra": "requests=9268 minor_gcs=489 major_gcs=182"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 4366650,
            "unit": "instr/req",
            "extra": "requests=865 minor_gcs=61 major_gcs=23"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3294.1,
            "unit": "words/req",
            "extra": "requests=865 minor_gcs=61 major_gcs=23"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 343.36,
            "unit": "words/req",
            "extra": "requests=865 minor_gcs=61 major_gcs=23"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 102697,
            "unit": "instr/req",
            "extra": "requests=18407 minor_gcs=347 major_gcs=56"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 4534,
            "unit": "words/req",
            "extra": "requests=18407 minor_gcs=347 major_gcs=56"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 269.36,
            "unit": "words/req",
            "extra": "requests=18407 minor_gcs=347 major_gcs=56"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 229163,
            "unit": "instr/req",
            "extra": "requests=7256 minor_gcs=362 major_gcs=76"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 10323,
            "unit": "words/req",
            "extra": "requests=7256 minor_gcs=362 major_gcs=76"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 623.32,
            "unit": "words/req",
            "extra": "requests=7256 minor_gcs=362 major_gcs=76"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 137644,
            "unit": "instr/req",
            "extra": "requests=15392 minor_gcs=319 major_gcs=81"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 4744.7,
            "unit": "words/req",
            "extra": "requests=15392 minor_gcs=319 major_gcs=81"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 488.09,
            "unit": "words/req",
            "extra": "requests=15392 minor_gcs=319 major_gcs=81"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 796465,
            "unit": "instr/req",
            "extra": "requests=2584 minor_gcs=481 major_gcs=151"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 33480.5,
            "unit": "words/req",
            "extra": "requests=2584 minor_gcs=481 major_gcs=151"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 1359.05,
            "unit": "words/req",
            "extra": "requests=2584 minor_gcs=481 major_gcs=151"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 4857309,
            "unit": "instr/req",
            "extra": "requests=708 minor_gcs=103 major_gcs=15"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 34282.7,
            "unit": "words/req",
            "extra": "requests=708 minor_gcs=103 major_gcs=15"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 1294.59,
            "unit": "words/req",
            "extra": "requests=708 minor_gcs=103 major_gcs=15"
          }
        ]
      },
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
          "id": "3dc0ae1ad1adce416442100e3972fe492ad6be3a",
          "message": "Merge pull request #7 from davesnx/t-runtime-cost\n\nache-eio and ache-miou: cheaper timers and connections; linger only when the client may still send",
          "timestamp": "2026-11-30T17:08:12+01:00",
          "tree_id": "661708f5af5a590dca2a92126ea86aa1ad5f05b5",
          "url": "https://github.com/davesnx/ache/commit/3dc0ae1ad1adce416442100e3972fe492ad6be3a"
        },
        "date": 1796055406180,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 16163,
            "unit": "instr/req",
            "extra": "requests=119360 minor_gcs=336 major_gcs=37"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 697,
            "unit": "words/req",
            "extra": "requests=119360 minor_gcs=336 major_gcs=37"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 23.97,
            "unit": "words/req",
            "extra": "requests=119360 minor_gcs=336 major_gcs=37"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 39848,
            "unit": "instr/req",
            "extra": "requests=52940 minor_gcs=505 major_gcs=191"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1576.6,
            "unit": "words/req",
            "extra": "requests=52940 minor_gcs=505 major_gcs=191"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 134.45,
            "unit": "words/req",
            "extra": "requests=52940 minor_gcs=505 major_gcs=191"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 31590,
            "unit": "instr/req",
            "extra": "requests=84861 minor_gcs=310 major_gcs=34"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 905.6,
            "unit": "words/req",
            "extra": "requests=84861 minor_gcs=310 major_gcs=34"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 31,
            "unit": "words/req",
            "extra": "requests=84861 minor_gcs=310 major_gcs=34"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 184227,
            "unit": "instr/req",
            "extra": "requests=13935 minor_gcs=800 major_gcs=338"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7573.1,
            "unit": "words/req",
            "extra": "requests=13935 minor_gcs=800 major_gcs=338"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 370.88,
            "unit": "words/req",
            "extra": "requests=13935 minor_gcs=800 major_gcs=338"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 4415975,
            "unit": "instr/req",
            "extra": "requests=1353 minor_gcs=90 major_gcs=33"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7369.6,
            "unit": "words/req",
            "extra": "requests=1353 minor_gcs=90 major_gcs=33"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 436.14,
            "unit": "words/req",
            "extra": "requests=1353 minor_gcs=90 major_gcs=33"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15792,
            "unit": "instr/req",
            "extra": "requests=131392 minor_gcs=232 major_gcs=12"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=131392 minor_gcs=232 major_gcs=12"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.35,
            "unit": "words/req",
            "extra": "requests=131392 minor_gcs=232 major_gcs=12"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 63990,
            "unit": "instr/req",
            "extra": "requests=23438 minor_gcs=282 major_gcs=25"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 3018.1,
            "unit": "words/req",
            "extra": "requests=23438 minor_gcs=282 major_gcs=25"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 74.5,
            "unit": "words/req",
            "extra": "requests=23438 minor_gcs=282 major_gcs=25"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 31141,
            "unit": "instr/req",
            "extra": "requests=89467 minor_gcs=231 major_gcs=12"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 659.7,
            "unit": "words/req",
            "extra": "requests=89467 minor_gcs=231 major_gcs=12"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.34,
            "unit": "words/req",
            "extra": "requests=89467 minor_gcs=231 major_gcs=12"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 192832,
            "unit": "instr/req",
            "extra": "requests=16050 minor_gcs=881 major_gcs=348"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3277.3,
            "unit": "words/req",
            "extra": "requests=16050 minor_gcs=881 major_gcs=348"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 234.19,
            "unit": "words/req",
            "extra": "requests=16050 minor_gcs=881 major_gcs=348"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 4366332,
            "unit": "instr/req",
            "extra": "requests=1355 minor_gcs=94 major_gcs=34"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3151.2,
            "unit": "words/req",
            "extra": "requests=1355 minor_gcs=94 major_gcs=34"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 245.18,
            "unit": "words/req",
            "extra": "requests=1355 minor_gcs=94 major_gcs=34"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23260,
            "unit": "instr/req",
            "extra": "requests=85271 minor_gcs=245 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 722.3,
            "unit": "words/req",
            "extra": "requests=85271 minor_gcs=245 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.76,
            "unit": "words/req",
            "extra": "requests=85271 minor_gcs=245 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 82150,
            "unit": "instr/req",
            "extra": "requests=22772 minor_gcs=392 major_gcs=26"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 4360.6,
            "unit": "words/req",
            "extra": "requests=22772 minor_gcs=392 major_gcs=26"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 77.71,
            "unit": "words/req",
            "extra": "requests=22772 minor_gcs=392 major_gcs=26"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 38760,
            "unit": "instr/req",
            "extra": "requests=62102 minor_gcs=230 major_gcs=19"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 933.1,
            "unit": "words/req",
            "extra": "requests=62102 minor_gcs=230 major_gcs=19"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 25.93,
            "unit": "words/req",
            "extra": "requests=62102 minor_gcs=230 major_gcs=19"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 97727,
            "unit": "instr/req",
            "extra": "requests=24318 minor_gcs=847 major_gcs=39"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1789.7,
            "unit": "words/req",
            "extra": "requests=24318 minor_gcs=847 major_gcs=39"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 133.55,
            "unit": "words/req",
            "extra": "requests=24318 minor_gcs=847 major_gcs=39"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 4205066,
            "unit": "instr/req",
            "extra": "requests=1452 minor_gcs=101 major_gcs=41"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1640,
            "unit": "words/req",
            "extra": "requests=1452 minor_gcs=101 major_gcs=41"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 175.28,
            "unit": "words/req",
            "extra": "requests=1452 minor_gcs=101 major_gcs=41"
          }
        ]
      },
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
          "id": "d594e739d33e0670adcfd236c1829b960c0f0093",
          "message": "Merge pull request #8 from davesnx/t-runtime-cost-2\n\nCheaper heads, bodies, WebSocket messages, large responses and closed connections; bounded per-domain buffer pool",
          "timestamp": "2026-11-30T17:22:15+01:00",
          "tree_id": "b104d16e32c4c6587bee5b81ddaabebc4729bcb1",
          "url": "https://github.com/davesnx/ache/commit/d594e739d33e0670adcfd236c1829b960c0f0093"
        },
        "date": 1796056266724,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15818,
            "unit": "instr/req",
            "extra": "requests=116069 minor_gcs=325 major_gcs=34"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 694,
            "unit": "words/req",
            "extra": "requests=116069 minor_gcs=325 major_gcs=34"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 23.24,
            "unit": "words/req",
            "extra": "requests=116069 minor_gcs=325 major_gcs=34"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37296,
            "unit": "instr/req",
            "extra": "requests=53275 minor_gcs=416 major_gcs=116"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1575.4,
            "unit": "words/req",
            "extra": "requests=53275 minor_gcs=416 major_gcs=116"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 132.97,
            "unit": "words/req",
            "extra": "requests=53275 minor_gcs=416 major_gcs=116"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24853,
            "unit": "instr/req",
            "extra": "requests=91731 minor_gcs=322 major_gcs=34"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 871.8,
            "unit": "words/req",
            "extra": "requests=91731 minor_gcs=322 major_gcs=34"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 29.45,
            "unit": "words/req",
            "extra": "requests=91731 minor_gcs=322 major_gcs=34"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 134467,
            "unit": "instr/req",
            "extra": "requests=17468 minor_gcs=632 major_gcs=140"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7411.4,
            "unit": "words/req",
            "extra": "requests=17468 minor_gcs=632 major_gcs=140"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 312.63,
            "unit": "words/req",
            "extra": "requests=17468 minor_gcs=632 major_gcs=140"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 343189,
            "unit": "instr/req",
            "extra": "requests=6544 minor_gcs=325 major_gcs=133"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7320.7,
            "unit": "words/req",
            "extra": "requests=6544 minor_gcs=325 major_gcs=133"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 368.23,
            "unit": "words/req",
            "extra": "requests=6544 minor_gcs=325 major_gcs=133"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15640,
            "unit": "instr/req",
            "extra": "requests=132224 minor_gcs=233 major_gcs=12"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=132224 minor_gcs=233 major_gcs=12"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.38,
            "unit": "words/req",
            "extra": "requests=132224 minor_gcs=233 major_gcs=12"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55063,
            "unit": "instr/req",
            "extra": "requests=25128 minor_gcs=275 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2768.1,
            "unit": "words/req",
            "extra": "requests=25128 minor_gcs=275 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 53.54,
            "unit": "words/req",
            "extra": "requests=25128 minor_gcs=275 major_gcs=19"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24555,
            "unit": "instr/req",
            "extra": "requests=100368 minor_gcs=247 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=100368 minor_gcs=247 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 11.79,
            "unit": "words/req",
            "extra": "requests=100368 minor_gcs=247 major_gcs=13"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113225,
            "unit": "instr/req",
            "extra": "requests=20818 minor_gcs=355 major_gcs=106"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3132.3,
            "unit": "words/req",
            "extra": "requests=20818 minor_gcs=355 major_gcs=106"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 116.92,
            "unit": "words/req",
            "extra": "requests=20818 minor_gcs=355 major_gcs=106"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338680,
            "unit": "instr/req",
            "extra": "requests=6717 minor_gcs=248 major_gcs=124"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3004.8,
            "unit": "words/req",
            "extra": "requests=6717 minor_gcs=248 major_gcs=124"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 127.76,
            "unit": "words/req",
            "extra": "requests=6717 minor_gcs=248 major_gcs=124"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23244,
            "unit": "instr/req",
            "extra": "requests=82043 minor_gcs=233 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 711.8,
            "unit": "words/req",
            "extra": "requests=82043 minor_gcs=233 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 20.45,
            "unit": "words/req",
            "extra": "requests=82043 minor_gcs=233 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46422,
            "unit": "instr/req",
            "extra": "requests=35596 minor_gcs=344 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2462.4,
            "unit": "words/req",
            "extra": "requests=35596 minor_gcs=344 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 37.52,
            "unit": "words/req",
            "extra": "requests=35596 minor_gcs=344 major_gcs=19"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32294,
            "unit": "instr/req",
            "extra": "requests=66796 minor_gcs=237 major_gcs=20"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 889.7,
            "unit": "words/req",
            "extra": "requests=66796 minor_gcs=237 major_gcs=20"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 25.73,
            "unit": "words/req",
            "extra": "requests=66796 minor_gcs=237 major_gcs=20"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 70057,
            "unit": "instr/req",
            "extra": "requests=30004 minor_gcs=195 major_gcs=17"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1631,
            "unit": "words/req",
            "extra": "requests=30004 minor_gcs=195 major_gcs=17"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 46.19,
            "unit": "words/req",
            "extra": "requests=30004 minor_gcs=195 major_gcs=17"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 299293,
            "unit": "instr/req",
            "extra": "requests=7273 minor_gcs=272 major_gcs=136"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1579.6,
            "unit": "words/req",
            "extra": "requests=7273 minor_gcs=272 major_gcs=136"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 120.68,
            "unit": "words/req",
            "extra": "requests=7273 minor_gcs=272 major_gcs=136"
          }
        ]
      },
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
          "id": "4328b2e21b666041bcc8cfd5e661443eced576b3",
          "message": "Merge pull request #29 from davesnx/t-coderabbit-6\n\nFollow-ups to #6: blocked-output tests wait for the send, CHANGES wording, one benchmark point per commit",
          "timestamp": "2026-11-30T19:22:10+01:00",
          "tree_id": "4bfeff5c5e35737d820163adb7bf948211fbc55c",
          "url": "https://github.com/davesnx/ache/commit/4328b2e21b666041bcc8cfd5e661443eced576b3"
        },
        "date": 1796063389704,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15171,
            "unit": "instr/req",
            "extra": "requests=85349 minor_gcs=232 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 679.1,
            "unit": "words/req",
            "extra": "requests=85349 minor_gcs=232 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.35,
            "unit": "words/req",
            "extra": "requests=85349 minor_gcs=232 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37361,
            "unit": "instr/req",
            "extra": "requests=35203 minor_gcs=267 major_gcs=78"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1580.3,
            "unit": "words/req",
            "extra": "requests=35203 minor_gcs=267 major_gcs=78"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 134.21,
            "unit": "words/req",
            "extra": "requests=35203 minor_gcs=267 major_gcs=78"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24120,
            "unit": "instr/req",
            "extra": "requests=65271 minor_gcs=224 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 855.9,
            "unit": "words/req",
            "extra": "requests=65271 minor_gcs=224 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.69,
            "unit": "words/req",
            "extra": "requests=65271 minor_gcs=224 major_gcs=22"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 133260,
            "unit": "instr/req",
            "extra": "requests=12143 minor_gcs=429 major_gcs=98"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7369.5,
            "unit": "words/req",
            "extra": "requests=12143 minor_gcs=429 major_gcs=98"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 309.01,
            "unit": "words/req",
            "extra": "requests=12143 minor_gcs=429 major_gcs=98"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 345863,
            "unit": "instr/req",
            "extra": "requests=4153 minor_gcs=219 major_gcs=85"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7302.1,
            "unit": "words/req",
            "extra": "requests=4153 minor_gcs=219 major_gcs=85"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 404.32,
            "unit": "words/req",
            "extra": "requests=4153 minor_gcs=219 major_gcs=85"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15669,
            "unit": "instr/req",
            "extra": "requests=91252 minor_gcs=161 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=91252 minor_gcs=161 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.58,
            "unit": "words/req",
            "extra": "requests=91252 minor_gcs=161 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55129,
            "unit": "instr/req",
            "extra": "requests=20482 minor_gcs=225 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2768.2,
            "unit": "words/req",
            "extra": "requests=20482 minor_gcs=225 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 53.78,
            "unit": "words/req",
            "extra": "requests=20482 minor_gcs=225 major_gcs=16"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24608,
            "unit": "instr/req",
            "extra": "requests=67648 minor_gcs=167 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=67648 minor_gcs=167 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.11,
            "unit": "words/req",
            "extra": "requests=67648 minor_gcs=167 major_gcs=9"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113006,
            "unit": "instr/req",
            "extra": "requests=13838 minor_gcs=235 major_gcs=70"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3131,
            "unit": "words/req",
            "extra": "requests=13838 minor_gcs=235 major_gcs=70"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 116.57,
            "unit": "words/req",
            "extra": "requests=13838 minor_gcs=235 major_gcs=70"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 339023,
            "unit": "instr/req",
            "extra": "requests=4368 minor_gcs=162 major_gcs=81"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3007.3,
            "unit": "words/req",
            "extra": "requests=4368 minor_gcs=162 major_gcs=81"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.15,
            "unit": "words/req",
            "extra": "requests=4368 minor_gcs=162 major_gcs=81"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 22997,
            "unit": "instr/req",
            "extra": "requests=52869 minor_gcs=149 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 705.8,
            "unit": "words/req",
            "extra": "requests=52869 minor_gcs=149 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.2,
            "unit": "words/req",
            "extra": "requests=52869 minor_gcs=149 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46438,
            "unit": "instr/req",
            "extra": "requests=28012 minor_gcs=270 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2462.5,
            "unit": "words/req",
            "extra": "requests=28012 minor_gcs=270 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 37.5,
            "unit": "words/req",
            "extra": "requests=28012 minor_gcs=270 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 31969,
            "unit": "instr/req",
            "extra": "requests=44220 minor_gcs=155 major_gcs=12"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 882.7,
            "unit": "words/req",
            "extra": "requests=44220 minor_gcs=155 major_gcs=12"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 23.97,
            "unit": "words/req",
            "extra": "requests=44220 minor_gcs=155 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69583,
            "unit": "instr/req",
            "extra": "requests=18982 minor_gcs=122 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1622.5,
            "unit": "words/req",
            "extra": "requests=18982 minor_gcs=122 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.36,
            "unit": "words/req",
            "extra": "requests=18982 minor_gcs=122 major_gcs=10"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300354,
            "unit": "instr/req",
            "extra": "requests=4829 minor_gcs=186 major_gcs=93"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1584.6,
            "unit": "words/req",
            "extra": "requests=4829 minor_gcs=186 major_gcs=93"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 124.27,
            "unit": "words/req",
            "extra": "requests=4829 minor_gcs=186 major_gcs=93"
          }
        ]
      },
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
          "id": "815edc6bda47d873e28b4e93b9c9e9bf399a1fb1",
          "message": "Merge pull request #30 from davesnx/t-bench-dedupe\n\nBenchmark history: merge points of one commit case by case, after every main publish",
          "timestamp": "2026-11-30T19:56:06+01:00",
          "tree_id": "27c5a0f9a608fd3e9278cd1ff6238078f301b1c0",
          "url": "https://github.com/davesnx/ache/commit/815edc6bda47d873e28b4e93b9c9e9bf399a1fb1"
        },
        "date": 1796065449549,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15186,
            "unit": "instr/req",
            "extra": "requests=87033 minor_gcs=238 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 679.5,
            "unit": "words/req",
            "extra": "requests=87033 minor_gcs=238 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.49,
            "unit": "words/req",
            "extra": "requests=87033 minor_gcs=238 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37406,
            "unit": "instr/req",
            "extra": "requests=37514 minor_gcs=291 major_gcs=82"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1578.2,
            "unit": "words/req",
            "extra": "requests=37514 minor_gcs=291 major_gcs=82"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 134.95,
            "unit": "words/req",
            "extra": "requests=37514 minor_gcs=291 major_gcs=82"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24153,
            "unit": "instr/req",
            "extra": "requests=66996 minor_gcs=230 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 857.3,
            "unit": "words/req",
            "extra": "requests=66996 minor_gcs=230 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.91,
            "unit": "words/req",
            "extra": "requests=66996 minor_gcs=230 major_gcs=22"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 134855,
            "unit": "instr/req",
            "extra": "requests=13035 minor_gcs=470 major_gcs=106"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7401.8,
            "unit": "words/req",
            "extra": "requests=13035 minor_gcs=470 major_gcs=106"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 315.62,
            "unit": "words/req",
            "extra": "requests=13035 minor_gcs=470 major_gcs=106"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 348560,
            "unit": "instr/req",
            "extra": "requests=4619 minor_gcs=242 major_gcs=94"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7407.4,
            "unit": "words/req",
            "extra": "requests=4619 minor_gcs=242 major_gcs=94"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 408.51,
            "unit": "words/req",
            "extra": "requests=4619 minor_gcs=242 major_gcs=94"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15665,
            "unit": "instr/req",
            "extra": "requests=93504 minor_gcs=165 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=93504 minor_gcs=165 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.59,
            "unit": "words/req",
            "extra": "requests=93504 minor_gcs=165 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55108,
            "unit": "instr/req",
            "extra": "requests=21947 minor_gcs=241 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2768.2,
            "unit": "words/req",
            "extra": "requests=21947 minor_gcs=241 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 53.82,
            "unit": "words/req",
            "extra": "requests=21947 minor_gcs=241 major_gcs=17"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24631,
            "unit": "instr/req",
            "extra": "requests=70754 minor_gcs=175 major_gcs=10"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=70754 minor_gcs=175 major_gcs=10"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.14,
            "unit": "words/req",
            "extra": "requests=70754 minor_gcs=175 major_gcs=10"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113378,
            "unit": "instr/req",
            "extra": "requests=15744 minor_gcs=269 major_gcs=81"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3132.4,
            "unit": "words/req",
            "extra": "requests=15744 minor_gcs=269 major_gcs=81"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 117.6,
            "unit": "words/req",
            "extra": "requests=15744 minor_gcs=269 major_gcs=81"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338745,
            "unit": "instr/req",
            "extra": "requests=4779 minor_gcs=177 major_gcs=88"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3006,
            "unit": "words/req",
            "extra": "requests=4779 minor_gcs=177 major_gcs=88"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.16,
            "unit": "words/req",
            "extra": "requests=4779 minor_gcs=177 major_gcs=88"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23097,
            "unit": "instr/req",
            "extra": "requests=58443 minor_gcs=165 major_gcs=14"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 707.3,
            "unit": "words/req",
            "extra": "requests=58443 minor_gcs=165 major_gcs=14"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.74,
            "unit": "words/req",
            "extra": "requests=58443 minor_gcs=165 major_gcs=14"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46423,
            "unit": "instr/req",
            "extra": "requests=28986 minor_gcs=280 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2462.5,
            "unit": "words/req",
            "extra": "requests=28986 minor_gcs=280 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 37.5,
            "unit": "words/req",
            "extra": "requests=28986 minor_gcs=280 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32079,
            "unit": "instr/req",
            "extra": "requests=46101 minor_gcs=162 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 884.4,
            "unit": "words/req",
            "extra": "requests=46101 minor_gcs=162 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.57,
            "unit": "words/req",
            "extra": "requests=46101 minor_gcs=162 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 70103,
            "unit": "instr/req",
            "extra": "requests=21786 minor_gcs=141 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1633.6,
            "unit": "words/req",
            "extra": "requests=21786 minor_gcs=141 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 46.9,
            "unit": "words/req",
            "extra": "requests=21786 minor_gcs=141 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300387,
            "unit": "instr/req",
            "extra": "requests=5173 minor_gcs=198 major_gcs=99"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1584.2,
            "unit": "words/req",
            "extra": "requests=5173 minor_gcs=198 major_gcs=99"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 123.92,
            "unit": "words/req",
            "extra": "requests=5173 minor_gcs=198 major_gcs=99"
          }
        ]
      },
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
          "id": "d1e728ebe0a948a004c5ce4e16808cbe85ebe78e",
          "message": "Merge pull request #10 from davesnx/t-aud-f02\n\nache-miou: a graceful stop ends a drained WebSocket whose client stays silent",
          "timestamp": "2026-11-30T20:16:28+01:00",
          "tree_id": "fe2951c0e05c2f4ede8ada64d79b6a9c25460b21",
          "url": "https://github.com/davesnx/ache/commit/d1e728ebe0a948a004c5ce4e16808cbe85ebe78e"
        },
        "date": 1796066776924,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15189,
            "unit": "instr/req",
            "extra": "requests=84221 minor_gcs=230 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 679.4,
            "unit": "words/req",
            "extra": "requests=84221 minor_gcs=230 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.39,
            "unit": "words/req",
            "extra": "requests=84221 minor_gcs=230 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37436,
            "unit": "instr/req",
            "extra": "requests=35072 minor_gcs=270 major_gcs=78"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1579.5,
            "unit": "words/req",
            "extra": "requests=35072 minor_gcs=270 major_gcs=78"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 134.97,
            "unit": "words/req",
            "extra": "requests=35072 minor_gcs=270 major_gcs=78"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24102,
            "unit": "instr/req",
            "extra": "requests=65824 minor_gcs=225 major_gcs=21"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 856.1,
            "unit": "words/req",
            "extra": "requests=65824 minor_gcs=225 major_gcs=21"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.66,
            "unit": "words/req",
            "extra": "requests=65824 minor_gcs=225 major_gcs=21"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 134103,
            "unit": "instr/req",
            "extra": "requests=12003 minor_gcs=416 major_gcs=98"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7357.8,
            "unit": "words/req",
            "extra": "requests=12003 minor_gcs=416 major_gcs=98"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 316.04,
            "unit": "words/req",
            "extra": "requests=12003 minor_gcs=416 major_gcs=98"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 347668,
            "unit": "instr/req",
            "extra": "requests=4178 minor_gcs=225 major_gcs=87"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7303.4,
            "unit": "words/req",
            "extra": "requests=4178 minor_gcs=225 major_gcs=87"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 419.38,
            "unit": "words/req",
            "extra": "requests=4178 minor_gcs=225 major_gcs=87"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15683,
            "unit": "instr/req",
            "extra": "requests=88512 minor_gcs=157 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=88512 minor_gcs=157 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.6,
            "unit": "words/req",
            "extra": "requests=88512 minor_gcs=157 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55141,
            "unit": "instr/req",
            "extra": "requests=20825 minor_gcs=229 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2768.3,
            "unit": "words/req",
            "extra": "requests=20825 minor_gcs=229 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 53.76,
            "unit": "words/req",
            "extra": "requests=20825 minor_gcs=229 major_gcs=17"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24616,
            "unit": "instr/req",
            "extra": "requests=67872 minor_gcs=168 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=67872 minor_gcs=168 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.11,
            "unit": "words/req",
            "extra": "requests=67872 minor_gcs=168 major_gcs=9"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113081,
            "unit": "instr/req",
            "extra": "requests=13641 minor_gcs=232 major_gcs=69"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3132.6,
            "unit": "words/req",
            "extra": "requests=13641 minor_gcs=232 major_gcs=69"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 116.9,
            "unit": "words/req",
            "extra": "requests=13641 minor_gcs=232 major_gcs=69"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 339271,
            "unit": "instr/req",
            "extra": "requests=4407 minor_gcs=164 major_gcs=82"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3005,
            "unit": "words/req",
            "extra": "requests=4407 minor_gcs=164 major_gcs=82"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.2,
            "unit": "words/req",
            "extra": "requests=4407 minor_gcs=164 major_gcs=82"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 22974,
            "unit": "instr/req",
            "extra": "requests=53886 minor_gcs=151 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 705.9,
            "unit": "words/req",
            "extra": "requests=53886 minor_gcs=151 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.16,
            "unit": "words/req",
            "extra": "requests=53886 minor_gcs=151 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46463,
            "unit": "instr/req",
            "extra": "requests=28150 minor_gcs=272 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2463.5,
            "unit": "words/req",
            "extra": "requests=28150 minor_gcs=272 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 37.57,
            "unit": "words/req",
            "extra": "requests=28150 minor_gcs=272 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32024,
            "unit": "instr/req",
            "extra": "requests=44742 minor_gcs=157 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 883.3,
            "unit": "words/req",
            "extra": "requests=44742 minor_gcs=157 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.13,
            "unit": "words/req",
            "extra": "requests=44742 minor_gcs=157 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69709,
            "unit": "instr/req",
            "extra": "requests=18600 minor_gcs=120 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1624.7,
            "unit": "words/req",
            "extra": "requests=18600 minor_gcs=120 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 44.5,
            "unit": "words/req",
            "extra": "requests=18600 minor_gcs=120 major_gcs=10"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300001,
            "unit": "instr/req",
            "extra": "requests=4872 minor_gcs=186 major_gcs=93"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1584.4,
            "unit": "words/req",
            "extra": "requests=4872 minor_gcs=186 major_gcs=93"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 124.15,
            "unit": "words/req",
            "extra": "requests=4872 minor_gcs=186 major_gcs=93"
          }
        ]
      },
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
          "id": "10083b562e94aa6dc9eafec9cc4186f39ee84ecb",
          "message": "Merge pull request #23 from davesnx/t-aud-f09\n\nache-miou: recheck a read whose phase has no timeout, so a WebSocket gets its idle close back",
          "timestamp": "2026-11-30T20:16:37+01:00",
          "tree_id": "c41f71120cf17b43ee4889b97337f30cd726c73f",
          "url": "https://github.com/davesnx/ache/commit/10083b562e94aa6dc9eafec9cc4186f39ee84ecb"
        },
        "date": 1796066792969,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15177,
            "unit": "instr/req",
            "extra": "requests=159714 minor_gcs=435 major_gcs=42"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 679.1,
            "unit": "words/req",
            "extra": "requests=159714 minor_gcs=435 major_gcs=42"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.35,
            "unit": "words/req",
            "extra": "requests=159714 minor_gcs=435 major_gcs=42"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37312,
            "unit": "instr/req",
            "extra": "requests=67487 minor_gcs=526 major_gcs=149"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1578.5,
            "unit": "words/req",
            "extra": "requests=67487 minor_gcs=526 major_gcs=149"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 133.68,
            "unit": "words/req",
            "extra": "requests=67487 minor_gcs=526 major_gcs=149"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24124,
            "unit": "instr/req",
            "extra": "requests=121728 minor_gcs=417 major_gcs=40"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 856.5,
            "unit": "words/req",
            "extra": "requests=121728 minor_gcs=417 major_gcs=40"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.77,
            "unit": "words/req",
            "extra": "requests=121728 minor_gcs=417 major_gcs=40"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 133089,
            "unit": "instr/req",
            "extra": "requests=23582 minor_gcs=850 major_gcs=189"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7371.7,
            "unit": "words/req",
            "extra": "requests=23582 minor_gcs=850 major_gcs=189"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 305.98,
            "unit": "words/req",
            "extra": "requests=23582 minor_gcs=850 major_gcs=189"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 346388,
            "unit": "instr/req",
            "extra": "requests=7360 minor_gcs=387 major_gcs=150"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7332.4,
            "unit": "words/req",
            "extra": "requests=7360 minor_gcs=387 major_gcs=150"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 399.81,
            "unit": "words/req",
            "extra": "requests=7360 minor_gcs=387 major_gcs=150"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15684,
            "unit": "instr/req",
            "extra": "requests=166400 minor_gcs=295 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=166400 minor_gcs=295 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.64,
            "unit": "words/req",
            "extra": "requests=166400 minor_gcs=295 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55105,
            "unit": "instr/req",
            "extra": "requests=39041 minor_gcs=428 major_gcs=30"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2768.1,
            "unit": "words/req",
            "extra": "requests=39041 minor_gcs=428 major_gcs=30"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 53.71,
            "unit": "words/req",
            "extra": "requests=39041 minor_gcs=428 major_gcs=30"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24616,
            "unit": "instr/req",
            "extra": "requests=127224 minor_gcs=313 major_gcs=18"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=127224 minor_gcs=313 major_gcs=18"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.05,
            "unit": "words/req",
            "extra": "requests=127224 minor_gcs=313 major_gcs=18"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113265,
            "unit": "instr/req",
            "extra": "requests=25407 minor_gcs=433 major_gcs=130"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3130.9,
            "unit": "words/req",
            "extra": "requests=25407 minor_gcs=433 major_gcs=130"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 116.88,
            "unit": "words/req",
            "extra": "requests=25407 minor_gcs=433 major_gcs=130"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 339182,
            "unit": "instr/req",
            "extra": "requests=8067 minor_gcs=300 major_gcs=150"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3005.9,
            "unit": "words/req",
            "extra": "requests=8067 minor_gcs=300 major_gcs=150"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.66,
            "unit": "words/req",
            "extra": "requests=8067 minor_gcs=300 major_gcs=150"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23109,
            "unit": "instr/req",
            "extra": "requests=105103 minor_gcs=296 major_gcs=25"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 707.9,
            "unit": "words/req",
            "extra": "requests=105103 minor_gcs=296 major_gcs=25"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.82,
            "unit": "words/req",
            "extra": "requests=105103 minor_gcs=296 major_gcs=25"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46418,
            "unit": "instr/req",
            "extra": "requests=56899 minor_gcs=550 major_gcs=30"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2464.4,
            "unit": "words/req",
            "extra": "requests=56899 minor_gcs=550 major_gcs=30"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 37.72,
            "unit": "words/req",
            "extra": "requests=56899 minor_gcs=550 major_gcs=30"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32070,
            "unit": "instr/req",
            "extra": "requests=85577 minor_gcs=302 major_gcs=25"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 884,
            "unit": "words/req",
            "extra": "requests=85577 minor_gcs=302 major_gcs=25"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.49,
            "unit": "words/req",
            "extra": "requests=85577 minor_gcs=302 major_gcs=25"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 70065,
            "unit": "instr/req",
            "extra": "requests=36353 minor_gcs=236 major_gcs=20"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1632.9,
            "unit": "words/req",
            "extra": "requests=36353 minor_gcs=236 major_gcs=20"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 46.93,
            "unit": "words/req",
            "extra": "requests=36353 minor_gcs=236 major_gcs=20"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 298891,
            "unit": "instr/req",
            "extra": "requests=8602 minor_gcs=319 major_gcs=159"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1577.8,
            "unit": "words/req",
            "extra": "requests=8602 minor_gcs=319 major_gcs=159"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 119.18,
            "unit": "words/req",
            "extra": "requests=8602 minor_gcs=319 major_gcs=159"
          }
        ]
      },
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
          "id": "ee308670e09d925fee1ef6d43a6c50891813ae16",
          "message": "Merge pull request #11 from davesnx/t-aud-f03\n\nClient: no connection reuse after a request body shorter than its Content-Length",
          "timestamp": "2026-11-30T20:16:45+01:00",
          "tree_id": "77a75b6ed9e1dde3a74b95d948e09cc902c853c1",
          "url": "https://github.com/davesnx/ache/commit/ee308670e09d925fee1ef6d43a6c50891813ae16"
        },
        "date": 1796066811972,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15845,
            "unit": "instr/req",
            "extra": "requests=121393 minor_gcs=340 major_gcs=36"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 694.2,
            "unit": "words/req",
            "extra": "requests=121393 minor_gcs=340 major_gcs=36"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 23.37,
            "unit": "words/req",
            "extra": "requests=121393 minor_gcs=340 major_gcs=36"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37063,
            "unit": "instr/req",
            "extra": "requests=55605 minor_gcs=430 major_gcs=122"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1575,
            "unit": "words/req",
            "extra": "requests=55605 minor_gcs=430 major_gcs=122"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 131.53,
            "unit": "words/req",
            "extra": "requests=55605 minor_gcs=430 major_gcs=122"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24773,
            "unit": "instr/req",
            "extra": "requests=95658 minor_gcs=335 major_gcs=35"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 870.2,
            "unit": "words/req",
            "extra": "requests=95658 minor_gcs=335 major_gcs=35"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 28.91,
            "unit": "words/req",
            "extra": "requests=95658 minor_gcs=335 major_gcs=35"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 134357,
            "unit": "instr/req",
            "extra": "requests=18064 minor_gcs=652 major_gcs=145"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7405.2,
            "unit": "words/req",
            "extra": "requests=18064 minor_gcs=652 major_gcs=145"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 311.44,
            "unit": "words/req",
            "extra": "requests=18064 minor_gcs=652 major_gcs=145"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 340838,
            "unit": "instr/req",
            "extra": "requests=6779 minor_gcs=335 major_gcs=138"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7294.2,
            "unit": "words/req",
            "extra": "requests=6779 minor_gcs=335 major_gcs=138"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 348.15,
            "unit": "words/req",
            "extra": "requests=6779 minor_gcs=335 major_gcs=138"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15639,
            "unit": "instr/req",
            "extra": "requests=136000 minor_gcs=240 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=136000 minor_gcs=240 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.38,
            "unit": "words/req",
            "extra": "requests=136000 minor_gcs=240 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55037,
            "unit": "instr/req",
            "extra": "requests=25092 minor_gcs=275 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2768.1,
            "unit": "words/req",
            "extra": "requests=25092 minor_gcs=275 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 53.55,
            "unit": "words/req",
            "extra": "requests=25092 minor_gcs=275 major_gcs=19"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24555,
            "unit": "instr/req",
            "extra": "requests=101587 minor_gcs=250 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=101587 minor_gcs=250 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 11.71,
            "unit": "words/req",
            "extra": "requests=101587 minor_gcs=250 major_gcs=13"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113360,
            "unit": "instr/req",
            "extra": "requests=21449 minor_gcs=367 major_gcs=110"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3131.9,
            "unit": "words/req",
            "extra": "requests=21449 minor_gcs=367 major_gcs=110"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 117.55,
            "unit": "words/req",
            "extra": "requests=21449 minor_gcs=367 major_gcs=110"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338759,
            "unit": "instr/req",
            "extra": "requests=6713 minor_gcs=248 major_gcs=124"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3005.2,
            "unit": "words/req",
            "extra": "requests=6713 minor_gcs=248 major_gcs=124"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 127.84,
            "unit": "words/req",
            "extra": "requests=6713 minor_gcs=248 major_gcs=124"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23197,
            "unit": "instr/req",
            "extra": "requests=83842 minor_gcs=237 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 711.3,
            "unit": "words/req",
            "extra": "requests=83842 minor_gcs=237 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 20.25,
            "unit": "words/req",
            "extra": "requests=83842 minor_gcs=237 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46405,
            "unit": "instr/req",
            "extra": "requests=36820 minor_gcs=356 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2464.5,
            "unit": "words/req",
            "extra": "requests=36820 minor_gcs=356 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 37.66,
            "unit": "words/req",
            "extra": "requests=36820 minor_gcs=356 major_gcs=19"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32249,
            "unit": "instr/req",
            "extra": "requests=68251 minor_gcs=242 major_gcs=21"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 888.3,
            "unit": "words/req",
            "extra": "requests=68251 minor_gcs=242 major_gcs=21"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 25.42,
            "unit": "words/req",
            "extra": "requests=68251 minor_gcs=242 major_gcs=21"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69861,
            "unit": "instr/req",
            "extra": "requests=31234 minor_gcs=203 major_gcs=17"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1629.4,
            "unit": "words/req",
            "extra": "requests=31234 minor_gcs=203 major_gcs=17"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 45.72,
            "unit": "words/req",
            "extra": "requests=31234 minor_gcs=203 major_gcs=17"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 299060,
            "unit": "instr/req",
            "extra": "requests=7486 minor_gcs=278 major_gcs=139"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1579.5,
            "unit": "words/req",
            "extra": "requests=7486 minor_gcs=278 major_gcs=139"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 119.72,
            "unit": "words/req",
            "extra": "requests=7486 minor_gcs=278 major_gcs=139"
          }
        ]
      },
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
          "id": "79e59970c686c99851dd5e3a0805ae2075744d7b",
          "message": "Merge pull request #12 from davesnx/t-aud-f18\n\nRemove public functions with no caller before 1.0",
          "timestamp": "2026-11-30T20:16:54+01:00",
          "tree_id": "57518b7eceb70d465cd07e839e8dcc54065a9b63",
          "url": "https://github.com/davesnx/ache/commit/79e59970c686c99851dd5e3a0805ae2075744d7b"
        },
        "date": 1796066801977,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15327,
            "unit": "instr/req",
            "extra": "requests=84378 minor_gcs=231 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 682.5,
            "unit": "words/req",
            "extra": "requests=84378 minor_gcs=231 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 21.07,
            "unit": "words/req",
            "extra": "requests=84378 minor_gcs=231 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37331,
            "unit": "instr/req",
            "extra": "requests=37184 minor_gcs=290 major_gcs=81"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1578,
            "unit": "words/req",
            "extra": "requests=37184 minor_gcs=290 major_gcs=81"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 133.7,
            "unit": "words/req",
            "extra": "requests=37184 minor_gcs=290 major_gcs=81"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24386,
            "unit": "instr/req",
            "extra": "requests=64897 minor_gcs=224 major_gcs=23"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 860.8,
            "unit": "words/req",
            "extra": "requests=64897 minor_gcs=224 major_gcs=23"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 26.96,
            "unit": "words/req",
            "extra": "requests=64897 minor_gcs=224 major_gcs=23"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 134144,
            "unit": "instr/req",
            "extra": "requests=13402 minor_gcs=485 major_gcs=108"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7394.6,
            "unit": "words/req",
            "extra": "requests=13402 minor_gcs=485 major_gcs=108"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 312.16,
            "unit": "words/req",
            "extra": "requests=13402 minor_gcs=485 major_gcs=108"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 348167,
            "unit": "instr/req",
            "extra": "requests=4662 minor_gcs=243 major_gcs=94"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7361.6,
            "unit": "words/req",
            "extra": "requests=4662 minor_gcs=243 major_gcs=94"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 413.27,
            "unit": "words/req",
            "extra": "requests=4662 minor_gcs=243 major_gcs=94"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15667,
            "unit": "instr/req",
            "extra": "requests=92418 minor_gcs=163 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=92418 minor_gcs=163 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.62,
            "unit": "words/req",
            "extra": "requests=92418 minor_gcs=163 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 54958,
            "unit": "instr/req",
            "extra": "requests=21347 minor_gcs=234 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2767.2,
            "unit": "words/req",
            "extra": "requests=21347 minor_gcs=234 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 52.08,
            "unit": "words/req",
            "extra": "requests=21347 minor_gcs=234 major_gcs=16"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24643,
            "unit": "instr/req",
            "extra": "requests=69920 minor_gcs=173 major_gcs=10"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=69920 minor_gcs=173 major_gcs=10"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.18,
            "unit": "words/req",
            "extra": "requests=69920 minor_gcs=173 major_gcs=10"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 112938,
            "unit": "instr/req",
            "extra": "requests=15907 minor_gcs=270 major_gcs=80"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3131.9,
            "unit": "words/req",
            "extra": "requests=15907 minor_gcs=270 major_gcs=80"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 116.71,
            "unit": "words/req",
            "extra": "requests=15907 minor_gcs=270 major_gcs=80"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338769,
            "unit": "instr/req",
            "extra": "requests=4831 minor_gcs=179 major_gcs=89"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3005.7,
            "unit": "words/req",
            "extra": "requests=4831 minor_gcs=179 major_gcs=89"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.14,
            "unit": "words/req",
            "extra": "requests=4831 minor_gcs=179 major_gcs=89"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23051,
            "unit": "instr/req",
            "extra": "requests=57476 minor_gcs=162 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 706.7,
            "unit": "words/req",
            "extra": "requests=57476 minor_gcs=162 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.6,
            "unit": "words/req",
            "extra": "requests=57476 minor_gcs=162 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46461,
            "unit": "instr/req",
            "extra": "requests=28883 minor_gcs=279 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2463.6,
            "unit": "words/req",
            "extra": "requests=28883 minor_gcs=279 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 37.59,
            "unit": "words/req",
            "extra": "requests=28883 minor_gcs=279 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32092,
            "unit": "instr/req",
            "extra": "requests=48004 minor_gcs=169 major_gcs=14"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 884.3,
            "unit": "words/req",
            "extra": "requests=48004 minor_gcs=169 major_gcs=14"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.67,
            "unit": "words/req",
            "extra": "requests=48004 minor_gcs=169 major_gcs=14"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 70093,
            "unit": "instr/req",
            "extra": "requests=21962 minor_gcs=143 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1632.8,
            "unit": "words/req",
            "extra": "requests=21962 minor_gcs=143 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 47.07,
            "unit": "words/req",
            "extra": "requests=21962 minor_gcs=143 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300169,
            "unit": "instr/req",
            "extra": "requests=5374 minor_gcs=205 major_gcs=102"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1583.5,
            "unit": "words/req",
            "extra": "requests=5374 minor_gcs=205 major_gcs=102"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 123.68,
            "unit": "words/req",
            "extra": "requests=5374 minor_gcs=205 major_gcs=102"
          }
        ]
      },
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
          "id": "8d97b35a6d570f720b8fb049b273bec8b41b2f2f",
          "message": "Merge pull request #14 from davesnx/t-aud-f01\n\nBody.Writer: check ?off and ?len of write_string, write_bigstring and schedule_bigstring",
          "timestamp": "2026-11-30T20:17:04+01:00",
          "tree_id": "073d2c1267b389c82e5438b18b7efb272c7f82b8",
          "url": "https://github.com/davesnx/ache/commit/8d97b35a6d570f720b8fb049b273bec8b41b2f2f"
        },
        "date": 1796066782871,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15201,
            "unit": "instr/req",
            "extra": "requests=85159 minor_gcs=233 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 679,
            "unit": "words/req",
            "extra": "requests=85159 minor_gcs=233 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.43,
            "unit": "words/req",
            "extra": "requests=85159 minor_gcs=233 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37295,
            "unit": "instr/req",
            "extra": "requests=34923 minor_gcs=265 major_gcs=77"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1579.9,
            "unit": "words/req",
            "extra": "requests=34923 minor_gcs=265 major_gcs=77"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 134.33,
            "unit": "words/req",
            "extra": "requests=34923 minor_gcs=265 major_gcs=77"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24126,
            "unit": "instr/req",
            "extra": "requests=63921 minor_gcs=220 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 856,
            "unit": "words/req",
            "extra": "requests=63921 minor_gcs=220 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.83,
            "unit": "words/req",
            "extra": "requests=63921 minor_gcs=220 major_gcs=22"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 133323,
            "unit": "instr/req",
            "extra": "requests=11692 minor_gcs=415 major_gcs=95"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7354,
            "unit": "words/req",
            "extra": "requests=11692 minor_gcs=415 major_gcs=95"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 310.53,
            "unit": "words/req",
            "extra": "requests=11692 minor_gcs=415 major_gcs=95"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 345666,
            "unit": "instr/req",
            "extra": "requests=4103 minor_gcs=213 major_gcs=84"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7299.1,
            "unit": "words/req",
            "extra": "requests=4103 minor_gcs=213 major_gcs=84"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 402.54,
            "unit": "words/req",
            "extra": "requests=4103 minor_gcs=213 major_gcs=84"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15677,
            "unit": "instr/req",
            "extra": "requests=88160 minor_gcs=156 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=88160 minor_gcs=156 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.62,
            "unit": "words/req",
            "extra": "requests=88160 minor_gcs=156 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 54902,
            "unit": "instr/req",
            "extra": "requests=20316 minor_gcs=222 major_gcs=15"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2767.1,
            "unit": "words/req",
            "extra": "requests=20316 minor_gcs=222 major_gcs=15"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 51.73,
            "unit": "words/req",
            "extra": "requests=20316 minor_gcs=222 major_gcs=15"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24591,
            "unit": "instr/req",
            "extra": "requests=67487 minor_gcs=166 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=67487 minor_gcs=166 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.09,
            "unit": "words/req",
            "extra": "requests=67487 minor_gcs=166 major_gcs=9"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113106,
            "unit": "instr/req",
            "extra": "requests=13731 minor_gcs=234 major_gcs=70"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3131.7,
            "unit": "words/req",
            "extra": "requests=13731 minor_gcs=234 major_gcs=70"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 117,
            "unit": "words/req",
            "extra": "requests=13731 minor_gcs=234 major_gcs=70"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338468,
            "unit": "instr/req",
            "extra": "requests=4333 minor_gcs=160 major_gcs=80"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3005.8,
            "unit": "words/req",
            "extra": "requests=4333 minor_gcs=160 major_gcs=80"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 127.59,
            "unit": "words/req",
            "extra": "requests=4333 minor_gcs=160 major_gcs=80"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23002,
            "unit": "instr/req",
            "extra": "requests=52402 minor_gcs=147 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 706,
            "unit": "words/req",
            "extra": "requests=52402 minor_gcs=147 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.16,
            "unit": "words/req",
            "extra": "requests=52402 minor_gcs=147 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46427,
            "unit": "instr/req",
            "extra": "requests=28088 minor_gcs=271 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2463.5,
            "unit": "words/req",
            "extra": "requests=28088 minor_gcs=271 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 37.56,
            "unit": "words/req",
            "extra": "requests=28088 minor_gcs=271 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 31951,
            "unit": "instr/req",
            "extra": "requests=43599 minor_gcs=153 major_gcs=12"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 882.8,
            "unit": "words/req",
            "extra": "requests=43599 minor_gcs=153 major_gcs=12"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.01,
            "unit": "words/req",
            "extra": "requests=43599 minor_gcs=153 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69627,
            "unit": "instr/req",
            "extra": "requests=18890 minor_gcs=122 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1623.7,
            "unit": "words/req",
            "extra": "requests=18890 minor_gcs=122 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 44.04,
            "unit": "words/req",
            "extra": "requests=18890 minor_gcs=122 major_gcs=10"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300412,
            "unit": "instr/req",
            "extra": "requests=4805 minor_gcs=185 major_gcs=92"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1585,
            "unit": "words/req",
            "extra": "requests=4805 minor_gcs=185 major_gcs=92"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 124.65,
            "unit": "words/req",
            "extra": "requests=4805 minor_gcs=185 major_gcs=92"
          }
        ]
      },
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
          "id": "e04ee25b17bac14437ff7b54f4066bc1110d9dc7",
          "message": "Merge pull request #15 from davesnx/t-aud-f04\n\nPackaging: lwt >= 5.7.0, cstruct >= 6.0.1, ache-eio-tls declares cstruct",
          "timestamp": "2026-11-30T20:17:12+01:00",
          "tree_id": "6adb43a4a66766d6805505cef37f62b2a938bf55",
          "url": "https://github.com/davesnx/ache/commit/e04ee25b17bac14437ff7b54f4066bc1110d9dc7"
        },
        "date": 1796066834705,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15220,
            "unit": "instr/req",
            "extra": "requests=108935 minor_gcs=297 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 679.9,
            "unit": "words/req",
            "extra": "requests=108935 minor_gcs=297 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.55,
            "unit": "words/req",
            "extra": "requests=108935 minor_gcs=297 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37187,
            "unit": "instr/req",
            "extra": "requests=43904 minor_gcs=343 major_gcs=95"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1576.3,
            "unit": "words/req",
            "extra": "requests=43904 minor_gcs=343 major_gcs=95"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 132.2,
            "unit": "words/req",
            "extra": "requests=43904 minor_gcs=343 major_gcs=95"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24152,
            "unit": "instr/req",
            "extra": "requests=78932 minor_gcs=271 major_gcs=26"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 856.7,
            "unit": "words/req",
            "extra": "requests=78932 minor_gcs=271 major_gcs=26"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.9,
            "unit": "words/req",
            "extra": "requests=78932 minor_gcs=271 major_gcs=26"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 133975,
            "unit": "instr/req",
            "extra": "requests=13810 minor_gcs=480 major_gcs=113"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7351.3,
            "unit": "words/req",
            "extra": "requests=13810 minor_gcs=480 major_gcs=113"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 315.3,
            "unit": "words/req",
            "extra": "requests=13810 minor_gcs=480 major_gcs=113"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 347595,
            "unit": "instr/req",
            "extra": "requests=5065 minor_gcs=268 major_gcs=104"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7331.4,
            "unit": "words/req",
            "extra": "requests=5065 minor_gcs=268 major_gcs=104"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 408.51,
            "unit": "words/req",
            "extra": "requests=5065 minor_gcs=268 major_gcs=104"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15697,
            "unit": "instr/req",
            "extra": "requests=106978 minor_gcs=189 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=106978 minor_gcs=189 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.65,
            "unit": "words/req",
            "extra": "requests=106978 minor_gcs=189 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 54989,
            "unit": "instr/req",
            "extra": "requests=21621 minor_gcs=237 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2767.1,
            "unit": "words/req",
            "extra": "requests=21621 minor_gcs=237 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 52.02,
            "unit": "words/req",
            "extra": "requests=21621 minor_gcs=237 major_gcs=17"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24642,
            "unit": "instr/req",
            "extra": "requests=82754 minor_gcs=205 major_gcs=12"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=82754 minor_gcs=205 major_gcs=12"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.14,
            "unit": "words/req",
            "extra": "requests=82754 minor_gcs=205 major_gcs=12"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113218,
            "unit": "instr/req",
            "extra": "requests=16830 minor_gcs=287 major_gcs=86"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3132,
            "unit": "words/req",
            "extra": "requests=16830 minor_gcs=287 major_gcs=86"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 116.97,
            "unit": "words/req",
            "extra": "requests=16830 minor_gcs=287 major_gcs=86"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338910,
            "unit": "instr/req",
            "extra": "requests=5248 minor_gcs=195 major_gcs=98"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3007,
            "unit": "words/req",
            "extra": "requests=5248 minor_gcs=195 major_gcs=98"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.59,
            "unit": "words/req",
            "extra": "requests=5248 minor_gcs=195 major_gcs=98"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23001,
            "unit": "instr/req",
            "extra": "requests=63040 minor_gcs=177 major_gcs=14"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 705.9,
            "unit": "words/req",
            "extra": "requests=63040 minor_gcs=177 major_gcs=14"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.15,
            "unit": "words/req",
            "extra": "requests=63040 minor_gcs=177 major_gcs=14"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46444,
            "unit": "instr/req",
            "extra": "requests=29292 minor_gcs=284 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2463.6,
            "unit": "words/req",
            "extra": "requests=29292 minor_gcs=284 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 37.74,
            "unit": "words/req",
            "extra": "requests=29292 minor_gcs=284 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 31992,
            "unit": "instr/req",
            "extra": "requests=51882 minor_gcs=182 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 882.8,
            "unit": "words/req",
            "extra": "requests=51882 minor_gcs=182 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 23.96,
            "unit": "words/req",
            "extra": "requests=51882 minor_gcs=182 major_gcs=15"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69579,
            "unit": "instr/req",
            "extra": "requests=23697 minor_gcs=153 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1624.2,
            "unit": "words/req",
            "extra": "requests=23697 minor_gcs=153 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 44.06,
            "unit": "words/req",
            "extra": "requests=23697 minor_gcs=153 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 299725,
            "unit": "instr/req",
            "extra": "requests=5832 minor_gcs=221 major_gcs=110"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1582.7,
            "unit": "words/req",
            "extra": "requests=5832 minor_gcs=221 major_gcs=110"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 122.76,
            "unit": "words/req",
            "extra": "requests=5832 minor_gcs=221 major_gcs=110"
          }
        ]
      },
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
          "id": "b2f75a0e8315c88f27a8f4c3e40c6f8ef8d46337",
          "message": "Merge pull request #16 from davesnx/t-aud-f07\n\nWebsocket.lingers answers the close timeout; runtimes drop their own flags",
          "timestamp": "2026-11-30T20:17:19+01:00",
          "tree_id": "8beef008676943201fb772859762d01ef96feabf",
          "url": "https://github.com/davesnx/ache/commit/b2f75a0e8315c88f27a8f4c3e40c6f8ef8d46337"
        },
        "date": 1796066847685,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15166,
            "unit": "instr/req",
            "extra": "requests=142494 minor_gcs=387 major_gcs=37"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 679.1,
            "unit": "words/req",
            "extra": "requests=142494 minor_gcs=387 major_gcs=37"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.28,
            "unit": "words/req",
            "extra": "requests=142494 minor_gcs=387 major_gcs=37"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37317,
            "unit": "instr/req",
            "extra": "requests=60275 minor_gcs=465 major_gcs=132"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1578.7,
            "unit": "words/req",
            "extra": "requests=60275 minor_gcs=465 major_gcs=132"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 133.73,
            "unit": "words/req",
            "extra": "requests=60275 minor_gcs=465 major_gcs=132"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24123,
            "unit": "instr/req",
            "extra": "requests=114384 minor_gcs=392 major_gcs=37"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 856.2,
            "unit": "words/req",
            "extra": "requests=114384 minor_gcs=392 major_gcs=37"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.76,
            "unit": "words/req",
            "extra": "requests=114384 minor_gcs=392 major_gcs=37"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 133760,
            "unit": "instr/req",
            "extra": "requests=21647 minor_gcs=784 major_gcs=174"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7388,
            "unit": "words/req",
            "extra": "requests=21647 minor_gcs=784 major_gcs=174"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 308.78,
            "unit": "words/req",
            "extra": "requests=21647 minor_gcs=784 major_gcs=174"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 346488,
            "unit": "instr/req",
            "extra": "requests=7053 minor_gcs=369 major_gcs=145"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7339.6,
            "unit": "words/req",
            "extra": "requests=7053 minor_gcs=369 major_gcs=145"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 400.15,
            "unit": "words/req",
            "extra": "requests=7053 minor_gcs=369 major_gcs=145"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15686,
            "unit": "instr/req",
            "extra": "requests=147552 minor_gcs=261 major_gcs=15"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=147552 minor_gcs=261 major_gcs=15"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.62,
            "unit": "words/req",
            "extra": "requests=147552 minor_gcs=261 major_gcs=15"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 54953,
            "unit": "instr/req",
            "extra": "requests=35778 minor_gcs=390 major_gcs=27"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2761.1,
            "unit": "words/req",
            "extra": "requests=35778 minor_gcs=390 major_gcs=27"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 52.09,
            "unit": "words/req",
            "extra": "requests=35778 minor_gcs=390 major_gcs=27"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24614,
            "unit": "instr/req",
            "extra": "requests=105720 minor_gcs=260 major_gcs=15"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=105720 minor_gcs=260 major_gcs=15"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.03,
            "unit": "words/req",
            "extra": "requests=105720 minor_gcs=260 major_gcs=15"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113167,
            "unit": "instr/req",
            "extra": "requests=23769 minor_gcs=405 major_gcs=121"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3131.3,
            "unit": "words/req",
            "extra": "requests=23769 minor_gcs=405 major_gcs=121"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 116.99,
            "unit": "words/req",
            "extra": "requests=23769 minor_gcs=405 major_gcs=121"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338865,
            "unit": "instr/req",
            "extra": "requests=7592 minor_gcs=282 major_gcs=141"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3006.4,
            "unit": "words/req",
            "extra": "requests=7592 minor_gcs=282 major_gcs=141"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 127.73,
            "unit": "words/req",
            "extra": "requests=7592 minor_gcs=282 major_gcs=141"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23019,
            "unit": "instr/req",
            "extra": "requests=93364 minor_gcs=262 major_gcs=21"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 706.8,
            "unit": "words/req",
            "extra": "requests=93364 minor_gcs=262 major_gcs=21"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.38,
            "unit": "words/req",
            "extra": "requests=93364 minor_gcs=262 major_gcs=21"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46423,
            "unit": "instr/req",
            "extra": "requests=54715 minor_gcs=528 major_gcs=29"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2459.5,
            "unit": "words/req",
            "extra": "requests=54715 minor_gcs=528 major_gcs=29"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 37.49,
            "unit": "words/req",
            "extra": "requests=54715 minor_gcs=528 major_gcs=29"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32046,
            "unit": "instr/req",
            "extra": "requests=78642 minor_gcs=276 major_gcs=22"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 884.2,
            "unit": "words/req",
            "extra": "requests=78642 minor_gcs=276 major_gcs=22"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.44,
            "unit": "words/req",
            "extra": "requests=78642 minor_gcs=276 major_gcs=22"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 70259,
            "unit": "instr/req",
            "extra": "requests=32836 minor_gcs=214 major_gcs=18"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1636.5,
            "unit": "words/req",
            "extra": "requests=32836 minor_gcs=214 major_gcs=18"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 47.9,
            "unit": "words/req",
            "extra": "requests=32836 minor_gcs=214 major_gcs=18"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 299116,
            "unit": "instr/req",
            "extra": "requests=7756 minor_gcs=289 major_gcs=145"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1579.2,
            "unit": "words/req",
            "extra": "requests=7756 minor_gcs=289 major_gcs=145"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 119.78,
            "unit": "words/req",
            "extra": "requests=7756 minor_gcs=289 major_gcs=145"
          }
        ]
      },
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
          "id": "4e2ab6e5e1fedcdebea89697b3cf69a3991b66fa",
          "message": "Merge pull request #17 from davesnx/t-aud-ci\n\nCI: checks on stacked PRs, read-only token, pinned actions, nightly fuzz, one build",
          "timestamp": "2026-11-30T20:17:27+01:00",
          "tree_id": "f4d271a30ef1b2c18ce4cb009a9fb113e51e75f5",
          "url": "https://github.com/davesnx/ache/commit/4e2ab6e5e1fedcdebea89697b3cf69a3991b66fa"
        },
        "date": 1796066824295,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15152,
            "unit": "instr/req",
            "extra": "requests=86868 minor_gcs=236 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 678.8,
            "unit": "words/req",
            "extra": "requests=86868 minor_gcs=236 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.25,
            "unit": "words/req",
            "extra": "requests=86868 minor_gcs=236 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37397,
            "unit": "instr/req",
            "extra": "requests=35264 minor_gcs=264 major_gcs=78"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1578.8,
            "unit": "words/req",
            "extra": "requests=35264 minor_gcs=264 major_gcs=78"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 134.88,
            "unit": "words/req",
            "extra": "requests=35264 minor_gcs=264 major_gcs=78"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24080,
            "unit": "instr/req",
            "extra": "requests=66269 minor_gcs=226 major_gcs=21"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 855.9,
            "unit": "words/req",
            "extra": "requests=66269 minor_gcs=226 major_gcs=21"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.58,
            "unit": "words/req",
            "extra": "requests=66269 minor_gcs=226 major_gcs=21"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 134169,
            "unit": "instr/req",
            "extra": "requests=12326 minor_gcs=419 major_gcs=100"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7348.2,
            "unit": "words/req",
            "extra": "requests=12326 minor_gcs=419 major_gcs=100"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 318.79,
            "unit": "words/req",
            "extra": "requests=12326 minor_gcs=419 major_gcs=100"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 345453,
            "unit": "instr/req",
            "extra": "requests=4200 minor_gcs=220 major_gcs=87"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7285.7,
            "unit": "words/req",
            "extra": "requests=4200 minor_gcs=220 major_gcs=87"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 398.39,
            "unit": "words/req",
            "extra": "requests=4200 minor_gcs=220 major_gcs=87"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15670,
            "unit": "instr/req",
            "extra": "requests=88679 minor_gcs=156 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=88679 minor_gcs=156 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.56,
            "unit": "words/req",
            "extra": "requests=88679 minor_gcs=156 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 54974,
            "unit": "instr/req",
            "extra": "requests=20469 minor_gcs=223 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2761,
            "unit": "words/req",
            "extra": "requests=20469 minor_gcs=223 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 52.03,
            "unit": "words/req",
            "extra": "requests=20469 minor_gcs=223 major_gcs=16"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24625,
            "unit": "instr/req",
            "extra": "requests=69243 minor_gcs=171 major_gcs=10"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=69243 minor_gcs=171 major_gcs=10"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.09,
            "unit": "words/req",
            "extra": "requests=69243 minor_gcs=171 major_gcs=10"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113211,
            "unit": "instr/req",
            "extra": "requests=13814 minor_gcs=236 major_gcs=71"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3131.4,
            "unit": "words/req",
            "extra": "requests=13814 minor_gcs=236 major_gcs=71"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 117.16,
            "unit": "words/req",
            "extra": "requests=13814 minor_gcs=236 major_gcs=71"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338643,
            "unit": "instr/req",
            "extra": "requests=4430 minor_gcs=164 major_gcs=82"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3007,
            "unit": "words/req",
            "extra": "requests=4430 minor_gcs=164 major_gcs=82"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.21,
            "unit": "words/req",
            "extra": "requests=4430 minor_gcs=164 major_gcs=82"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 22990,
            "unit": "instr/req",
            "extra": "requests=52586 minor_gcs=147 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 705.8,
            "unit": "words/req",
            "extra": "requests=52586 minor_gcs=147 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.05,
            "unit": "words/req",
            "extra": "requests=52586 minor_gcs=147 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46471,
            "unit": "instr/req",
            "extra": "requests=27984 minor_gcs=270 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2459.5,
            "unit": "words/req",
            "extra": "requests=27984 minor_gcs=270 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 37.48,
            "unit": "words/req",
            "extra": "requests=27984 minor_gcs=270 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32016,
            "unit": "instr/req",
            "extra": "requests=44804 minor_gcs=158 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 882.8,
            "unit": "words/req",
            "extra": "requests=44804 minor_gcs=158 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.1,
            "unit": "words/req",
            "extra": "requests=44804 minor_gcs=158 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69614,
            "unit": "instr/req",
            "extra": "requests=19028 minor_gcs=123 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1622.6,
            "unit": "words/req",
            "extra": "requests=19028 minor_gcs=123 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.86,
            "unit": "words/req",
            "extra": "requests=19028 minor_gcs=123 major_gcs=10"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300300,
            "unit": "instr/req",
            "extra": "requests=4856 minor_gcs=187 major_gcs=94"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1584.9,
            "unit": "words/req",
            "extra": "requests=4856 minor_gcs=187 major_gcs=94"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 124.02,
            "unit": "words/req",
            "extra": "requests=4856 minor_gcs=187 major_gcs=94"
          }
        ]
      },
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
          "id": "868e1bf40e99e42b05af046c2aa5955e86dca8a1",
          "message": "Merge pull request #18 from davesnx/t-aud-f16\n\nPublish the decision log and add CONTRIBUTING.md",
          "timestamp": "2026-11-30T20:17:36+01:00",
          "tree_id": "7bf738f7e3a1700c400f72d076a15e0b0b6f6569",
          "url": "https://github.com/davesnx/ache/commit/868e1bf40e99e42b05af046c2aa5955e86dca8a1"
        },
        "date": 1796066823095,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15163,
            "unit": "instr/req",
            "extra": "requests=80621 minor_gcs=219 major_gcs=21"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 678.8,
            "unit": "words/req",
            "extra": "requests=80621 minor_gcs=219 major_gcs=21"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.28,
            "unit": "words/req",
            "extra": "requests=80621 minor_gcs=219 major_gcs=21"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37316,
            "unit": "instr/req",
            "extra": "requests=34351 minor_gcs=258 major_gcs=76"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1580.8,
            "unit": "words/req",
            "extra": "requests=34351 minor_gcs=258 major_gcs=76"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 134.77,
            "unit": "words/req",
            "extra": "requests=34351 minor_gcs=258 major_gcs=76"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24139,
            "unit": "instr/req",
            "extra": "requests=62196 minor_gcs=214 major_gcs=21"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 856.2,
            "unit": "words/req",
            "extra": "requests=62196 minor_gcs=214 major_gcs=21"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.79,
            "unit": "words/req",
            "extra": "requests=62196 minor_gcs=214 major_gcs=21"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 132975,
            "unit": "instr/req",
            "extra": "requests=11084 minor_gcs=394 major_gcs=89"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7356.9,
            "unit": "words/req",
            "extra": "requests=11084 minor_gcs=394 major_gcs=89"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 307.52,
            "unit": "words/req",
            "extra": "requests=11084 minor_gcs=394 major_gcs=89"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 344250,
            "unit": "instr/req",
            "extra": "requests=3997 minor_gcs=203 major_gcs=82"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7259.4,
            "unit": "words/req",
            "extra": "requests=3997 minor_gcs=203 major_gcs=82"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 396.47,
            "unit": "words/req",
            "extra": "requests=3997 minor_gcs=203 major_gcs=82"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15674,
            "unit": "instr/req",
            "extra": "requests=82432 minor_gcs=146 major_gcs=8"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=82432 minor_gcs=146 major_gcs=8"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.64,
            "unit": "words/req",
            "extra": "requests=82432 minor_gcs=146 major_gcs=8"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 54939,
            "unit": "instr/req",
            "extra": "requests=20005 minor_gcs=218 major_gcs=15"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2761.1,
            "unit": "words/req",
            "extra": "requests=20005 minor_gcs=218 major_gcs=15"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 52.15,
            "unit": "words/req",
            "extra": "requests=20005 minor_gcs=218 major_gcs=15"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24602,
            "unit": "instr/req",
            "extra": "requests=62624 minor_gcs=154 major_gcs=8"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=62624 minor_gcs=154 major_gcs=8"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.08,
            "unit": "words/req",
            "extra": "requests=62624 minor_gcs=154 major_gcs=8"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113203,
            "unit": "instr/req",
            "extra": "requests=12511 minor_gcs=213 major_gcs=64"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3131.6,
            "unit": "words/req",
            "extra": "requests=12511 minor_gcs=213 major_gcs=64"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 116.73,
            "unit": "words/req",
            "extra": "requests=12511 minor_gcs=213 major_gcs=64"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 339703,
            "unit": "instr/req",
            "extra": "requests=3868 minor_gcs=145 major_gcs=72"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3006.5,
            "unit": "words/req",
            "extra": "requests=3868 minor_gcs=145 major_gcs=72"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.07,
            "unit": "words/req",
            "extra": "requests=3868 minor_gcs=145 major_gcs=72"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23000,
            "unit": "instr/req",
            "extra": "requests=48744 minor_gcs=137 major_gcs=11"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 705.9,
            "unit": "words/req",
            "extra": "requests=48744 minor_gcs=137 major_gcs=11"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.21,
            "unit": "words/req",
            "extra": "requests=48744 minor_gcs=137 major_gcs=11"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46410,
            "unit": "instr/req",
            "extra": "requests=27424 minor_gcs=264 major_gcs=14"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2459.4,
            "unit": "words/req",
            "extra": "requests=27424 minor_gcs=264 major_gcs=14"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 37.49,
            "unit": "words/req",
            "extra": "requests=27424 minor_gcs=264 major_gcs=14"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 31959,
            "unit": "instr/req",
            "extra": "requests=41198 minor_gcs=144 major_gcs=11"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 882.8,
            "unit": "words/req",
            "extra": "requests=41198 minor_gcs=144 major_gcs=11"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 23.94,
            "unit": "words/req",
            "extra": "requests=41198 minor_gcs=144 major_gcs=11"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69682,
            "unit": "instr/req",
            "extra": "requests=17656 minor_gcs=114 major_gcs=9"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1624.2,
            "unit": "words/req",
            "extra": "requests=17656 minor_gcs=114 major_gcs=9"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 44.39,
            "unit": "words/req",
            "extra": "requests=17656 minor_gcs=114 major_gcs=9"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300414,
            "unit": "instr/req",
            "extra": "requests=4619 minor_gcs=178 major_gcs=89"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1585.6,
            "unit": "words/req",
            "extra": "requests=4619 minor_gcs=178 major_gcs=89"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 124.17,
            "unit": "words/req",
            "extra": "requests=4619 minor_gcs=178 major_gcs=89"
          }
        ]
      },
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
          "id": "99fbf50f7c06be0c29a16e2ed77f4356a01b4029",
          "message": "Merge pull request #19 from davesnx/t-aud-f17\n\nWrite path rejects the bytes the parser rejects",
          "timestamp": "2026-11-30T20:17:43+01:00",
          "tree_id": "2946dedb531ca72874ee8238586749a6df925a13",
          "url": "https://github.com/davesnx/ache/commit/99fbf50f7c06be0c29a16e2ed77f4356a01b4029"
        },
        "date": 1796067016349,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15179,
            "unit": "instr/req",
            "extra": "requests=171398 minor_gcs=466 major_gcs=44"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 679.1,
            "unit": "words/req",
            "extra": "requests=171398 minor_gcs=466 major_gcs=44"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.33,
            "unit": "words/req",
            "extra": "requests=171398 minor_gcs=466 major_gcs=44"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37563,
            "unit": "instr/req",
            "extra": "requests=70419 minor_gcs=546 major_gcs=155"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1579.9,
            "unit": "words/req",
            "extra": "requests=70419 minor_gcs=546 major_gcs=155"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 134.79,
            "unit": "words/req",
            "extra": "requests=70419 minor_gcs=546 major_gcs=155"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24121,
            "unit": "instr/req",
            "extra": "requests=125479 minor_gcs=431 major_gcs=42"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 855.8,
            "unit": "words/req",
            "extra": "requests=125479 minor_gcs=431 major_gcs=42"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.71,
            "unit": "words/req",
            "extra": "requests=125479 minor_gcs=431 major_gcs=42"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 132830,
            "unit": "instr/req",
            "extra": "requests=25423 minor_gcs=907 major_gcs=205"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7352.9,
            "unit": "words/req",
            "extra": "requests=25423 minor_gcs=907 major_gcs=205"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 306.36,
            "unit": "words/req",
            "extra": "requests=25423 minor_gcs=907 major_gcs=205"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 346505,
            "unit": "instr/req",
            "extra": "requests=7704 minor_gcs=406 major_gcs=158"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7319.2,
            "unit": "words/req",
            "extra": "requests=7704 minor_gcs=406 major_gcs=158"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 402.72,
            "unit": "words/req",
            "extra": "requests=7704 minor_gcs=406 major_gcs=158"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15694,
            "unit": "instr/req",
            "extra": "requests=178211 minor_gcs=316 major_gcs=18"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=178211 minor_gcs=316 major_gcs=18"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.63,
            "unit": "words/req",
            "extra": "requests=178211 minor_gcs=316 major_gcs=18"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55087,
            "unit": "instr/req",
            "extra": "requests=41710 minor_gcs=455 major_gcs=32"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2761.1,
            "unit": "words/req",
            "extra": "requests=41710 minor_gcs=455 major_gcs=32"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 52.07,
            "unit": "words/req",
            "extra": "requests=41710 minor_gcs=455 major_gcs=32"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24618,
            "unit": "instr/req",
            "extra": "requests=131774 minor_gcs=324 major_gcs=18"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=131774 minor_gcs=324 major_gcs=18"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.04,
            "unit": "words/req",
            "extra": "requests=131774 minor_gcs=324 major_gcs=18"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113376,
            "unit": "instr/req",
            "extra": "requests=27096 minor_gcs=464 major_gcs=140"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3131.2,
            "unit": "words/req",
            "extra": "requests=27096 minor_gcs=464 major_gcs=140"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 117.65,
            "unit": "words/req",
            "extra": "requests=27096 minor_gcs=464 major_gcs=140"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338163,
            "unit": "instr/req",
            "extra": "requests=8244 minor_gcs=303 major_gcs=151"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3005.8,
            "unit": "words/req",
            "extra": "requests=8244 minor_gcs=303 major_gcs=151"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 127.62,
            "unit": "words/req",
            "extra": "requests=8244 minor_gcs=303 major_gcs=151"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23051,
            "unit": "instr/req",
            "extra": "requests=108250 minor_gcs=304 major_gcs=25"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 706.9,
            "unit": "words/req",
            "extra": "requests=108250 minor_gcs=304 major_gcs=25"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.39,
            "unit": "words/req",
            "extra": "requests=108250 minor_gcs=304 major_gcs=25"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46503,
            "unit": "instr/req",
            "extra": "requests=55970 minor_gcs=539 major_gcs=29"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2459.5,
            "unit": "words/req",
            "extra": "requests=55970 minor_gcs=539 major_gcs=29"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 37.46,
            "unit": "words/req",
            "extra": "requests=55970 minor_gcs=539 major_gcs=29"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32049,
            "unit": "instr/req",
            "extra": "requests=89209 minor_gcs=313 major_gcs=26"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 883.7,
            "unit": "words/req",
            "extra": "requests=89209 minor_gcs=313 major_gcs=26"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.2,
            "unit": "words/req",
            "extra": "requests=89209 minor_gcs=313 major_gcs=26"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 70020,
            "unit": "instr/req",
            "extra": "requests=37862 minor_gcs=246 major_gcs=21"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1630,
            "unit": "words/req",
            "extra": "requests=37862 minor_gcs=246 major_gcs=21"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 46.16,
            "unit": "words/req",
            "extra": "requests=37862 minor_gcs=246 major_gcs=21"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 298941,
            "unit": "instr/req",
            "extra": "requests=8852 minor_gcs=328 major_gcs=164"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1577.6,
            "unit": "words/req",
            "extra": "requests=8852 minor_gcs=328 major_gcs=164"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 118.75,
            "unit": "words/req",
            "extra": "requests=8852 minor_gcs=328 major_gcs=164"
          }
        ]
      },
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
          "id": "42de417a9f60c47f58baf34d2af27113f6ac6197",
          "message": "Merge pull request #21 from davesnx/t-aud-f10\n\nFix the encoder assertion after report_exn mid-write; fuzz write_calls_back",
          "timestamp": "2026-11-30T20:17:51+01:00",
          "tree_id": "70511bcb3d4d64facdfa1daab5fa80ed90f0fbfc",
          "url": "https://github.com/davesnx/ache/commit/42de417a9f60c47f58baf34d2af27113f6ac6197"
        },
        "date": 1796066868741,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15956,
            "unit": "instr/req",
            "extra": "requests=124635 minor_gcs=351 major_gcs=38"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 696.2,
            "unit": "words/req",
            "extra": "requests=124635 minor_gcs=351 major_gcs=38"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 23.79,
            "unit": "words/req",
            "extra": "requests=124635 minor_gcs=351 major_gcs=38"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37375,
            "unit": "instr/req",
            "extra": "requests=56772 minor_gcs=444 major_gcs=123"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1574.7,
            "unit": "words/req",
            "extra": "requests=56772 minor_gcs=444 major_gcs=123"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 132.4,
            "unit": "words/req",
            "extra": "requests=56772 minor_gcs=444 major_gcs=123"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24936,
            "unit": "instr/req",
            "extra": "requests=96164 minor_gcs=338 major_gcs=37"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 872.7,
            "unit": "words/req",
            "extra": "requests=96164 minor_gcs=338 major_gcs=37"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 29.5,
            "unit": "words/req",
            "extra": "requests=96164 minor_gcs=338 major_gcs=37"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 133735,
            "unit": "instr/req",
            "extra": "requests=18218 minor_gcs=657 major_gcs=145"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7390.5,
            "unit": "words/req",
            "extra": "requests=18218 minor_gcs=657 major_gcs=145"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 309.15,
            "unit": "words/req",
            "extra": "requests=18218 minor_gcs=657 major_gcs=145"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 343239,
            "unit": "instr/req",
            "extra": "requests=6754 minor_gcs=345 major_gcs=138"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7317.5,
            "unit": "words/req",
            "extra": "requests=6754 minor_gcs=345 major_gcs=138"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 367.72,
            "unit": "words/req",
            "extra": "requests=6754 minor_gcs=345 major_gcs=138"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15654,
            "unit": "instr/req",
            "extra": "requests=138240 minor_gcs=244 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=138240 minor_gcs=244 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.39,
            "unit": "words/req",
            "extra": "requests=138240 minor_gcs=244 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55063,
            "unit": "instr/req",
            "extra": "requests=25182 minor_gcs=274 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2761.1,
            "unit": "words/req",
            "extra": "requests=25182 minor_gcs=274 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 51.91,
            "unit": "words/req",
            "extra": "requests=25182 minor_gcs=274 major_gcs=19"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24596,
            "unit": "instr/req",
            "extra": "requests=103927 minor_gcs=256 major_gcs=14"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=103927 minor_gcs=256 major_gcs=14"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 11.8,
            "unit": "words/req",
            "extra": "requests=103927 minor_gcs=256 major_gcs=14"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113402,
            "unit": "instr/req",
            "extra": "requests=21897 minor_gcs=374 major_gcs=112"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3131.5,
            "unit": "words/req",
            "extra": "requests=21897 minor_gcs=374 major_gcs=112"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 117.25,
            "unit": "words/req",
            "extra": "requests=21897 minor_gcs=374 major_gcs=112"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338931,
            "unit": "instr/req",
            "extra": "requests=6856 minor_gcs=254 major_gcs=127"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3005.7,
            "unit": "words/req",
            "extra": "requests=6856 minor_gcs=254 major_gcs=127"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 127.28,
            "unit": "words/req",
            "extra": "requests=6856 minor_gcs=254 major_gcs=127"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23204,
            "unit": "instr/req",
            "extra": "requests=87765 minor_gcs=248 major_gcs=21"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 711,
            "unit": "words/req",
            "extra": "requests=87765 minor_gcs=248 major_gcs=21"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 20.15,
            "unit": "words/req",
            "extra": "requests=87765 minor_gcs=248 major_gcs=21"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46506,
            "unit": "instr/req",
            "extra": "requests=37808 minor_gcs=365 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2459.5,
            "unit": "words/req",
            "extra": "requests=37808 minor_gcs=365 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 37.59,
            "unit": "words/req",
            "extra": "requests=37808 minor_gcs=365 major_gcs=20"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32240,
            "unit": "instr/req",
            "extra": "requests=72603 minor_gcs=257 major_gcs=22"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 888.1,
            "unit": "words/req",
            "extra": "requests=72603 minor_gcs=257 major_gcs=22"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 25.28,
            "unit": "words/req",
            "extra": "requests=72603 minor_gcs=257 major_gcs=22"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69885,
            "unit": "instr/req",
            "extra": "requests=31327 minor_gcs=203 major_gcs=17"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1629.8,
            "unit": "words/req",
            "extra": "requests=31327 minor_gcs=203 major_gcs=17"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 45.77,
            "unit": "words/req",
            "extra": "requests=31327 minor_gcs=203 major_gcs=17"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 299246,
            "unit": "instr/req",
            "extra": "requests=7485 minor_gcs=280 major_gcs=140"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1579.2,
            "unit": "words/req",
            "extra": "requests=7485 minor_gcs=280 major_gcs=140"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 120.35,
            "unit": "words/req",
            "extra": "requests=7485 minor_gcs=280 major_gcs=140"
          }
        ]
      },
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
          "id": "4e1df41d9b58599ca86072e27adae02560eb665a",
          "message": "Merge pull request #22 from davesnx/t-aud-f14\n\nServer timeout defaults and constants in one core module",
          "timestamp": "2026-11-30T20:17:59+01:00",
          "tree_id": "2601626473ca5b1df340f7eaf48e0557167578fa",
          "url": "https://github.com/davesnx/ache/commit/4e1df41d9b58599ca86072e27adae02560eb665a"
        },
        "date": 1796066839354,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15188,
            "unit": "instr/req",
            "extra": "requests=109344 minor_gcs=297 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 679,
            "unit": "words/req",
            "extra": "requests=109344 minor_gcs=297 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.26,
            "unit": "words/req",
            "extra": "requests=109344 minor_gcs=297 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37387,
            "unit": "instr/req",
            "extra": "requests=41057 minor_gcs=308 major_gcs=91"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1580.3,
            "unit": "words/req",
            "extra": "requests=41057 minor_gcs=308 major_gcs=91"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 133.89,
            "unit": "words/req",
            "extra": "requests=41057 minor_gcs=308 major_gcs=91"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24129,
            "unit": "instr/req",
            "extra": "requests=80627 minor_gcs=277 major_gcs=27"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 855.8,
            "unit": "words/req",
            "extra": "requests=80627 minor_gcs=277 major_gcs=27"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.74,
            "unit": "words/req",
            "extra": "requests=80627 minor_gcs=277 major_gcs=27"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 133144,
            "unit": "instr/req",
            "extra": "requests=13941 minor_gcs=495 major_gcs=113"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7354.2,
            "unit": "words/req",
            "extra": "requests=13941 minor_gcs=495 major_gcs=113"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 308.81,
            "unit": "words/req",
            "extra": "requests=13941 minor_gcs=495 major_gcs=113"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 337722,
            "unit": "instr/req",
            "extra": "requests=4899 minor_gcs=227 major_gcs=99"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7190.3,
            "unit": "words/req",
            "extra": "requests=4899 minor_gcs=227 major_gcs=99"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 342.58,
            "unit": "words/req",
            "extra": "requests=4899 minor_gcs=227 major_gcs=99"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15712,
            "unit": "instr/req",
            "extra": "requests=106647 minor_gcs=189 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=106647 minor_gcs=189 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.66,
            "unit": "words/req",
            "extra": "requests=106647 minor_gcs=189 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55071,
            "unit": "instr/req",
            "extra": "requests=25138 minor_gcs=274 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2761.2,
            "unit": "words/req",
            "extra": "requests=25138 minor_gcs=274 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 51.89,
            "unit": "words/req",
            "extra": "requests=25138 minor_gcs=274 major_gcs=19"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24637,
            "unit": "instr/req",
            "extra": "requests=84660 minor_gcs=209 major_gcs=12"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=84660 minor_gcs=209 major_gcs=12"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.13,
            "unit": "words/req",
            "extra": "requests=84660 minor_gcs=209 major_gcs=12"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113189,
            "unit": "instr/req",
            "extra": "requests=16771 minor_gcs=286 major_gcs=86"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3132.4,
            "unit": "words/req",
            "extra": "requests=16771 minor_gcs=286 major_gcs=86"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 117.14,
            "unit": "words/req",
            "extra": "requests=16771 minor_gcs=286 major_gcs=86"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338872,
            "unit": "instr/req",
            "extra": "requests=5216 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3005.2,
            "unit": "words/req",
            "extra": "requests=5216 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.56,
            "unit": "words/req",
            "extra": "requests=5216 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23031,
            "unit": "instr/req",
            "extra": "requests=63674 minor_gcs=179 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 705.8,
            "unit": "words/req",
            "extra": "requests=63674 minor_gcs=179 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.15,
            "unit": "words/req",
            "extra": "requests=63674 minor_gcs=179 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46533,
            "unit": "instr/req",
            "extra": "requests=35157 minor_gcs=339 major_gcs=18"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2459.5,
            "unit": "words/req",
            "extra": "requests=35157 minor_gcs=339 major_gcs=18"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 37.56,
            "unit": "words/req",
            "extra": "requests=35157 minor_gcs=339 major_gcs=18"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 31986,
            "unit": "instr/req",
            "extra": "requests=56234 minor_gcs=198 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 882.9,
            "unit": "words/req",
            "extra": "requests=56234 minor_gcs=198 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.1,
            "unit": "words/req",
            "extra": "requests=56234 minor_gcs=198 major_gcs=16"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69431,
            "unit": "instr/req",
            "extra": "requests=24261 minor_gcs=156 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1622.3,
            "unit": "words/req",
            "extra": "requests=24261 minor_gcs=156 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.29,
            "unit": "words/req",
            "extra": "requests=24261 minor_gcs=156 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 299757,
            "unit": "instr/req",
            "extra": "requests=5625 minor_gcs=213 major_gcs=106"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1582.2,
            "unit": "words/req",
            "extra": "requests=5625 minor_gcs=213 major_gcs=106"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 122.61,
            "unit": "words/req",
            "extra": "requests=5625 minor_gcs=213 major_gcs=106"
          }
        ]
      },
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
          "id": "a10be251b41f3cb4fa5978ac7bfa9ef40a9b85ea",
          "message": "Merge pull request #25 from davesnx/t-aud-f24\n\nServer.run reports its bound address; TLS idle check stops at the first byte; drop a stale doc table",
          "timestamp": "2026-11-30T20:18:06+01:00",
          "tree_id": "f7ed5c203fd7c48a6c91386b46da3c7f7a9d368c",
          "url": "https://github.com/davesnx/ache/commit/a10be251b41f3cb4fa5978ac7bfa9ef40a9b85ea"
        },
        "date": 1796066855781,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15183,
            "unit": "instr/req",
            "extra": "requests=111527 minor_gcs=304 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 679,
            "unit": "words/req",
            "extra": "requests=111527 minor_gcs=304 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.36,
            "unit": "words/req",
            "extra": "requests=111527 minor_gcs=304 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37420,
            "unit": "instr/req",
            "extra": "requests=42617 minor_gcs=322 major_gcs=93"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1581.3,
            "unit": "words/req",
            "extra": "requests=42617 minor_gcs=322 major_gcs=93"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 133.35,
            "unit": "words/req",
            "extra": "requests=42617 minor_gcs=322 major_gcs=93"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24146,
            "unit": "instr/req",
            "extra": "requests=83269 minor_gcs=286 major_gcs=28"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 856,
            "unit": "words/req",
            "extra": "requests=83269 minor_gcs=286 major_gcs=28"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.74,
            "unit": "words/req",
            "extra": "requests=83269 minor_gcs=286 major_gcs=28"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 133603,
            "unit": "instr/req",
            "extra": "requests=14203 minor_gcs=494 major_gcs=116"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7347.5,
            "unit": "words/req",
            "extra": "requests=14203 minor_gcs=494 major_gcs=116"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 313.07,
            "unit": "words/req",
            "extra": "requests=14203 minor_gcs=494 major_gcs=116"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 339711,
            "unit": "instr/req",
            "extra": "requests=4909 minor_gcs=236 major_gcs=99"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7221.1,
            "unit": "words/req",
            "extra": "requests=4909 minor_gcs=236 major_gcs=99"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 358.52,
            "unit": "words/req",
            "extra": "requests=4909 minor_gcs=236 major_gcs=99"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15717,
            "unit": "instr/req",
            "extra": "requests=106144 minor_gcs=188 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=106144 minor_gcs=188 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.68,
            "unit": "words/req",
            "extra": "requests=106144 minor_gcs=188 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55088,
            "unit": "instr/req",
            "extra": "requests=25051 minor_gcs=273 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2761.1,
            "unit": "words/req",
            "extra": "requests=25051 minor_gcs=273 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 52.04,
            "unit": "words/req",
            "extra": "requests=25051 minor_gcs=273 major_gcs=19"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24650,
            "unit": "instr/req",
            "extra": "requests=86752 minor_gcs=214 major_gcs=12"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=86752 minor_gcs=214 major_gcs=12"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.12,
            "unit": "words/req",
            "extra": "requests=86752 minor_gcs=214 major_gcs=12"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113328,
            "unit": "instr/req",
            "extra": "requests=16788 minor_gcs=287 major_gcs=86"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3131.9,
            "unit": "words/req",
            "extra": "requests=16788 minor_gcs=287 major_gcs=86"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 117.37,
            "unit": "words/req",
            "extra": "requests=16788 minor_gcs=287 major_gcs=86"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338694,
            "unit": "instr/req",
            "extra": "requests=5245 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3006.9,
            "unit": "words/req",
            "extra": "requests=5245 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 127.41,
            "unit": "words/req",
            "extra": "requests=5245 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23019,
            "unit": "instr/req",
            "extra": "requests=67503 minor_gcs=190 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 706,
            "unit": "words/req",
            "extra": "requests=67503 minor_gcs=190 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.22,
            "unit": "words/req",
            "extra": "requests=67503 minor_gcs=190 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46536,
            "unit": "instr/req",
            "extra": "requests=35158 minor_gcs=339 major_gcs=18"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2459.5,
            "unit": "words/req",
            "extra": "requests=35158 minor_gcs=339 major_gcs=18"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 37.51,
            "unit": "words/req",
            "extra": "requests=35158 minor_gcs=339 major_gcs=18"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 31973,
            "unit": "instr/req",
            "extra": "requests=54817 minor_gcs=192 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 882.8,
            "unit": "words/req",
            "extra": "requests=54817 minor_gcs=192 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 23.96,
            "unit": "words/req",
            "extra": "requests=54817 minor_gcs=192 major_gcs=15"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69467,
            "unit": "instr/req",
            "extra": "requests=24177 minor_gcs=156 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1622.3,
            "unit": "words/req",
            "extra": "requests=24177 minor_gcs=156 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.43,
            "unit": "words/req",
            "extra": "requests=24177 minor_gcs=156 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 299548,
            "unit": "instr/req",
            "extra": "requests=5615 minor_gcs=212 major_gcs=106"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1582.5,
            "unit": "words/req",
            "extra": "requests=5615 minor_gcs=212 major_gcs=106"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 122.19,
            "unit": "words/req",
            "extra": "requests=5615 minor_gcs=212 major_gcs=106"
          }
        ]
      },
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
          "id": "2f59ef910d4ec9cb978948656274265e44a1e3e9",
          "message": "Merge pull request #20 from davesnx/t-aud-f08\n\nDefault error handler: status only, no exception text (decision 0030)",
          "timestamp": "2026-11-30T20:20:02+01:00",
          "tree_id": "347184ccb8b9d299359a4e012d5d62c7cf89bc5d",
          "url": "https://github.com/davesnx/ache/commit/2f59ef910d4ec9cb978948656274265e44a1e3e9"
        },
        "date": 1796067224196,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 16011,
            "unit": "instr/req",
            "extra": "requests=125017 minor_gcs=352 major_gcs=39"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 697.4,
            "unit": "words/req",
            "extra": "requests=125017 minor_gcs=352 major_gcs=39"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 23.95,
            "unit": "words/req",
            "extra": "requests=125017 minor_gcs=352 major_gcs=39"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37325,
            "unit": "instr/req",
            "extra": "requests=57269 minor_gcs=447 major_gcs=124"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1575.2,
            "unit": "words/req",
            "extra": "requests=57269 minor_gcs=447 major_gcs=124"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 131.84,
            "unit": "words/req",
            "extra": "requests=57269 minor_gcs=447 major_gcs=124"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24925,
            "unit": "instr/req",
            "extra": "requests=96813 minor_gcs=341 major_gcs=37"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 872.7,
            "unit": "words/req",
            "extra": "requests=96813 minor_gcs=341 major_gcs=37"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 29.61,
            "unit": "words/req",
            "extra": "requests=96813 minor_gcs=341 major_gcs=37"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 133766,
            "unit": "instr/req",
            "extra": "requests=18513 minor_gcs=670 major_gcs=148"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7393.2,
            "unit": "words/req",
            "extra": "requests=18513 minor_gcs=670 major_gcs=148"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 308.83,
            "unit": "words/req",
            "extra": "requests=18513 minor_gcs=670 major_gcs=148"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 340708,
            "unit": "instr/req",
            "extra": "requests=6894 minor_gcs=345 major_gcs=140"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7256,
            "unit": "words/req",
            "extra": "requests=6894 minor_gcs=345 major_gcs=140"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 359.6,
            "unit": "words/req",
            "extra": "requests=6894 minor_gcs=345 major_gcs=140"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15644,
            "unit": "instr/req",
            "extra": "requests=138464 minor_gcs=245 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=138464 minor_gcs=245 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.37,
            "unit": "words/req",
            "extra": "requests=138464 minor_gcs=245 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55051,
            "unit": "instr/req",
            "extra": "requests=25413 minor_gcs=277 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2761.1,
            "unit": "words/req",
            "extra": "requests=25413 minor_gcs=277 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 51.96,
            "unit": "words/req",
            "extra": "requests=25413 minor_gcs=277 major_gcs=19"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24577,
            "unit": "instr/req",
            "extra": "requests=102944 minor_gcs=253 major_gcs=14"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=102944 minor_gcs=253 major_gcs=14"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 11.73,
            "unit": "words/req",
            "extra": "requests=102944 minor_gcs=253 major_gcs=14"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113159,
            "unit": "instr/req",
            "extra": "requests=22422 minor_gcs=382 major_gcs=114"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3131.3,
            "unit": "words/req",
            "extra": "requests=22422 minor_gcs=382 major_gcs=114"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 117.1,
            "unit": "words/req",
            "extra": "requests=22422 minor_gcs=382 major_gcs=114"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338727,
            "unit": "instr/req",
            "extra": "requests=6932 minor_gcs=257 major_gcs=128"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3004.4,
            "unit": "words/req",
            "extra": "requests=6932 minor_gcs=257 major_gcs=128"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.33,
            "unit": "words/req",
            "extra": "requests=6932 minor_gcs=257 major_gcs=128"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23245,
            "unit": "instr/req",
            "extra": "requests=87422 minor_gcs=248 major_gcs=21"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 711.7,
            "unit": "words/req",
            "extra": "requests=87422 minor_gcs=248 major_gcs=21"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 20.35,
            "unit": "words/req",
            "extra": "requests=87422 minor_gcs=248 major_gcs=21"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46565,
            "unit": "instr/req",
            "extra": "requests=37869 minor_gcs=365 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2459.5,
            "unit": "words/req",
            "extra": "requests=37869 minor_gcs=365 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 37.47,
            "unit": "words/req",
            "extra": "requests=37869 minor_gcs=365 major_gcs=20"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32287,
            "unit": "instr/req",
            "extra": "requests=70946 minor_gcs=252 major_gcs=22"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 888.8,
            "unit": "words/req",
            "extra": "requests=70946 minor_gcs=252 major_gcs=22"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 25.52,
            "unit": "words/req",
            "extra": "requests=70946 minor_gcs=252 major_gcs=22"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69923,
            "unit": "instr/req",
            "extra": "requests=31556 minor_gcs=204 major_gcs=17"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1629.9,
            "unit": "words/req",
            "extra": "requests=31556 minor_gcs=204 major_gcs=17"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 45.69,
            "unit": "words/req",
            "extra": "requests=31556 minor_gcs=204 major_gcs=17"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 299317,
            "unit": "instr/req",
            "extra": "requests=7547 minor_gcs=282 major_gcs=141"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1579.2,
            "unit": "words/req",
            "extra": "requests=7547 minor_gcs=282 major_gcs=141"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 120.08,
            "unit": "words/req",
            "extra": "requests=7547 minor_gcs=282 major_gcs=141"
          }
        ]
      },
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
          "id": "4809aa630fb6a202a125fb2c55edfdb9ec185be4",
          "message": "Merge pull request #27 from davesnx/t-aud-f15\n\nTimeouts read a monotonic clock; Lwt and Miou timers take a clock for tests",
          "timestamp": "2026-11-30T20:21:37+01:00",
          "tree_id": "e3288901e29948b7c0e80b8db03b1a08e4fcda0a",
          "url": "https://github.com/davesnx/ache/commit/4809aa630fb6a202a125fb2c55edfdb9ec185be4"
        },
        "date": 1796067296767,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15187,
            "unit": "instr/req",
            "extra": "requests=106890 minor_gcs=291 major_gcs=28"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 679,
            "unit": "words/req",
            "extra": "requests=106890 minor_gcs=291 major_gcs=28"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.35,
            "unit": "words/req",
            "extra": "requests=106890 minor_gcs=291 major_gcs=28"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37457,
            "unit": "instr/req",
            "extra": "requests=41987 minor_gcs=326 major_gcs=92"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1578.1,
            "unit": "words/req",
            "extra": "requests=41987 minor_gcs=326 major_gcs=92"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 133.48,
            "unit": "words/req",
            "extra": "requests=41987 minor_gcs=326 major_gcs=92"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24127,
            "unit": "instr/req",
            "extra": "requests=80394 minor_gcs=276 major_gcs=27"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 855.8,
            "unit": "words/req",
            "extra": "requests=80394 minor_gcs=276 major_gcs=27"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.66,
            "unit": "words/req",
            "extra": "requests=80394 minor_gcs=276 major_gcs=27"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 133773,
            "unit": "instr/req",
            "extra": "requests=13701 minor_gcs=474 major_gcs=111"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7349.7,
            "unit": "words/req",
            "extra": "requests=13701 minor_gcs=474 major_gcs=111"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 314.47,
            "unit": "words/req",
            "extra": "requests=13701 minor_gcs=474 major_gcs=111"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 347045,
            "unit": "instr/req",
            "extra": "requests=5080 minor_gcs=265 major_gcs=103"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7314.1,
            "unit": "words/req",
            "extra": "requests=5080 minor_gcs=265 major_gcs=103"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 409.79,
            "unit": "words/req",
            "extra": "requests=5080 minor_gcs=265 major_gcs=103"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15708,
            "unit": "instr/req",
            "extra": "requests=106891 minor_gcs=189 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=106891 minor_gcs=189 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.61,
            "unit": "words/req",
            "extra": "requests=106891 minor_gcs=189 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55149,
            "unit": "instr/req",
            "extra": "requests=20614 minor_gcs=225 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2761.3,
            "unit": "words/req",
            "extra": "requests=20614 minor_gcs=225 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 52.23,
            "unit": "words/req",
            "extra": "requests=20614 minor_gcs=225 major_gcs=16"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24646,
            "unit": "instr/req",
            "extra": "requests=83417 minor_gcs=206 major_gcs=12"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=83417 minor_gcs=206 major_gcs=12"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.07,
            "unit": "words/req",
            "extra": "requests=83417 minor_gcs=206 major_gcs=12"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113466,
            "unit": "instr/req",
            "extra": "requests=16915 minor_gcs=290 major_gcs=87"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3132,
            "unit": "words/req",
            "extra": "requests=16915 minor_gcs=290 major_gcs=87"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 118.18,
            "unit": "words/req",
            "extra": "requests=16915 minor_gcs=290 major_gcs=87"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 339134,
            "unit": "instr/req",
            "extra": "requests=5256 minor_gcs=196 major_gcs=98"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3005.6,
            "unit": "words/req",
            "extra": "requests=5256 minor_gcs=196 major_gcs=98"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.36,
            "unit": "words/req",
            "extra": "requests=5256 minor_gcs=196 major_gcs=98"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23003,
            "unit": "instr/req",
            "extra": "requests=58867 minor_gcs=165 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 705.8,
            "unit": "words/req",
            "extra": "requests=58867 minor_gcs=165 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.09,
            "unit": "words/req",
            "extra": "requests=58867 minor_gcs=165 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46674,
            "unit": "instr/req",
            "extra": "requests=28461 minor_gcs=278 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2483.5,
            "unit": "words/req",
            "extra": "requests=28461 minor_gcs=278 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.17,
            "unit": "words/req",
            "extra": "requests=28461 minor_gcs=278 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32022,
            "unit": "instr/req",
            "extra": "requests=49223 minor_gcs=173 major_gcs=14"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 883,
            "unit": "words/req",
            "extra": "requests=49223 minor_gcs=173 major_gcs=14"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.07,
            "unit": "words/req",
            "extra": "requests=49223 minor_gcs=173 major_gcs=14"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 70096,
            "unit": "instr/req",
            "extra": "requests=22780 minor_gcs=148 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1624.6,
            "unit": "words/req",
            "extra": "requests=22780 minor_gcs=148 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 44.47,
            "unit": "words/req",
            "extra": "requests=22780 minor_gcs=148 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300062,
            "unit": "instr/req",
            "extra": "requests=5797 minor_gcs=218 major_gcs=109"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1582.6,
            "unit": "words/req",
            "extra": "requests=5797 minor_gcs=218 major_gcs=109"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 122.26,
            "unit": "words/req",
            "extra": "requests=5797 minor_gcs=218 major_gcs=109"
          }
        ]
      },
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
          "id": "e9552bdbbf81c0359bd70f4782f548402f7d4236",
          "message": "Merge pull request #26 from davesnx/t-aud-f11\n\nRuntime API: one handler order, ~code on WebSocket close, Ache_lwt.Server.run",
          "timestamp": "2026-11-30T20:23:29+01:00",
          "tree_id": "54fe896958a207c2a94ef3f400e400f498938ba2",
          "url": "https://github.com/davesnx/ache/commit/e9552bdbbf81c0359bd70f4782f548402f7d4236"
        },
        "date": 1796067268502,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15172,
            "unit": "instr/req",
            "extra": "requests=112043 minor_gcs=304 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 678.9,
            "unit": "words/req",
            "extra": "requests=112043 minor_gcs=304 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.23,
            "unit": "words/req",
            "extra": "requests=112043 minor_gcs=304 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37557,
            "unit": "instr/req",
            "extra": "requests=42749 minor_gcs=334 major_gcs=93"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1569.3,
            "unit": "words/req",
            "extra": "requests=42749 minor_gcs=334 major_gcs=93"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 136.57,
            "unit": "words/req",
            "extra": "requests=42749 minor_gcs=334 major_gcs=93"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24121,
            "unit": "instr/req",
            "extra": "requests=84986 minor_gcs=292 major_gcs=28"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 855.8,
            "unit": "words/req",
            "extra": "requests=84986 minor_gcs=292 major_gcs=28"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.73,
            "unit": "words/req",
            "extra": "requests=84986 minor_gcs=292 major_gcs=28"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 134446,
            "unit": "instr/req",
            "extra": "requests=14486 minor_gcs=493 major_gcs=118"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7357.2,
            "unit": "words/req",
            "extra": "requests=14486 minor_gcs=493 major_gcs=118"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 319.76,
            "unit": "words/req",
            "extra": "requests=14486 minor_gcs=493 major_gcs=118"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 342806,
            "unit": "instr/req",
            "extra": "requests=5095 minor_gcs=248 major_gcs=103"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7269.2,
            "unit": "words/req",
            "extra": "requests=5095 minor_gcs=248 major_gcs=103"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 374.84,
            "unit": "words/req",
            "extra": "requests=5095 minor_gcs=248 major_gcs=103"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15717,
            "unit": "instr/req",
            "extra": "requests=106607 minor_gcs=189 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=106607 minor_gcs=189 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.66,
            "unit": "words/req",
            "extra": "requests=106607 minor_gcs=189 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55082,
            "unit": "instr/req",
            "extra": "requests=25569 minor_gcs=279 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2761.1,
            "unit": "words/req",
            "extra": "requests=25569 minor_gcs=279 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 52.14,
            "unit": "words/req",
            "extra": "requests=25569 minor_gcs=279 major_gcs=19"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24652,
            "unit": "instr/req",
            "extra": "requests=87867 minor_gcs=216 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=87867 minor_gcs=216 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.09,
            "unit": "words/req",
            "extra": "requests=87867 minor_gcs=216 major_gcs=13"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113283,
            "unit": "instr/req",
            "extra": "requests=16709 minor_gcs=285 major_gcs=86"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3131.3,
            "unit": "words/req",
            "extra": "requests=16709 minor_gcs=285 major_gcs=86"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 117.17,
            "unit": "words/req",
            "extra": "requests=16709 minor_gcs=285 major_gcs=86"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338511,
            "unit": "instr/req",
            "extra": "requests=5249 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3005.9,
            "unit": "words/req",
            "extra": "requests=5249 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 127.96,
            "unit": "words/req",
            "extra": "requests=5249 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23016,
            "unit": "instr/req",
            "extra": "requests=68332 minor_gcs=192 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 705.9,
            "unit": "words/req",
            "extra": "requests=68332 minor_gcs=192 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.16,
            "unit": "words/req",
            "extra": "requests=68332 minor_gcs=192 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46656,
            "unit": "instr/req",
            "extra": "requests=35827 minor_gcs=349 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2483.5,
            "unit": "words/req",
            "extra": "requests=35827 minor_gcs=349 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.11,
            "unit": "words/req",
            "extra": "requests=35827 minor_gcs=349 major_gcs=19"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 31996,
            "unit": "instr/req",
            "extra": "requests=56430 minor_gcs=199 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 882.9,
            "unit": "words/req",
            "extra": "requests=56430 minor_gcs=199 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.08,
            "unit": "words/req",
            "extra": "requests=56430 minor_gcs=199 major_gcs=16"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69879,
            "unit": "instr/req",
            "extra": "requests=24002 minor_gcs=155 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1621.9,
            "unit": "words/req",
            "extra": "requests=24002 minor_gcs=155 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.28,
            "unit": "words/req",
            "extra": "requests=24002 minor_gcs=155 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300264,
            "unit": "instr/req",
            "extra": "requests=5735 minor_gcs=217 major_gcs=108"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1582.4,
            "unit": "words/req",
            "extra": "requests=5735 minor_gcs=217 major_gcs=108"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 122.91,
            "unit": "words/req",
            "extra": "requests=5735 minor_gcs=217 major_gcs=108"
          }
        ]
      },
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
          "id": "a96c11f0abb6ea79783cfd5ba29873b72f479c79",
          "message": "Merge pull request #24 from davesnx/t-aud-f19\n\nTLS: report handshake errors on Lwt and Miou; spike a shared I/O-free TLS session",
          "timestamp": "2026-11-30T20:25:47+01:00",
          "tree_id": "5d3d2de6e6808d759a886a8635327ac6650bbdfb",
          "url": "https://github.com/davesnx/ache/commit/a96c11f0abb6ea79783cfd5ba29873b72f479c79"
        },
        "date": 1796067341411,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15177,
            "unit": "instr/req",
            "extra": "requests=85362 minor_gcs=232 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 679,
            "unit": "words/req",
            "extra": "requests=85362 minor_gcs=232 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.27,
            "unit": "words/req",
            "extra": "requests=85362 minor_gcs=232 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37649,
            "unit": "instr/req",
            "extra": "requests=36604 minor_gcs=288 major_gcs=81"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1568.5,
            "unit": "words/req",
            "extra": "requests=36604 minor_gcs=288 major_gcs=81"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 136.98,
            "unit": "words/req",
            "extra": "requests=36604 minor_gcs=288 major_gcs=81"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24124,
            "unit": "instr/req",
            "extra": "requests=66016 minor_gcs=226 major_gcs=21"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 856.1,
            "unit": "words/req",
            "extra": "requests=66016 minor_gcs=226 major_gcs=21"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.67,
            "unit": "words/req",
            "extra": "requests=66016 minor_gcs=226 major_gcs=21"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 135918,
            "unit": "instr/req",
            "extra": "requests=11939 minor_gcs=433 major_gcs=96"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7442.6,
            "unit": "words/req",
            "extra": "requests=11939 minor_gcs=433 major_gcs=96"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 319.77,
            "unit": "words/req",
            "extra": "requests=11939 minor_gcs=433 major_gcs=96"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 347430,
            "unit": "instr/req",
            "extra": "requests=4462 minor_gcs=232 major_gcs=90"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7359.2,
            "unit": "words/req",
            "extra": "requests=4462 minor_gcs=232 major_gcs=90"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 405.9,
            "unit": "words/req",
            "extra": "requests=4462 minor_gcs=232 major_gcs=90"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15691,
            "unit": "instr/req",
            "extra": "requests=88614 minor_gcs=156 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=88614 minor_gcs=156 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.56,
            "unit": "words/req",
            "extra": "requests=88614 minor_gcs=156 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55080,
            "unit": "instr/req",
            "extra": "requests=21233 minor_gcs=232 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2761.2,
            "unit": "words/req",
            "extra": "requests=21233 minor_gcs=232 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 52.04,
            "unit": "words/req",
            "extra": "requests=21233 minor_gcs=232 major_gcs=16"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24634,
            "unit": "instr/req",
            "extra": "requests=68416 minor_gcs=169 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=68416 minor_gcs=169 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.08,
            "unit": "words/req",
            "extra": "requests=68416 minor_gcs=169 major_gcs=9"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113172,
            "unit": "instr/req",
            "extra": "requests=14135 minor_gcs=241 major_gcs=72"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3132.1,
            "unit": "words/req",
            "extra": "requests=14135 minor_gcs=241 major_gcs=72"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 117.27,
            "unit": "words/req",
            "extra": "requests=14135 minor_gcs=241 major_gcs=72"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338967,
            "unit": "instr/req",
            "extra": "requests=4679 minor_gcs=174 major_gcs=87"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3005.8,
            "unit": "words/req",
            "extra": "requests=4679 minor_gcs=174 major_gcs=87"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.51,
            "unit": "words/req",
            "extra": "requests=4679 minor_gcs=174 major_gcs=87"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23092,
            "unit": "instr/req",
            "extra": "requests=56298 minor_gcs=158 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 707.3,
            "unit": "words/req",
            "extra": "requests=56298 minor_gcs=158 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.57,
            "unit": "words/req",
            "extra": "requests=56298 minor_gcs=158 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46687,
            "unit": "instr/req",
            "extra": "requests=28995 minor_gcs=282 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2483.6,
            "unit": "words/req",
            "extra": "requests=28995 minor_gcs=282 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.01,
            "unit": "words/req",
            "extra": "requests=28995 minor_gcs=282 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32138,
            "unit": "instr/req",
            "extra": "requests=47323 minor_gcs=167 major_gcs=14"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 884.5,
            "unit": "words/req",
            "extra": "requests=47323 minor_gcs=167 major_gcs=14"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.76,
            "unit": "words/req",
            "extra": "requests=47323 minor_gcs=167 major_gcs=14"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 70543,
            "unit": "instr/req",
            "extra": "requests=21444 minor_gcs=139 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1634.3,
            "unit": "words/req",
            "extra": "requests=21444 minor_gcs=139 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 47.17,
            "unit": "words/req",
            "extra": "requests=21444 minor_gcs=139 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300170,
            "unit": "instr/req",
            "extra": "requests=5179 minor_gcs=197 major_gcs=99"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1584.1,
            "unit": "words/req",
            "extra": "requests=5179 minor_gcs=197 major_gcs=99"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 122.86,
            "unit": "words/req",
            "extra": "requests=5179 minor_gcs=197 major_gcs=99"
          }
        ]
      },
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
          "id": "620a134a99e0c12407fc3f633cb44e5705a2f783",
          "message": "Merge pull request #13 from davesnx/t-aud-f20\n\nRuntime tests: scenario parity check; missing Lwt and Miou scenarios",
          "timestamp": "2026-11-30T20:28:23+01:00",
          "tree_id": "046f2dd150a7a942e88c91f5a6f185a0ef2b37db",
          "url": "https://github.com/davesnx/ache/commit/620a134a99e0c12407fc3f633cb44e5705a2f783"
        },
        "date": 1796067399167,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15189,
            "unit": "instr/req",
            "extra": "requests=110489 minor_gcs=301 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 678.9,
            "unit": "words/req",
            "extra": "requests=110489 minor_gcs=301 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.32,
            "unit": "words/req",
            "extra": "requests=110489 minor_gcs=301 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37901,
            "unit": "instr/req",
            "extra": "requests=42736 minor_gcs=339 major_gcs=94"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1571,
            "unit": "words/req",
            "extra": "requests=42736 minor_gcs=339 major_gcs=94"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 139.07,
            "unit": "words/req",
            "extra": "requests=42736 minor_gcs=339 major_gcs=94"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24132,
            "unit": "instr/req",
            "extra": "requests=84958 minor_gcs=291 major_gcs=28"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 856.3,
            "unit": "words/req",
            "extra": "requests=84958 minor_gcs=291 major_gcs=28"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.7,
            "unit": "words/req",
            "extra": "requests=84958 minor_gcs=291 major_gcs=28"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 134623,
            "unit": "instr/req",
            "extra": "requests=14236 minor_gcs=482 major_gcs=115"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7369.5,
            "unit": "words/req",
            "extra": "requests=14236 minor_gcs=482 major_gcs=115"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 321.2,
            "unit": "words/req",
            "extra": "requests=14236 minor_gcs=482 major_gcs=115"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 342934,
            "unit": "instr/req",
            "extra": "requests=5108 minor_gcs=250 major_gcs=103"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7277.5,
            "unit": "words/req",
            "extra": "requests=5108 minor_gcs=250 major_gcs=103"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 376.1,
            "unit": "words/req",
            "extra": "requests=5108 minor_gcs=250 major_gcs=103"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15716,
            "unit": "instr/req",
            "extra": "requests=106656 minor_gcs=189 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=106656 minor_gcs=189 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.68,
            "unit": "words/req",
            "extra": "requests=106656 minor_gcs=189 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55090,
            "unit": "instr/req",
            "extra": "requests=25010 minor_gcs=273 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2761.1,
            "unit": "words/req",
            "extra": "requests=25010 minor_gcs=273 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 52.17,
            "unit": "words/req",
            "extra": "requests=25010 minor_gcs=273 major_gcs=19"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24663,
            "unit": "instr/req",
            "extra": "requests=87904 minor_gcs=217 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=87904 minor_gcs=217 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.15,
            "unit": "words/req",
            "extra": "requests=87904 minor_gcs=217 major_gcs=13"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113032,
            "unit": "instr/req",
            "extra": "requests=16758 minor_gcs=285 major_gcs=85"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3131.4,
            "unit": "words/req",
            "extra": "requests=16758 minor_gcs=285 major_gcs=85"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 116.67,
            "unit": "words/req",
            "extra": "requests=16758 minor_gcs=285 major_gcs=85"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 339056,
            "unit": "instr/req",
            "extra": "requests=5261 minor_gcs=196 major_gcs=98"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3005.2,
            "unit": "words/req",
            "extra": "requests=5261 minor_gcs=196 major_gcs=98"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.18,
            "unit": "words/req",
            "extra": "requests=5261 minor_gcs=196 major_gcs=98"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23028,
            "unit": "instr/req",
            "extra": "requests=68238 minor_gcs=192 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 706,
            "unit": "words/req",
            "extra": "requests=68238 minor_gcs=192 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.23,
            "unit": "words/req",
            "extra": "requests=68238 minor_gcs=192 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46648,
            "unit": "instr/req",
            "extra": "requests=35074 minor_gcs=342 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2483.4,
            "unit": "words/req",
            "extra": "requests=35074 minor_gcs=342 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.07,
            "unit": "words/req",
            "extra": "requests=35074 minor_gcs=342 major_gcs=19"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 31993,
            "unit": "instr/req",
            "extra": "requests=55377 minor_gcs=194 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 882.8,
            "unit": "words/req",
            "extra": "requests=55377 minor_gcs=194 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 23.95,
            "unit": "words/req",
            "extra": "requests=55377 minor_gcs=194 major_gcs=16"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69859,
            "unit": "instr/req",
            "extra": "requests=23683 minor_gcs=152 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1621.8,
            "unit": "words/req",
            "extra": "requests=23683 minor_gcs=152 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 42.99,
            "unit": "words/req",
            "extra": "requests=23683 minor_gcs=152 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300197,
            "unit": "instr/req",
            "extra": "requests=5648 minor_gcs=213 major_gcs=106"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1582.5,
            "unit": "words/req",
            "extra": "requests=5648 minor_gcs=213 major_gcs=106"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 122.7,
            "unit": "words/req",
            "extra": "requests=5648 minor_gcs=213 major_gcs=106"
          }
        ]
      },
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
          "id": "4113534d7404927fe55f2f77f07f65cf0de80989",
          "message": "Merge pull request #36 from davesnx/t-minor-heap\n\nServer.run ?minor_heap_words for ache-eio and ache-miou",
          "timestamp": "2026-11-30T22:34:08+01:00",
          "tree_id": "7b92510a388ffb49279ca0131ab3b093ceb92d8c",
          "url": "https://github.com/davesnx/ache/commit/4113534d7404927fe55f2f77f07f65cf0de80989"
        },
        "date": 1796074937127,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15813,
            "unit": "instr/req",
            "extra": "requests=119096 minor_gcs=333 major_gcs=35"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 693.3,
            "unit": "words/req",
            "extra": "requests=119096 minor_gcs=333 major_gcs=35"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 23.07,
            "unit": "words/req",
            "extra": "requests=119096 minor_gcs=333 major_gcs=35"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37575,
            "unit": "instr/req",
            "extra": "requests=54598 minor_gcs=429 major_gcs=119"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1565.4,
            "unit": "words/req",
            "extra": "requests=54598 minor_gcs=429 major_gcs=119"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 135.77,
            "unit": "words/req",
            "extra": "requests=54598 minor_gcs=429 major_gcs=119"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24956,
            "unit": "instr/req",
            "extra": "requests=92039 minor_gcs=324 major_gcs=35"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 872.9,
            "unit": "words/req",
            "extra": "requests=92039 minor_gcs=324 major_gcs=35"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 29.85,
            "unit": "words/req",
            "extra": "requests=92039 minor_gcs=324 major_gcs=35"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 134674,
            "unit": "instr/req",
            "extra": "requests=17734 minor_gcs=643 major_gcs=142"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7412.1,
            "unit": "words/req",
            "extra": "requests=17734 minor_gcs=643 major_gcs=142"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 312.36,
            "unit": "words/req",
            "extra": "requests=17734 minor_gcs=643 major_gcs=142"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 347094,
            "unit": "instr/req",
            "extra": "requests=6679 minor_gcs=352 major_gcs=135"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7374,
            "unit": "words/req",
            "extra": "requests=6679 minor_gcs=352 major_gcs=135"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 390.05,
            "unit": "words/req",
            "extra": "requests=6679 minor_gcs=352 major_gcs=135"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15658,
            "unit": "instr/req",
            "extra": "requests=135397 minor_gcs=239 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=135397 minor_gcs=239 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.37,
            "unit": "words/req",
            "extra": "requests=135397 minor_gcs=239 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55107,
            "unit": "instr/req",
            "extra": "requests=25067 minor_gcs=274 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2761,
            "unit": "words/req",
            "extra": "requests=25067 minor_gcs=274 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 52.23,
            "unit": "words/req",
            "extra": "requests=25067 minor_gcs=274 major_gcs=19"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24570,
            "unit": "instr/req",
            "extra": "requests=101307 minor_gcs=249 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=101307 minor_gcs=249 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 11.73,
            "unit": "words/req",
            "extra": "requests=101307 minor_gcs=249 major_gcs=13"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113312,
            "unit": "instr/req",
            "extra": "requests=21124 minor_gcs=360 major_gcs=108"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3131.2,
            "unit": "words/req",
            "extra": "requests=21124 minor_gcs=360 major_gcs=108"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 117.08,
            "unit": "words/req",
            "extra": "requests=21124 minor_gcs=360 major_gcs=108"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338740,
            "unit": "instr/req",
            "extra": "requests=6631 minor_gcs=246 major_gcs=123"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3006.9,
            "unit": "words/req",
            "extra": "requests=6631 minor_gcs=246 major_gcs=123"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 127.41,
            "unit": "words/req",
            "extra": "requests=6631 minor_gcs=246 major_gcs=123"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23252,
            "unit": "instr/req",
            "extra": "requests=85073 minor_gcs=241 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 712.2,
            "unit": "words/req",
            "extra": "requests=85073 minor_gcs=241 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 20.37,
            "unit": "words/req",
            "extra": "requests=85073 minor_gcs=241 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46669,
            "unit": "instr/req",
            "extra": "requests=36026 minor_gcs=351 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2483.5,
            "unit": "words/req",
            "extra": "requests=36026 minor_gcs=351 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.18,
            "unit": "words/req",
            "extra": "requests=36026 minor_gcs=351 major_gcs=19"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32334,
            "unit": "instr/req",
            "extra": "requests=66221 minor_gcs=235 major_gcs=20"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 890.1,
            "unit": "words/req",
            "extra": "requests=66221 minor_gcs=235 major_gcs=20"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 25.82,
            "unit": "words/req",
            "extra": "requests=66221 minor_gcs=235 major_gcs=20"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 70434,
            "unit": "instr/req",
            "extra": "requests=29553 minor_gcs=192 major_gcs=16"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1631.9,
            "unit": "words/req",
            "extra": "requests=29553 minor_gcs=192 major_gcs=16"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 46.46,
            "unit": "words/req",
            "extra": "requests=29553 minor_gcs=192 major_gcs=16"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 299587,
            "unit": "instr/req",
            "extra": "requests=7181 minor_gcs=267 major_gcs=134"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1579.8,
            "unit": "words/req",
            "extra": "requests=7181 minor_gcs=267 major_gcs=134"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 120.09,
            "unit": "words/req",
            "extra": "requests=7181 minor_gcs=267 major_gcs=134"
          }
        ]
      },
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
          "id": "100776a1a615fbd399dd9e6ff0ad02e0c1da76c4",
          "message": "Merge pull request #31 from davesnx/t-bench-pages\n\nBenchmark pages: adapters on one chart, a page per adapter, clickable commits",
          "timestamp": "2026-11-30T23:00:24+01:00",
          "tree_id": "987f4477a46c72d5dd8c738bb36c4c4579d556c9",
          "url": "https://github.com/davesnx/ache/commit/100776a1a615fbd399dd9e6ff0ad02e0c1da76c4"
        },
        "date": 1796076509303,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15907,
            "unit": "instr/req",
            "extra": "requests=118174 minor_gcs=331 major_gcs=35"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 695.1,
            "unit": "words/req",
            "extra": "requests=118174 minor_gcs=331 major_gcs=35"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 23.6,
            "unit": "words/req",
            "extra": "requests=118174 minor_gcs=331 major_gcs=35"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37564,
            "unit": "instr/req",
            "extra": "requests=54853 minor_gcs=433 major_gcs=119"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1566.4,
            "unit": "words/req",
            "extra": "requests=54853 minor_gcs=433 major_gcs=119"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 135.78,
            "unit": "words/req",
            "extra": "requests=54853 minor_gcs=433 major_gcs=119"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24949,
            "unit": "instr/req",
            "extra": "requests=93335 minor_gcs=329 major_gcs=35"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 872.8,
            "unit": "words/req",
            "extra": "requests=93335 minor_gcs=329 major_gcs=35"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 29.78,
            "unit": "words/req",
            "extra": "requests=93335 minor_gcs=329 major_gcs=35"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 134576,
            "unit": "instr/req",
            "extra": "requests=17845 minor_gcs=648 major_gcs=143"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7406.7,
            "unit": "words/req",
            "extra": "requests=17845 minor_gcs=648 major_gcs=143"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 311.93,
            "unit": "words/req",
            "extra": "requests=17845 minor_gcs=648 major_gcs=143"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 344030,
            "unit": "instr/req",
            "extra": "requests=6510 minor_gcs=331 major_gcs=133"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7324.2,
            "unit": "words/req",
            "extra": "requests=6510 minor_gcs=331 major_gcs=133"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 370.11,
            "unit": "words/req",
            "extra": "requests=6510 minor_gcs=331 major_gcs=133"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15654,
            "unit": "instr/req",
            "extra": "requests=136262 minor_gcs=241 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=136262 minor_gcs=241 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.39,
            "unit": "words/req",
            "extra": "requests=136262 minor_gcs=241 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55071,
            "unit": "instr/req",
            "extra": "requests=25199 minor_gcs=275 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2761.1,
            "unit": "words/req",
            "extra": "requests=25199 minor_gcs=275 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 51.99,
            "unit": "words/req",
            "extra": "requests=25199 minor_gcs=275 major_gcs=19"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24571,
            "unit": "instr/req",
            "extra": "requests=100736 minor_gcs=248 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=100736 minor_gcs=248 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 11.75,
            "unit": "words/req",
            "extra": "requests=100736 minor_gcs=248 major_gcs=13"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113464,
            "unit": "instr/req",
            "extra": "requests=21182 minor_gcs=362 major_gcs=109"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3131.3,
            "unit": "words/req",
            "extra": "requests=21182 minor_gcs=362 major_gcs=109"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 117.34,
            "unit": "words/req",
            "extra": "requests=21182 minor_gcs=362 major_gcs=109"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338833,
            "unit": "instr/req",
            "extra": "requests=6632 minor_gcs=246 major_gcs=123"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3007,
            "unit": "words/req",
            "extra": "requests=6632 minor_gcs=246 major_gcs=123"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.27,
            "unit": "words/req",
            "extra": "requests=6632 minor_gcs=246 major_gcs=123"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23259,
            "unit": "instr/req",
            "extra": "requests=82866 minor_gcs=235 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 711.8,
            "unit": "words/req",
            "extra": "requests=82866 minor_gcs=235 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 20.39,
            "unit": "words/req",
            "extra": "requests=82866 minor_gcs=235 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46657,
            "unit": "instr/req",
            "extra": "requests=36104 minor_gcs=352 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2483.5,
            "unit": "words/req",
            "extra": "requests=36104 minor_gcs=352 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.16,
            "unit": "words/req",
            "extra": "requests=36104 minor_gcs=352 major_gcs=19"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32316,
            "unit": "instr/req",
            "extra": "requests=66374 minor_gcs=235 major_gcs=20"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 889.9,
            "unit": "words/req",
            "extra": "requests=66374 minor_gcs=235 major_gcs=20"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 25.73,
            "unit": "words/req",
            "extra": "requests=66374 minor_gcs=235 major_gcs=20"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 70403,
            "unit": "instr/req",
            "extra": "requests=29924 minor_gcs=195 major_gcs=17"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1630.7,
            "unit": "words/req",
            "extra": "requests=29924 minor_gcs=195 major_gcs=17"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 46.22,
            "unit": "words/req",
            "extra": "requests=29924 minor_gcs=195 major_gcs=17"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 299829,
            "unit": "instr/req",
            "extra": "requests=7183 minor_gcs=268 major_gcs=134"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1580,
            "unit": "words/req",
            "extra": "requests=7183 minor_gcs=268 major_gcs=134"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 120.32,
            "unit": "words/req",
            "extra": "requests=7183 minor_gcs=268 major_gcs=134"
          }
        ]
      },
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
          "id": "f2d838e0e52d3cb8f99d1e6d842616474b749d74",
          "message": "Merge pull request #37 from davesnx/t-tls-eof-quiet\n\nache-lwt-tls: a handshake that fails at once goes to on_handshake_error",
          "timestamp": "2026-12-01T09:36:52+01:00",
          "tree_id": "417a0a535e42bf694cc472faf898c43e9d2d9cf8",
          "url": "https://github.com/davesnx/ache/commit/f2d838e0e52d3cb8f99d1e6d842616474b749d74"
        },
        "date": 1796114728287,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15187,
            "unit": "instr/req",
            "extra": "requests=159543 minor_gcs=434 major_gcs=42"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 678.9,
            "unit": "words/req",
            "extra": "requests=159543 minor_gcs=434 major_gcs=42"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.29,
            "unit": "words/req",
            "extra": "requests=159543 minor_gcs=434 major_gcs=42"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37800,
            "unit": "instr/req",
            "extra": "requests=65678 minor_gcs=519 major_gcs=146"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1569.5,
            "unit": "words/req",
            "extra": "requests=65678 minor_gcs=519 major_gcs=146"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 138.4,
            "unit": "words/req",
            "extra": "requests=65678 minor_gcs=519 major_gcs=146"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24136,
            "unit": "instr/req",
            "extra": "requests=119390 minor_gcs=409 major_gcs=39"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 856.3,
            "unit": "words/req",
            "extra": "requests=119390 minor_gcs=409 major_gcs=39"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.77,
            "unit": "words/req",
            "extra": "requests=119390 minor_gcs=409 major_gcs=39"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 133295,
            "unit": "instr/req",
            "extra": "requests=22429 minor_gcs=808 major_gcs=180"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7370.5,
            "unit": "words/req",
            "extra": "requests=22429 minor_gcs=808 major_gcs=180"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 307.04,
            "unit": "words/req",
            "extra": "requests=22429 minor_gcs=808 major_gcs=180"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 346205,
            "unit": "instr/req",
            "extra": "requests=7154 minor_gcs=374 major_gcs=146"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7329.6,
            "unit": "words/req",
            "extra": "requests=7154 minor_gcs=374 major_gcs=146"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 394.83,
            "unit": "words/req",
            "extra": "requests=7154 minor_gcs=374 major_gcs=146"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15709,
            "unit": "instr/req",
            "extra": "requests=156034 minor_gcs=277 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=156034 minor_gcs=277 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.64,
            "unit": "words/req",
            "extra": "requests=156034 minor_gcs=277 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55077,
            "unit": "instr/req",
            "extra": "requests=36089 minor_gcs=394 major_gcs=27"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2761.1,
            "unit": "words/req",
            "extra": "requests=36089 minor_gcs=394 major_gcs=27"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 52.2,
            "unit": "words/req",
            "extra": "requests=36089 minor_gcs=394 major_gcs=27"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24641,
            "unit": "instr/req",
            "extra": "requests=115459 minor_gcs=284 major_gcs=16"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=115459 minor_gcs=284 major_gcs=16"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.09,
            "unit": "words/req",
            "extra": "requests=115459 minor_gcs=284 major_gcs=16"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113175,
            "unit": "instr/req",
            "extra": "requests=25448 minor_gcs=434 major_gcs=130"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3131.3,
            "unit": "words/req",
            "extra": "requests=25448 minor_gcs=434 major_gcs=130"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 117.04,
            "unit": "words/req",
            "extra": "requests=25448 minor_gcs=434 major_gcs=130"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338777,
            "unit": "instr/req",
            "extra": "requests=7680 minor_gcs=285 major_gcs=142"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3005.6,
            "unit": "words/req",
            "extra": "requests=7680 minor_gcs=285 major_gcs=142"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.31,
            "unit": "words/req",
            "extra": "requests=7680 minor_gcs=285 major_gcs=142"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23092,
            "unit": "instr/req",
            "extra": "requests=100853 minor_gcs=284 major_gcs=23"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 707.4,
            "unit": "words/req",
            "extra": "requests=100853 minor_gcs=284 major_gcs=23"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.68,
            "unit": "words/req",
            "extra": "requests=100853 minor_gcs=284 major_gcs=23"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46616,
            "unit": "instr/req",
            "extra": "requests=56309 minor_gcs=548 major_gcs=29"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2483.4,
            "unit": "words/req",
            "extra": "requests=56309 minor_gcs=548 major_gcs=29"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.07,
            "unit": "words/req",
            "extra": "requests=56309 minor_gcs=548 major_gcs=29"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32122,
            "unit": "instr/req",
            "extra": "requests=81297 minor_gcs=286 major_gcs=24"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 884.4,
            "unit": "words/req",
            "extra": "requests=81297 minor_gcs=286 major_gcs=24"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.57,
            "unit": "words/req",
            "extra": "requests=81297 minor_gcs=286 major_gcs=24"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 70484,
            "unit": "instr/req",
            "extra": "requests=34866 minor_gcs=227 major_gcs=19"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1633.3,
            "unit": "words/req",
            "extra": "requests=34866 minor_gcs=227 major_gcs=19"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 47.17,
            "unit": "words/req",
            "extra": "requests=34866 minor_gcs=227 major_gcs=19"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 299572,
            "unit": "instr/req",
            "extra": "requests=7980 minor_gcs=295 major_gcs=147"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1578.4,
            "unit": "words/req",
            "extra": "requests=7980 minor_gcs=295 major_gcs=147"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 119.54,
            "unit": "words/req",
            "extra": "requests=7980 minor_gcs=295 major_gcs=147"
          }
        ]
      },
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
          "id": "7779606176e9b866b52385c200eb5753eef1bffb",
          "message": "Merge pull request #39 from davesnx/t-lwt-idle-flake",
          "timestamp": "2026-12-01T10:17:03+01:00",
          "tree_id": "c9830012b306dc19186f4547ba38bec86c9c8546",
          "url": "https://github.com/davesnx/ache/commit/7779606176e9b866b52385c200eb5753eef1bffb"
        },
        "date": 1796117158748,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15194,
            "unit": "instr/req",
            "extra": "requests=112321 minor_gcs=306 major_gcs=30"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 678.8,
            "unit": "words/req",
            "extra": "requests=112321 minor_gcs=306 major_gcs=30"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.31,
            "unit": "words/req",
            "extra": "requests=112321 minor_gcs=306 major_gcs=30"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37809,
            "unit": "instr/req",
            "extra": "requests=43417 minor_gcs=339 major_gcs=96"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1573.4,
            "unit": "words/req",
            "extra": "requests=43417 minor_gcs=339 major_gcs=96"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 138.58,
            "unit": "words/req",
            "extra": "requests=43417 minor_gcs=339 major_gcs=96"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24132,
            "unit": "instr/req",
            "extra": "requests=85346 minor_gcs=293 major_gcs=28"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 856.2,
            "unit": "words/req",
            "extra": "requests=85346 minor_gcs=293 major_gcs=28"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.73,
            "unit": "words/req",
            "extra": "requests=85346 minor_gcs=293 major_gcs=28"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 133699,
            "unit": "instr/req",
            "extra": "requests=14592 minor_gcs=505 major_gcs=118"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7350.7,
            "unit": "words/req",
            "extra": "requests=14592 minor_gcs=505 major_gcs=118"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 315,
            "unit": "words/req",
            "extra": "requests=14592 minor_gcs=505 major_gcs=118"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 343415,
            "unit": "instr/req",
            "extra": "requests=5098 minor_gcs=248 major_gcs=104"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7291.4,
            "unit": "words/req",
            "extra": "requests=5098 minor_gcs=248 major_gcs=104"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 378.46,
            "unit": "words/req",
            "extra": "requests=5098 minor_gcs=248 major_gcs=104"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15715,
            "unit": "instr/req",
            "extra": "requests=106332 minor_gcs=188 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=106332 minor_gcs=188 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.64,
            "unit": "words/req",
            "extra": "requests=106332 minor_gcs=188 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55077,
            "unit": "instr/req",
            "extra": "requests=25452 minor_gcs=278 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2761.1,
            "unit": "words/req",
            "extra": "requests=25452 minor_gcs=278 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 52.02,
            "unit": "words/req",
            "extra": "requests=25452 minor_gcs=278 major_gcs=19"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24670,
            "unit": "instr/req",
            "extra": "requests=88800 minor_gcs=220 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=88800 minor_gcs=220 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.19,
            "unit": "words/req",
            "extra": "requests=88800 minor_gcs=220 major_gcs=13"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113199,
            "unit": "instr/req",
            "extra": "requests=16750 minor_gcs=285 major_gcs=85"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3130.6,
            "unit": "words/req",
            "extra": "requests=16750 minor_gcs=285 major_gcs=85"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 117.31,
            "unit": "words/req",
            "extra": "requests=16750 minor_gcs=285 major_gcs=85"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338661,
            "unit": "instr/req",
            "extra": "requests=5308 minor_gcs=197 major_gcs=99"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3005.8,
            "unit": "words/req",
            "extra": "requests=5308 minor_gcs=197 major_gcs=99"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.26,
            "unit": "words/req",
            "extra": "requests=5308 minor_gcs=197 major_gcs=99"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 22996,
            "unit": "instr/req",
            "extra": "requests=68856 minor_gcs=193 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 705.8,
            "unit": "words/req",
            "extra": "requests=68856 minor_gcs=193 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.09,
            "unit": "words/req",
            "extra": "requests=68856 minor_gcs=193 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46645,
            "unit": "instr/req",
            "extra": "requests=35509 minor_gcs=345 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2483.5,
            "unit": "words/req",
            "extra": "requests=35509 minor_gcs=345 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.09,
            "unit": "words/req",
            "extra": "requests=35509 minor_gcs=345 major_gcs=19"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32005,
            "unit": "instr/req",
            "extra": "requests=56996 minor_gcs=200 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 882.9,
            "unit": "words/req",
            "extra": "requests=56996 minor_gcs=200 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 23.98,
            "unit": "words/req",
            "extra": "requests=56996 minor_gcs=200 major_gcs=16"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69865,
            "unit": "instr/req",
            "extra": "requests=24162 minor_gcs=156 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1622.1,
            "unit": "words/req",
            "extra": "requests=24162 minor_gcs=156 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.34,
            "unit": "words/req",
            "extra": "requests=24162 minor_gcs=156 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300189,
            "unit": "instr/req",
            "extra": "requests=5644 minor_gcs=213 major_gcs=106"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1582.3,
            "unit": "words/req",
            "extra": "requests=5644 minor_gcs=213 major_gcs=106"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 122.43,
            "unit": "words/req",
            "extra": "requests=5644 minor_gcs=213 major_gcs=106"
          }
        ]
      },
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
          "id": "133f956a487bbd8c4624d7f1a6ae1bc9b655ee8a",
          "message": "Merge pull request #38 from davesnx/t-eio-tls-echo\n\nache-eio-tls: the server drives Tls.Engine itself; 64 KiB TLS echo −30 % user, −73 % kernel instructions",
          "timestamp": "2026-12-01T10:59:24+01:00",
          "tree_id": "6a7150d92c119bfc32833ece72e93fc89b64f9f5",
          "url": "https://github.com/davesnx/ache/commit/133f956a487bbd8c4624d7f1a6ae1bc9b655ee8a"
        },
        "date": 1796119774865,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15224,
            "unit": "instr/req",
            "extra": "requests=100461 minor_gcs=273 major_gcs=26"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 679.8,
            "unit": "words/req",
            "extra": "requests=100461 minor_gcs=273 major_gcs=26"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.45,
            "unit": "words/req",
            "extra": "requests=100461 minor_gcs=273 major_gcs=26"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37676,
            "unit": "instr/req",
            "extra": "requests=41099 minor_gcs=326 major_gcs=91"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1569.8,
            "unit": "words/req",
            "extra": "requests=41099 minor_gcs=326 major_gcs=91"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 137.93,
            "unit": "words/req",
            "extra": "requests=41099 minor_gcs=326 major_gcs=91"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24192,
            "unit": "instr/req",
            "extra": "requests=76737 minor_gcs=264 major_gcs=26"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 856.7,
            "unit": "words/req",
            "extra": "requests=76737 minor_gcs=264 major_gcs=26"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.99,
            "unit": "words/req",
            "extra": "requests=76737 minor_gcs=264 major_gcs=26"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 133413,
            "unit": "instr/req",
            "extra": "requests=13758 minor_gcs=489 major_gcs=111"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7361.8,
            "unit": "words/req",
            "extra": "requests=13758 minor_gcs=489 major_gcs=111"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 309.84,
            "unit": "words/req",
            "extra": "requests=13758 minor_gcs=489 major_gcs=111"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 348441,
            "unit": "instr/req",
            "extra": "requests=4777 minor_gcs=252 major_gcs=98"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7359.3,
            "unit": "words/req",
            "extra": "requests=4777 minor_gcs=252 major_gcs=98"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 412.15,
            "unit": "words/req",
            "extra": "requests=4777 minor_gcs=252 major_gcs=98"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55140,
            "unit": "instr/req",
            "extra": "requests=20312 minor_gcs=222 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2761.2,
            "unit": "words/req",
            "extra": "requests=20312 minor_gcs=222 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 52.08,
            "unit": "words/req",
            "extra": "requests=20312 minor_gcs=222 major_gcs=16"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24627,
            "unit": "instr/req",
            "extra": "requests=78720 minor_gcs=194 major_gcs=11"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=78720 minor_gcs=194 major_gcs=11"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.07,
            "unit": "words/req",
            "extra": "requests=78720 minor_gcs=194 major_gcs=11"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113641,
            "unit": "instr/req",
            "extra": "requests=16976 minor_gcs=291 major_gcs=88"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3132.6,
            "unit": "words/req",
            "extra": "requests=16976 minor_gcs=291 major_gcs=88"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 117.79,
            "unit": "words/req",
            "extra": "requests=16976 minor_gcs=291 major_gcs=88"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338909,
            "unit": "instr/req",
            "extra": "requests=5029 minor_gcs=187 major_gcs=93"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3004.7,
            "unit": "words/req",
            "extra": "requests=5029 minor_gcs=187 major_gcs=93"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.64,
            "unit": "words/req",
            "extra": "requests=5029 minor_gcs=187 major_gcs=93"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23000,
            "unit": "instr/req",
            "extra": "requests=57813 minor_gcs=162 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 705.8,
            "unit": "words/req",
            "extra": "requests=57813 minor_gcs=162 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.09,
            "unit": "words/req",
            "extra": "requests=57813 minor_gcs=162 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46648,
            "unit": "instr/req",
            "extra": "requests=28091 minor_gcs=274 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2483.5,
            "unit": "words/req",
            "extra": "requests=28091 minor_gcs=274 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.13,
            "unit": "words/req",
            "extra": "requests=28091 minor_gcs=274 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32023,
            "unit": "instr/req",
            "extra": "requests=49025 minor_gcs=173 major_gcs=14"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 882.8,
            "unit": "words/req",
            "extra": "requests=49025 minor_gcs=173 major_gcs=14"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.11,
            "unit": "words/req",
            "extra": "requests=49025 minor_gcs=173 major_gcs=14"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 70187,
            "unit": "instr/req",
            "extra": "requests=22516 minor_gcs=146 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1627.6,
            "unit": "words/req",
            "extra": "requests=22516 minor_gcs=146 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 45.38,
            "unit": "words/req",
            "extra": "requests=22516 minor_gcs=146 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 299883,
            "unit": "instr/req",
            "extra": "requests=5554 minor_gcs=210 major_gcs=105"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1582.9,
            "unit": "words/req",
            "extra": "requests=5554 minor_gcs=210 major_gcs=105"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 122.52,
            "unit": "words/req",
            "extra": "requests=5554 minor_gcs=210 major_gcs=105"
          }
        ]
      },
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
          "id": "183fa7893030b2a8fd5bd0f7562eed9e1689247e",
          "message": "Merge pull request #40 from davesnx/t-minor-heap-bound\n\nServer.run ?minor_heap_words: reject sizes above 2^28 words",
          "timestamp": "2026-12-01T11:08:39+01:00",
          "tree_id": "5f22bfd1c636b03363af54817c78ef55a36633f2",
          "url": "https://github.com/davesnx/ache/commit/183fa7893030b2a8fd5bd0f7562eed9e1689247e"
        },
        "date": 1796120178432,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15215,
            "unit": "instr/req",
            "extra": "requests=81376 minor_gcs=222 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 678.9,
            "unit": "words/req",
            "extra": "requests=81376 minor_gcs=222 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.39,
            "unit": "words/req",
            "extra": "requests=81376 minor_gcs=222 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37881,
            "unit": "instr/req",
            "extra": "requests=33891 minor_gcs=265 major_gcs=76"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1575.1,
            "unit": "words/req",
            "extra": "requests=33891 minor_gcs=265 major_gcs=76"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 139.47,
            "unit": "words/req",
            "extra": "requests=33891 minor_gcs=265 major_gcs=76"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24135,
            "unit": "instr/req",
            "extra": "requests=62926 minor_gcs=215 major_gcs=21"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 855.9,
            "unit": "words/req",
            "extra": "requests=62926 minor_gcs=215 major_gcs=21"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.62,
            "unit": "words/req",
            "extra": "requests=62926 minor_gcs=215 major_gcs=21"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 133200,
            "unit": "instr/req",
            "extra": "requests=11559 minor_gcs=409 major_gcs=93"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7357.3,
            "unit": "words/req",
            "extra": "requests=11559 minor_gcs=409 major_gcs=93"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 309.49,
            "unit": "words/req",
            "extra": "requests=11559 minor_gcs=409 major_gcs=93"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 338018,
            "unit": "instr/req",
            "extra": "requests=3997 minor_gcs=187 major_gcs=81"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7184.5,
            "unit": "words/req",
            "extra": "requests=3997 minor_gcs=187 major_gcs=81"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 343.26,
            "unit": "words/req",
            "extra": "requests=3997 minor_gcs=187 major_gcs=81"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15689,
            "unit": "instr/req",
            "extra": "requests=83074 minor_gcs=147 major_gcs=8"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=83074 minor_gcs=147 major_gcs=8"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.67,
            "unit": "words/req",
            "extra": "requests=83074 minor_gcs=147 major_gcs=8"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55123,
            "unit": "instr/req",
            "extra": "requests=20649 minor_gcs=225 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2761.1,
            "unit": "words/req",
            "extra": "requests=20649 minor_gcs=225 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 51.89,
            "unit": "words/req",
            "extra": "requests=20649 minor_gcs=225 major_gcs=16"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24635,
            "unit": "instr/req",
            "extra": "requests=64480 minor_gcs=159 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=64480 minor_gcs=159 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.13,
            "unit": "words/req",
            "extra": "requests=64480 minor_gcs=159 major_gcs=9"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113362,
            "unit": "instr/req",
            "extra": "requests=13096 minor_gcs=223 major_gcs=67"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3132.2,
            "unit": "words/req",
            "extra": "requests=13096 minor_gcs=223 major_gcs=67"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 117.1,
            "unit": "words/req",
            "extra": "requests=13096 minor_gcs=223 major_gcs=67"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 339333,
            "unit": "instr/req",
            "extra": "requests=4066 minor_gcs=152 major_gcs=76"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3007.6,
            "unit": "words/req",
            "extra": "requests=4066 minor_gcs=152 major_gcs=76"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.36,
            "unit": "words/req",
            "extra": "requests=4066 minor_gcs=152 major_gcs=76"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23001,
            "unit": "instr/req",
            "extra": "requests=49604 minor_gcs=139 major_gcs=11"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 705.8,
            "unit": "words/req",
            "extra": "requests=49604 minor_gcs=139 major_gcs=11"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.11,
            "unit": "words/req",
            "extra": "requests=49604 minor_gcs=139 major_gcs=11"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46669,
            "unit": "instr/req",
            "extra": "requests=28202 minor_gcs=275 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2483.4,
            "unit": "words/req",
            "extra": "requests=28202 minor_gcs=275 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.11,
            "unit": "words/req",
            "extra": "requests=28202 minor_gcs=275 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 31987,
            "unit": "instr/req",
            "extra": "requests=43632 minor_gcs=153 major_gcs=12"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 882.9,
            "unit": "words/req",
            "extra": "requests=43632 minor_gcs=153 major_gcs=12"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24,
            "unit": "words/req",
            "extra": "requests=43632 minor_gcs=153 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69997,
            "unit": "instr/req",
            "extra": "requests=18812 minor_gcs=121 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1622.7,
            "unit": "words/req",
            "extra": "requests=18812 minor_gcs=121 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.51,
            "unit": "words/req",
            "extra": "requests=18812 minor_gcs=121 major_gcs=10"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300880,
            "unit": "instr/req",
            "extra": "requests=4234 minor_gcs=164 major_gcs=82"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1587.6,
            "unit": "words/req",
            "extra": "requests=4234 minor_gcs=164 major_gcs=82"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 125.3,
            "unit": "words/req",
            "extra": "requests=4234 minor_gcs=164 major_gcs=82"
          }
        ]
      },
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
          "id": "c1fed6f4bf27ae1362eefafa5266f8f4ea75a21d",
          "message": "Merge pull request #35 from davesnx/t-bench-lwt-tls\n\nBenchmarks: an Lwt TLS server, so cost.sh --tls measures Lwt TLS like Eio and Miou",
          "timestamp": "2026-12-01T11:18:51+01:00",
          "tree_id": "766fe4288b79187858368665ad58efb221fa41a9",
          "url": "https://github.com/davesnx/ache/commit/c1fed6f4bf27ae1362eefafa5266f8f4ea75a21d"
        },
        "date": 1796120782208,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15201,
            "unit": "instr/req",
            "extra": "requests=86798 minor_gcs=236 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 679,
            "unit": "words/req",
            "extra": "requests=86798 minor_gcs=236 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.32,
            "unit": "words/req",
            "extra": "requests=86798 minor_gcs=236 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37709,
            "unit": "instr/req",
            "extra": "requests=34919 minor_gcs=275 major_gcs=77"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1573.1,
            "unit": "words/req",
            "extra": "requests=34919 minor_gcs=275 major_gcs=77"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 137.83,
            "unit": "words/req",
            "extra": "requests=34919 minor_gcs=275 major_gcs=77"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24128,
            "unit": "instr/req",
            "extra": "requests=66590 minor_gcs=228 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 856,
            "unit": "words/req",
            "extra": "requests=66590 minor_gcs=228 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.68,
            "unit": "words/req",
            "extra": "requests=66590 minor_gcs=228 major_gcs=22"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 133007,
            "unit": "instr/req",
            "extra": "requests=12575 minor_gcs=446 major_gcs=101"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7349.4,
            "unit": "words/req",
            "extra": "requests=12575 minor_gcs=446 major_gcs=101"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 308.22,
            "unit": "words/req",
            "extra": "requests=12575 minor_gcs=446 major_gcs=101"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 346417,
            "unit": "instr/req",
            "extra": "requests=4228 minor_gcs=223 major_gcs=86"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7316.5,
            "unit": "words/req",
            "extra": "requests=4228 minor_gcs=223 major_gcs=86"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 400.16,
            "unit": "words/req",
            "extra": "requests=4228 minor_gcs=223 major_gcs=86"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15676,
            "unit": "instr/req",
            "extra": "requests=93504 minor_gcs=165 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=93504 minor_gcs=165 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.59,
            "unit": "words/req",
            "extra": "requests=93504 minor_gcs=165 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55082,
            "unit": "instr/req",
            "extra": "requests=21226 minor_gcs=232 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2761,
            "unit": "words/req",
            "extra": "requests=21226 minor_gcs=232 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 52.15,
            "unit": "words/req",
            "extra": "requests=21226 minor_gcs=232 major_gcs=16"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24645,
            "unit": "instr/req",
            "extra": "requests=70221 minor_gcs=173 major_gcs=10"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=70221 minor_gcs=173 major_gcs=10"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.04,
            "unit": "words/req",
            "extra": "requests=70221 minor_gcs=173 major_gcs=10"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113484,
            "unit": "instr/req",
            "extra": "requests=14174 minor_gcs=243 major_gcs=73"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3133.1,
            "unit": "words/req",
            "extra": "requests=14174 minor_gcs=243 major_gcs=73"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 117.74,
            "unit": "words/req",
            "extra": "requests=14174 minor_gcs=243 major_gcs=73"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 339478,
            "unit": "instr/req",
            "extra": "requests=4428 minor_gcs=166 major_gcs=83"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3006.5,
            "unit": "words/req",
            "extra": "requests=4428 minor_gcs=166 major_gcs=83"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.24,
            "unit": "words/req",
            "extra": "requests=4428 minor_gcs=166 major_gcs=83"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23003,
            "unit": "instr/req",
            "extra": "requests=53707 minor_gcs=150 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 705.8,
            "unit": "words/req",
            "extra": "requests=53707 minor_gcs=150 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.03,
            "unit": "words/req",
            "extra": "requests=53707 minor_gcs=150 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46658,
            "unit": "instr/req",
            "extra": "requests=28082 minor_gcs=274 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2483.6,
            "unit": "words/req",
            "extra": "requests=28082 minor_gcs=274 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.17,
            "unit": "words/req",
            "extra": "requests=28082 minor_gcs=274 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32039,
            "unit": "instr/req",
            "extra": "requests=45356 minor_gcs=160 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 882.8,
            "unit": "words/req",
            "extra": "requests=45356 minor_gcs=160 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.13,
            "unit": "words/req",
            "extra": "requests=45356 minor_gcs=160 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69925,
            "unit": "instr/req",
            "extra": "requests=19296 minor_gcs=124 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1622.5,
            "unit": "words/req",
            "extra": "requests=19296 minor_gcs=124 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.37,
            "unit": "words/req",
            "extra": "requests=19296 minor_gcs=124 major_gcs=10"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300937,
            "unit": "instr/req",
            "extra": "requests=4906 minor_gcs=188 major_gcs=94"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1584.7,
            "unit": "words/req",
            "extra": "requests=4906 minor_gcs=188 major_gcs=94"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 124.3,
            "unit": "words/req",
            "extra": "requests=4906 minor_gcs=188 major_gcs=94"
          }
        ]
      },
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
          "id": "735ff67f61b8df35ffd005dc7641b20e961e9d23",
          "message": "Merge pull request #41 from davesnx/t-bench-eio-backend\n\nBenchmark history: Eio on io_uring or a failure, never a silent fallback to posix",
          "timestamp": "2026-12-01T13:54:08+01:00",
          "tree_id": "9c622ef2da11e55e6035990594929a4269293a25",
          "url": "https://github.com/davesnx/ache/commit/735ff67f61b8df35ffd005dc7641b20e961e9d23"
        },
        "date": 1796130126298,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15179,
            "unit": "instr/req",
            "extra": "requests=84271 minor_gcs=229 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 678.8,
            "unit": "words/req",
            "extra": "requests=84271 minor_gcs=229 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.27,
            "unit": "words/req",
            "extra": "requests=84271 minor_gcs=229 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37758,
            "unit": "instr/req",
            "extra": "requests=35177 minor_gcs=275 major_gcs=78"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1571.7,
            "unit": "words/req",
            "extra": "requests=35177 minor_gcs=275 major_gcs=78"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 138.62,
            "unit": "words/req",
            "extra": "requests=35177 minor_gcs=275 major_gcs=78"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24149,
            "unit": "instr/req",
            "extra": "requests=64343 minor_gcs=221 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 855.8,
            "unit": "words/req",
            "extra": "requests=64343 minor_gcs=221 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.68,
            "unit": "words/req",
            "extra": "requests=64343 minor_gcs=221 major_gcs=22"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 133118,
            "unit": "instr/req",
            "extra": "requests=11433 minor_gcs=407 major_gcs=92"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7353.2,
            "unit": "words/req",
            "extra": "requests=11433 minor_gcs=407 major_gcs=92"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 307.75,
            "unit": "words/req",
            "extra": "requests=11433 minor_gcs=407 major_gcs=92"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 344933,
            "unit": "instr/req",
            "extra": "requests=4146 minor_gcs=210 major_gcs=84"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7285.2,
            "unit": "words/req",
            "extra": "requests=4146 minor_gcs=210 major_gcs=84"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 400.33,
            "unit": "words/req",
            "extra": "requests=4146 minor_gcs=210 major_gcs=84"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15701,
            "unit": "instr/req",
            "extra": "requests=89356 minor_gcs=158 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 450.7,
            "unit": "words/req",
            "extra": "requests=89356 minor_gcs=158 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.61,
            "unit": "words/req",
            "extra": "requests=89356 minor_gcs=158 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55147,
            "unit": "instr/req",
            "extra": "requests=20366 minor_gcs=223 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2761.1,
            "unit": "words/req",
            "extra": "requests=20366 minor_gcs=223 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 52.18,
            "unit": "words/req",
            "extra": "requests=20366 minor_gcs=223 major_gcs=16"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24612,
            "unit": "instr/req",
            "extra": "requests=68115 minor_gcs=168 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 627.7,
            "unit": "words/req",
            "extra": "requests=68115 minor_gcs=168 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.05,
            "unit": "words/req",
            "extra": "requests=68115 minor_gcs=168 major_gcs=9"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 113071,
            "unit": "instr/req",
            "extra": "requests=13403 minor_gcs=228 major_gcs=68"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3130.2,
            "unit": "words/req",
            "extra": "requests=13403 minor_gcs=228 major_gcs=68"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 117.29,
            "unit": "words/req",
            "extra": "requests=13403 minor_gcs=228 major_gcs=68"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 339163,
            "unit": "instr/req",
            "extra": "requests=4414 minor_gcs=164 major_gcs=82"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3006.2,
            "unit": "words/req",
            "extra": "requests=4414 minor_gcs=164 major_gcs=82"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 127.55,
            "unit": "words/req",
            "extra": "requests=4414 minor_gcs=164 major_gcs=82"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 22995,
            "unit": "instr/req",
            "extra": "requests=50366 minor_gcs=141 major_gcs=11"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 705.8,
            "unit": "words/req",
            "extra": "requests=50366 minor_gcs=141 major_gcs=11"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.1,
            "unit": "words/req",
            "extra": "requests=50366 minor_gcs=141 major_gcs=11"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46650,
            "unit": "instr/req",
            "extra": "requests=28147 minor_gcs=274 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2483.5,
            "unit": "words/req",
            "extra": "requests=28147 minor_gcs=274 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.08,
            "unit": "words/req",
            "extra": "requests=28147 minor_gcs=274 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 31978,
            "unit": "instr/req",
            "extra": "requests=43762 minor_gcs=153 major_gcs=12"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 882.7,
            "unit": "words/req",
            "extra": "requests=43762 minor_gcs=153 major_gcs=12"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 23.92,
            "unit": "words/req",
            "extra": "requests=43762 minor_gcs=153 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 70051,
            "unit": "instr/req",
            "extra": "requests=18591 minor_gcs=120 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1622.6,
            "unit": "words/req",
            "extra": "requests=18591 minor_gcs=120 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.7,
            "unit": "words/req",
            "extra": "requests=18591 minor_gcs=120 major_gcs=10"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300717,
            "unit": "instr/req",
            "extra": "requests=4827 minor_gcs=184 major_gcs=92"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1584.9,
            "unit": "words/req",
            "extra": "requests=4827 minor_gcs=184 major_gcs=92"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 123.71,
            "unit": "words/req",
            "extra": "requests=4827 minor_gcs=184 major_gcs=92"
          }
        ]
      },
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
          "id": "67a46ec5e9aa61dd7a625f6435ff626328966f1e",
          "message": "Merge pull request #32 from davesnx/t-body-buffer-keep\n\nConnections keep their body buffers between requests: 33-51 % fewer instructions on a 64 KiB echo",
          "timestamp": "2026-12-01T14:20:57+01:00",
          "tree_id": "e7817e73bbcdd54fe117f4f0f61ed9acea4675ad",
          "url": "https://github.com/davesnx/ache/commit/67a46ec5e9aa61dd7a625f6435ff626328966f1e"
        },
        "date": 1796131710525,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15206,
            "unit": "instr/req",
            "extra": "requests=84762 minor_gcs=232 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 680,
            "unit": "words/req",
            "extra": "requests=84762 minor_gcs=232 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.44,
            "unit": "words/req",
            "extra": "requests=84762 minor_gcs=232 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37882,
            "unit": "instr/req",
            "extra": "requests=35081 minor_gcs=277 major_gcs=78"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1572.4,
            "unit": "words/req",
            "extra": "requests=35081 minor_gcs=277 major_gcs=78"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 139.07,
            "unit": "words/req",
            "extra": "requests=35081 minor_gcs=277 major_gcs=78"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24139,
            "unit": "instr/req",
            "extra": "requests=65434 minor_gcs=225 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 856.8,
            "unit": "words/req",
            "extra": "requests=65434 minor_gcs=225 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.68,
            "unit": "words/req",
            "extra": "requests=65434 minor_gcs=225 major_gcs=22"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 127176,
            "unit": "instr/req",
            "extra": "requests=11911 minor_gcs=358 major_gcs=48"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7349.1,
            "unit": "words/req",
            "extra": "requests=11911 minor_gcs=358 major_gcs=48"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 317.66,
            "unit": "words/req",
            "extra": "requests=11911 minor_gcs=358 major_gcs=48"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 345865,
            "unit": "instr/req",
            "extra": "requests=4146 minor_gcs=220 major_gcs=85"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7297.8,
            "unit": "words/req",
            "extra": "requests=4146 minor_gcs=220 major_gcs=85"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 398.03,
            "unit": "words/req",
            "extra": "requests=4146 minor_gcs=220 major_gcs=85"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15691,
            "unit": "instr/req",
            "extra": "requests=85950 minor_gcs=152 major_gcs=8"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 451.7,
            "unit": "words/req",
            "extra": "requests=85950 minor_gcs=152 major_gcs=8"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.62,
            "unit": "words/req",
            "extra": "requests=85950 minor_gcs=152 major_gcs=8"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55269,
            "unit": "instr/req",
            "extra": "requests=20355 minor_gcs=222 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2760,
            "unit": "words/req",
            "extra": "requests=20355 minor_gcs=222 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 53.65,
            "unit": "words/req",
            "extra": "requests=20355 minor_gcs=222 major_gcs=16"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24663,
            "unit": "instr/req",
            "extra": "requests=68229 minor_gcs=169 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 628.7,
            "unit": "words/req",
            "extra": "requests=68229 minor_gcs=169 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.22,
            "unit": "words/req",
            "extra": "requests=68229 minor_gcs=169 major_gcs=9"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 101415,
            "unit": "instr/req",
            "extra": "requests=14152 minor_gcs=178 major_gcs=19"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3127.6,
            "unit": "words/req",
            "extra": "requests=14152 minor_gcs=178 major_gcs=19"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 118.98,
            "unit": "words/req",
            "extra": "requests=14152 minor_gcs=178 major_gcs=19"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338633,
            "unit": "instr/req",
            "extra": "requests=4318 minor_gcs=160 major_gcs=80"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3006.4,
            "unit": "words/req",
            "extra": "requests=4318 minor_gcs=160 major_gcs=80"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 127.48,
            "unit": "words/req",
            "extra": "requests=4318 minor_gcs=160 major_gcs=80"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23058,
            "unit": "instr/req",
            "extra": "requests=52918 minor_gcs=149 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 707,
            "unit": "words/req",
            "extra": "requests=52918 minor_gcs=149 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.27,
            "unit": "words/req",
            "extra": "requests=52918 minor_gcs=149 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46696,
            "unit": "instr/req",
            "extra": "requests=28226 minor_gcs=275 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2482.6,
            "unit": "words/req",
            "extra": "requests=28226 minor_gcs=275 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.37,
            "unit": "words/req",
            "extra": "requests=28226 minor_gcs=275 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32035,
            "unit": "instr/req",
            "extra": "requests=42867 minor_gcs=151 major_gcs=12"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 883.9,
            "unit": "words/req",
            "extra": "requests=42867 minor_gcs=151 major_gcs=12"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.14,
            "unit": "words/req",
            "extra": "requests=42867 minor_gcs=151 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69521,
            "unit": "instr/req",
            "extra": "requests=18310 minor_gcs=118 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1619.1,
            "unit": "words/req",
            "extra": "requests=18310 minor_gcs=118 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.9,
            "unit": "words/req",
            "extra": "requests=18310 minor_gcs=118 major_gcs=10"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300789,
            "unit": "instr/req",
            "extra": "requests=4746 minor_gcs=183 major_gcs=91"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1585.1,
            "unit": "words/req",
            "extra": "requests=4746 minor_gcs=183 major_gcs=91"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 124.77,
            "unit": "words/req",
            "extra": "requests=4746 minor_gcs=183 major_gcs=91"
          }
        ]
      },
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
          "id": "946c149774c8becdde00aa4707a4c143598d987e",
          "message": "Merge pull request #33 from davesnx/t-lwt-on-listen\n\nAche_lwt.Server.run: on_listen, tcp_nodelay and reuse_port as on Eio and Miou; Ache_miou.Server.run takes clock; several cores with Lwt",
          "timestamp": "2026-12-01T14:53:01+01:00",
          "tree_id": "766bb263cd11ecebf31316d63ddac5ac706164dd",
          "url": "https://github.com/davesnx/ache/commit/946c149774c8becdde00aa4707a4c143598d987e"
        },
        "date": 1796133711720,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15946,
            "unit": "instr/req",
            "extra": "requests=121182 minor_gcs=340 major_gcs=37"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 696.7,
            "unit": "words/req",
            "extra": "requests=121182 minor_gcs=340 major_gcs=37"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 23.61,
            "unit": "words/req",
            "extra": "requests=121182 minor_gcs=340 major_gcs=37"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37605,
            "unit": "instr/req",
            "extra": "requests=53392 minor_gcs=420 major_gcs=118"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1566.8,
            "unit": "words/req",
            "extra": "requests=53392 minor_gcs=420 major_gcs=118"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 136.24,
            "unit": "words/req",
            "extra": "requests=53392 minor_gcs=420 major_gcs=118"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24897,
            "unit": "instr/req",
            "extra": "requests=91565 minor_gcs=322 major_gcs=34"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 873.1,
            "unit": "words/req",
            "extra": "requests=91565 minor_gcs=322 major_gcs=34"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 29.49,
            "unit": "words/req",
            "extra": "requests=91565 minor_gcs=322 major_gcs=34"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 129495,
            "unit": "instr/req",
            "extra": "requests=17835 minor_gcs=541 major_gcs=74"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7407.4,
            "unit": "words/req",
            "extra": "requests=17835 minor_gcs=541 major_gcs=74"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 327.37,
            "unit": "words/req",
            "extra": "requests=17835 minor_gcs=541 major_gcs=74"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 343199,
            "unit": "instr/req",
            "extra": "requests=6636 minor_gcs=330 major_gcs=135"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7299.2,
            "unit": "words/req",
            "extra": "requests=6636 minor_gcs=330 major_gcs=135"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 371.71,
            "unit": "words/req",
            "extra": "requests=6636 minor_gcs=330 major_gcs=135"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15659,
            "unit": "instr/req",
            "extra": "requests=131631 minor_gcs=233 major_gcs=12"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 451.7,
            "unit": "words/req",
            "extra": "requests=131631 minor_gcs=233 major_gcs=12"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.42,
            "unit": "words/req",
            "extra": "requests=131631 minor_gcs=233 major_gcs=12"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55184,
            "unit": "instr/req",
            "extra": "requests=25234 minor_gcs=275 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2760.2,
            "unit": "words/req",
            "extra": "requests=25234 minor_gcs=275 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 53.05,
            "unit": "words/req",
            "extra": "requests=25234 minor_gcs=275 major_gcs=19"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24544,
            "unit": "instr/req",
            "extra": "requests=100098 minor_gcs=247 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 628.7,
            "unit": "words/req",
            "extra": "requests=100098 minor_gcs=247 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 11.59,
            "unit": "words/req",
            "extra": "requests=100098 minor_gcs=247 major_gcs=13"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 101438,
            "unit": "instr/req",
            "extra": "requests=22897 minor_gcs=289 major_gcs=31"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3127.5,
            "unit": "words/req",
            "extra": "requests=22897 minor_gcs=289 major_gcs=31"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 120.2,
            "unit": "words/req",
            "extra": "requests=22897 minor_gcs=289 major_gcs=31"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338707,
            "unit": "instr/req",
            "extra": "requests=6782 minor_gcs=251 major_gcs=125"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3005.8,
            "unit": "words/req",
            "extra": "requests=6782 minor_gcs=251 major_gcs=125"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.1,
            "unit": "words/req",
            "extra": "requests=6782 minor_gcs=251 major_gcs=125"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23300,
            "unit": "instr/req",
            "extra": "requests=83079 minor_gcs=236 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 713.4,
            "unit": "words/req",
            "extra": "requests=83079 minor_gcs=236 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 20.51,
            "unit": "words/req",
            "extra": "requests=83079 minor_gcs=236 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46682,
            "unit": "instr/req",
            "extra": "requests=36195 minor_gcs=353 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2482.5,
            "unit": "words/req",
            "extra": "requests=36195 minor_gcs=353 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.35,
            "unit": "words/req",
            "extra": "requests=36195 minor_gcs=353 major_gcs=19"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32359,
            "unit": "instr/req",
            "extra": "requests=68882 minor_gcs=245 major_gcs=21"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 890.9,
            "unit": "words/req",
            "extra": "requests=68882 minor_gcs=245 major_gcs=21"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 25.79,
            "unit": "words/req",
            "extra": "requests=68882 minor_gcs=245 major_gcs=21"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69751,
            "unit": "instr/req",
            "extra": "requests=30288 minor_gcs=196 major_gcs=17"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1626.5,
            "unit": "words/req",
            "extra": "requests=30288 minor_gcs=196 major_gcs=17"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 45.82,
            "unit": "words/req",
            "extra": "requests=30288 minor_gcs=196 major_gcs=17"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 299683,
            "unit": "instr/req",
            "extra": "requests=7400 minor_gcs=276 major_gcs=138"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1579.3,
            "unit": "words/req",
            "extra": "requests=7400 minor_gcs=276 major_gcs=138"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 120.52,
            "unit": "words/req",
            "extra": "requests=7400 minor_gcs=276 major_gcs=138"
          }
        ]
      },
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
          "id": "d8427349fbf08792ea6a9573be0cb48afc8d0cfc",
          "message": "Merge pull request #42 from davesnx/t-body-tick-drift\n\nache-lwt: body_timeout ticks do not drift with late wakeups",
          "timestamp": "2026-12-01T15:17:56+01:00",
          "tree_id": "f09934bdd274c7f0c5b91a04ee4240ddbd41e306",
          "url": "https://github.com/davesnx/ache/commit/d8427349fbf08792ea6a9573be0cb48afc8d0cfc"
        },
        "date": 1796135160294,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15197,
            "unit": "instr/req",
            "extra": "requests=83404 minor_gcs=227 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 679.9,
            "unit": "words/req",
            "extra": "requests=83404 minor_gcs=227 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.29,
            "unit": "words/req",
            "extra": "requests=83404 minor_gcs=227 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37492,
            "unit": "instr/req",
            "extra": "requests=35136 minor_gcs=275 major_gcs=77"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1571.1,
            "unit": "words/req",
            "extra": "requests=35136 minor_gcs=275 major_gcs=77"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 136.85,
            "unit": "words/req",
            "extra": "requests=35136 minor_gcs=275 major_gcs=77"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24151,
            "unit": "instr/req",
            "extra": "requests=65098 minor_gcs=224 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 856.8,
            "unit": "words/req",
            "extra": "requests=65098 minor_gcs=224 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.84,
            "unit": "words/req",
            "extra": "requests=65098 minor_gcs=224 major_gcs=22"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 126751,
            "unit": "instr/req",
            "extra": "requests=12172 minor_gcs=365 major_gcs=48"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7347,
            "unit": "words/req",
            "extra": "requests=12172 minor_gcs=365 major_gcs=48"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 316.4,
            "unit": "words/req",
            "extra": "requests=12172 minor_gcs=365 major_gcs=48"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 345029,
            "unit": "instr/req",
            "extra": "requests=4109 minor_gcs=214 major_gcs=84"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7300.4,
            "unit": "words/req",
            "extra": "requests=4109 minor_gcs=214 major_gcs=84"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 389.27,
            "unit": "words/req",
            "extra": "requests=4109 minor_gcs=214 major_gcs=84"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15710,
            "unit": "instr/req",
            "extra": "requests=88800 minor_gcs=158 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 451.7,
            "unit": "words/req",
            "extra": "requests=88800 minor_gcs=158 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.64,
            "unit": "words/req",
            "extra": "requests=88800 minor_gcs=158 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55142,
            "unit": "instr/req",
            "extra": "requests=20610 minor_gcs=225 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2760.1,
            "unit": "words/req",
            "extra": "requests=20610 minor_gcs=225 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 52.49,
            "unit": "words/req",
            "extra": "requests=20610 minor_gcs=225 major_gcs=16"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24599,
            "unit": "instr/req",
            "extra": "requests=67552 minor_gcs=167 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 628.7,
            "unit": "words/req",
            "extra": "requests=67552 minor_gcs=167 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 11.94,
            "unit": "words/req",
            "extra": "requests=67552 minor_gcs=167 major_gcs=9"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 101304,
            "unit": "instr/req",
            "extra": "requests=14464 minor_gcs=182 major_gcs=19"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3127.5,
            "unit": "words/req",
            "extra": "requests=14464 minor_gcs=182 major_gcs=19"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 119.48,
            "unit": "words/req",
            "extra": "requests=14464 minor_gcs=182 major_gcs=19"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338806,
            "unit": "instr/req",
            "extra": "requests=4371 minor_gcs=162 major_gcs=81"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3006.4,
            "unit": "words/req",
            "extra": "requests=4371 minor_gcs=162 major_gcs=81"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.21,
            "unit": "words/req",
            "extra": "requests=4371 minor_gcs=162 major_gcs=81"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23062,
            "unit": "instr/req",
            "extra": "requests=52316 minor_gcs=147 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 706.9,
            "unit": "words/req",
            "extra": "requests=52316 minor_gcs=147 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.19,
            "unit": "words/req",
            "extra": "requests=52316 minor_gcs=147 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46718,
            "unit": "instr/req",
            "extra": "requests=28072 minor_gcs=273 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2482.4,
            "unit": "words/req",
            "extra": "requests=28072 minor_gcs=273 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.25,
            "unit": "words/req",
            "extra": "requests=28072 minor_gcs=273 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32001,
            "unit": "instr/req",
            "extra": "requests=43400 minor_gcs=152 major_gcs=12"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 883.7,
            "unit": "words/req",
            "extra": "requests=43400 minor_gcs=152 major_gcs=12"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 23.97,
            "unit": "words/req",
            "extra": "requests=43400 minor_gcs=152 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69405,
            "unit": "instr/req",
            "extra": "requests=18691 minor_gcs=120 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1618.3,
            "unit": "words/req",
            "extra": "requests=18691 minor_gcs=120 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.36,
            "unit": "words/req",
            "extra": "requests=18691 minor_gcs=120 major_gcs=10"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300682,
            "unit": "instr/req",
            "extra": "requests=4740 minor_gcs=181 major_gcs=91"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1585.5,
            "unit": "words/req",
            "extra": "requests=4740 minor_gcs=181 major_gcs=91"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 123.7,
            "unit": "words/req",
            "extra": "requests=4740 minor_gcs=181 major_gcs=91"
          }
        ]
      },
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
          "id": "3b2de4a48630b2e3d1d921853037b6d97567b75d",
          "message": "Merge pull request #43 from davesnx/t-ci-flakes\n\nRuntime tests: no real-clock margins under 0.3 s; stack test in 0.05 s; TLS idle tests wait for the bytes",
          "timestamp": "2026-12-01T15:38:40+01:00",
          "tree_id": "5e262d7e0da4f6c7f99d6030a6c3711521b14589",
          "url": "https://github.com/davesnx/ache/commit/3b2de4a48630b2e3d1d921853037b6d97567b75d"
        },
        "date": 1796136360129,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15206,
            "unit": "instr/req",
            "extra": "requests=112115 minor_gcs=305 major_gcs=30"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 679.9,
            "unit": "words/req",
            "extra": "requests=112115 minor_gcs=305 major_gcs=30"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.3,
            "unit": "words/req",
            "extra": "requests=112115 minor_gcs=305 major_gcs=30"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37702,
            "unit": "instr/req",
            "extra": "requests=43264 minor_gcs=340 major_gcs=95"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1571,
            "unit": "words/req",
            "extra": "requests=43264 minor_gcs=340 major_gcs=95"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 137.73,
            "unit": "words/req",
            "extra": "requests=43264 minor_gcs=340 major_gcs=95"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24133,
            "unit": "instr/req",
            "extra": "requests=84905 minor_gcs=291 major_gcs=28"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 857,
            "unit": "words/req",
            "extra": "requests=84905 minor_gcs=291 major_gcs=28"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.66,
            "unit": "words/req",
            "extra": "requests=84905 minor_gcs=291 major_gcs=28"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 127110,
            "unit": "instr/req",
            "extra": "requests=14636 minor_gcs=441 major_gcs=59"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7364.6,
            "unit": "words/req",
            "extra": "requests=14636 minor_gcs=441 major_gcs=59"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 317.25,
            "unit": "words/req",
            "extra": "requests=14636 minor_gcs=441 major_gcs=59"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 342796,
            "unit": "instr/req",
            "extra": "requests=4748 minor_gcs=231 major_gcs=96"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7294.4,
            "unit": "words/req",
            "extra": "requests=4748 minor_gcs=231 major_gcs=96"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 372.91,
            "unit": "words/req",
            "extra": "requests=4748 minor_gcs=231 major_gcs=96"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15729,
            "unit": "instr/req",
            "extra": "requests=105829 minor_gcs=188 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 451.7,
            "unit": "words/req",
            "extra": "requests=105829 minor_gcs=188 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.69,
            "unit": "words/req",
            "extra": "requests=105829 minor_gcs=188 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55145,
            "unit": "instr/req",
            "extra": "requests=25528 minor_gcs=279 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2760.1,
            "unit": "words/req",
            "extra": "requests=25528 minor_gcs=279 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 53.05,
            "unit": "words/req",
            "extra": "requests=25528 minor_gcs=279 major_gcs=19"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24619,
            "unit": "instr/req",
            "extra": "requests=88396 minor_gcs=218 major_gcs=12"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 628.7,
            "unit": "words/req",
            "extra": "requests=88396 minor_gcs=218 major_gcs=12"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 11.9,
            "unit": "words/req",
            "extra": "requests=88396 minor_gcs=218 major_gcs=12"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 101379,
            "unit": "instr/req",
            "extra": "requests=17442 minor_gcs=220 major_gcs=24"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3128.1,
            "unit": "words/req",
            "extra": "requests=17442 minor_gcs=220 major_gcs=24"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 119.68,
            "unit": "words/req",
            "extra": "requests=17442 minor_gcs=220 major_gcs=24"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338866,
            "unit": "instr/req",
            "extra": "requests=5224 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3006.9,
            "unit": "words/req",
            "extra": "requests=5224 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.34,
            "unit": "words/req",
            "extra": "requests=5224 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23026,
            "unit": "instr/req",
            "extra": "requests=69508 minor_gcs=195 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 706.8,
            "unit": "words/req",
            "extra": "requests=69508 minor_gcs=195 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.09,
            "unit": "words/req",
            "extra": "requests=69508 minor_gcs=195 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46693,
            "unit": "instr/req",
            "extra": "requests=35659 minor_gcs=347 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2482.5,
            "unit": "words/req",
            "extra": "requests=35659 minor_gcs=347 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.32,
            "unit": "words/req",
            "extra": "requests=35659 minor_gcs=347 major_gcs=19"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32032,
            "unit": "instr/req",
            "extra": "requests=56448 minor_gcs=198 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 883.9,
            "unit": "words/req",
            "extra": "requests=56448 minor_gcs=198 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24,
            "unit": "words/req",
            "extra": "requests=56448 minor_gcs=198 major_gcs=16"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69180,
            "unit": "instr/req",
            "extra": "requests=24558 minor_gcs=157 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1617.5,
            "unit": "words/req",
            "extra": "requests=24558 minor_gcs=157 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 42.71,
            "unit": "words/req",
            "extra": "requests=24558 minor_gcs=157 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300021,
            "unit": "instr/req",
            "extra": "requests=5724 minor_gcs=216 major_gcs=108"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1582.6,
            "unit": "words/req",
            "extra": "requests=5724 minor_gcs=216 major_gcs=108"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 122.6,
            "unit": "words/req",
            "extra": "requests=5724 minor_gcs=216 major_gcs=108"
          }
        ]
      },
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
          "id": "9dbf5d2d395673205ffdda6c9f71c4c25fcf4a24",
          "message": "Merge pull request #44 from davesnx/t-on-listen-all-domains\n\nCall on_listen after every domain listens (eio, miou)",
          "timestamp": "2026-12-01T15:58:55+01:00",
          "tree_id": "1881b2325917d6b58c85db2eddc5446f18d91443",
          "url": "https://github.com/davesnx/ache/commit/9dbf5d2d395673205ffdda6c9f71c4c25fcf4a24"
        },
        "date": 1796137604247,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15211,
            "unit": "instr/req",
            "extra": "requests=81920 minor_gcs=223 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 680,
            "unit": "words/req",
            "extra": "requests=81920 minor_gcs=223 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.31,
            "unit": "words/req",
            "extra": "requests=81920 minor_gcs=223 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37766,
            "unit": "instr/req",
            "extra": "requests=34962 minor_gcs=276 major_gcs=78"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1571.4,
            "unit": "words/req",
            "extra": "requests=34962 minor_gcs=276 major_gcs=78"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 138.21,
            "unit": "words/req",
            "extra": "requests=34962 minor_gcs=276 major_gcs=78"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24144,
            "unit": "instr/req",
            "extra": "requests=63191 minor_gcs=217 major_gcs=21"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 857,
            "unit": "words/req",
            "extra": "requests=63191 minor_gcs=217 major_gcs=21"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.75,
            "unit": "words/req",
            "extra": "requests=63191 minor_gcs=217 major_gcs=21"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 127271,
            "unit": "instr/req",
            "extra": "requests=11710 minor_gcs=353 major_gcs=47"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7365.9,
            "unit": "words/req",
            "extra": "requests=11710 minor_gcs=353 major_gcs=47"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 318.3,
            "unit": "words/req",
            "extra": "requests=11710 minor_gcs=353 major_gcs=47"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 342679,
            "unit": "instr/req",
            "extra": "requests=4068 minor_gcs=200 major_gcs=83"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7253.8,
            "unit": "words/req",
            "extra": "requests=4068 minor_gcs=200 major_gcs=83"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 378.18,
            "unit": "words/req",
            "extra": "requests=4068 minor_gcs=200 major_gcs=83"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15694,
            "unit": "instr/req",
            "extra": "requests=87520 minor_gcs=155 major_gcs=8"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 451.7,
            "unit": "words/req",
            "extra": "requests=87520 minor_gcs=155 major_gcs=8"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.62,
            "unit": "words/req",
            "extra": "requests=87520 minor_gcs=155 major_gcs=8"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55305,
            "unit": "instr/req",
            "extra": "requests=20058 minor_gcs=220 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2760.2,
            "unit": "words/req",
            "extra": "requests=20058 minor_gcs=220 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 54.74,
            "unit": "words/req",
            "extra": "requests=20058 minor_gcs=220 major_gcs=16"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24650,
            "unit": "instr/req",
            "extra": "requests=65024 minor_gcs=161 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 628.7,
            "unit": "words/req",
            "extra": "requests=65024 minor_gcs=161 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.22,
            "unit": "words/req",
            "extra": "requests=65024 minor_gcs=161 major_gcs=9"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 101366,
            "unit": "instr/req",
            "extra": "requests=13918 minor_gcs=175 major_gcs=19"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3127.3,
            "unit": "words/req",
            "extra": "requests=13918 minor_gcs=175 major_gcs=19"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 118.78,
            "unit": "words/req",
            "extra": "requests=13918 minor_gcs=175 major_gcs=19"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338501,
            "unit": "instr/req",
            "extra": "requests=4276 minor_gcs=158 major_gcs=79"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3006.5,
            "unit": "words/req",
            "extra": "requests=4276 minor_gcs=158 major_gcs=79"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 127.94,
            "unit": "words/req",
            "extra": "requests=4276 minor_gcs=158 major_gcs=79"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23018,
            "unit": "instr/req",
            "extra": "requests=50523 minor_gcs=142 major_gcs=11"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 706.8,
            "unit": "words/req",
            "extra": "requests=50523 minor_gcs=142 major_gcs=11"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.17,
            "unit": "words/req",
            "extra": "requests=50523 minor_gcs=142 major_gcs=11"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46698,
            "unit": "instr/req",
            "extra": "requests=28038 minor_gcs=273 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2482.5,
            "unit": "words/req",
            "extra": "requests=28038 minor_gcs=273 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.35,
            "unit": "words/req",
            "extra": "requests=28038 minor_gcs=273 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32068,
            "unit": "instr/req",
            "extra": "requests=41810 minor_gcs=147 major_gcs=12"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 884,
            "unit": "words/req",
            "extra": "requests=41810 minor_gcs=147 major_gcs=12"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.15,
            "unit": "words/req",
            "extra": "requests=41810 minor_gcs=147 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69533,
            "unit": "instr/req",
            "extra": "requests=18119 minor_gcs=117 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1619,
            "unit": "words/req",
            "extra": "requests=18119 minor_gcs=117 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.98,
            "unit": "words/req",
            "extra": "requests=18119 minor_gcs=117 major_gcs=10"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300740,
            "unit": "instr/req",
            "extra": "requests=4687 minor_gcs=180 major_gcs=90"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1585.7,
            "unit": "words/req",
            "extra": "requests=4687 minor_gcs=180 major_gcs=90"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 124.43,
            "unit": "words/req",
            "extra": "requests=4687 minor_gcs=180 major_gcs=90"
          }
        ]
      },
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
          "id": "501093163780af4b4b700776787aedc6a80276b3",
          "message": "Merge pull request #46 from davesnx/t-followups-small\n\nFollow-ups: buffer pool limit in 0026, manual-clock timeout tests, cost.sh shows why a server died",
          "timestamp": "2026-12-01T16:33:46+01:00",
          "tree_id": "04e85231d7e25d7a14558b15c6add32f07cb3363",
          "url": "https://github.com/davesnx/ache/commit/501093163780af4b4b700776787aedc6a80276b3"
        },
        "date": 1796139773169,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15185,
            "unit": "instr/req",
            "extra": "requests=153911 minor_gcs=419 major_gcs=40"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 679.9,
            "unit": "words/req",
            "extra": "requests=153911 minor_gcs=419 major_gcs=40"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.3,
            "unit": "words/req",
            "extra": "requests=153911 minor_gcs=419 major_gcs=40"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37646,
            "unit": "instr/req",
            "extra": "requests=62311 minor_gcs=488 major_gcs=137"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1569.7,
            "unit": "words/req",
            "extra": "requests=62311 minor_gcs=488 major_gcs=137"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 136.73,
            "unit": "words/req",
            "extra": "requests=62311 minor_gcs=488 major_gcs=137"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24145,
            "unit": "instr/req",
            "extra": "requests=112755 minor_gcs=388 major_gcs=38"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 856.9,
            "unit": "words/req",
            "extra": "requests=112755 minor_gcs=388 major_gcs=38"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.77,
            "unit": "words/req",
            "extra": "requests=112755 minor_gcs=388 major_gcs=38"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 128301,
            "unit": "instr/req",
            "extra": "requests=21949 minor_gcs=663 major_gcs=89"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7384.3,
            "unit": "words/req",
            "extra": "requests=21949 minor_gcs=663 major_gcs=89"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 322.32,
            "unit": "words/req",
            "extra": "requests=21949 minor_gcs=663 major_gcs=89"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 346597,
            "unit": "instr/req",
            "extra": "requests=7329 minor_gcs=381 major_gcs=150"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7340.3,
            "unit": "words/req",
            "extra": "requests=7329 minor_gcs=381 major_gcs=150"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 401.89,
            "unit": "words/req",
            "extra": "requests=7329 minor_gcs=381 major_gcs=150"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15704,
            "unit": "instr/req",
            "extra": "requests=150658 minor_gcs=267 major_gcs=15"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 451.7,
            "unit": "words/req",
            "extra": "requests=150658 minor_gcs=267 major_gcs=15"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.63,
            "unit": "words/req",
            "extra": "requests=150658 minor_gcs=267 major_gcs=15"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55135,
            "unit": "instr/req",
            "extra": "requests=36657 minor_gcs=400 major_gcs=28"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2760.1,
            "unit": "words/req",
            "extra": "requests=36657 minor_gcs=400 major_gcs=28"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 52.32,
            "unit": "words/req",
            "extra": "requests=36657 minor_gcs=400 major_gcs=28"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24626,
            "unit": "instr/req",
            "extra": "requests=113908 minor_gcs=281 major_gcs=16"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 628.7,
            "unit": "words/req",
            "extra": "requests=113908 minor_gcs=281 major_gcs=16"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 11.89,
            "unit": "words/req",
            "extra": "requests=113908 minor_gcs=281 major_gcs=16"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 101424,
            "unit": "instr/req",
            "extra": "requests=26483 minor_gcs=334 major_gcs=36"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3127.6,
            "unit": "words/req",
            "extra": "requests=26483 minor_gcs=334 major_gcs=36"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 119.68,
            "unit": "words/req",
            "extra": "requests=26483 minor_gcs=334 major_gcs=36"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338608,
            "unit": "instr/req",
            "extra": "requests=7355 minor_gcs=272 major_gcs=136"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3006,
            "unit": "words/req",
            "extra": "requests=7355 minor_gcs=272 major_gcs=136"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.09,
            "unit": "words/req",
            "extra": "requests=7355 minor_gcs=272 major_gcs=136"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23075,
            "unit": "instr/req",
            "extra": "requests=95163 minor_gcs=268 major_gcs=22"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 707.6,
            "unit": "words/req",
            "extra": "requests=95163 minor_gcs=268 major_gcs=22"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.37,
            "unit": "words/req",
            "extra": "requests=95163 minor_gcs=268 major_gcs=22"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46684,
            "unit": "instr/req",
            "extra": "requests=54303 minor_gcs=529 major_gcs=29"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2482.5,
            "unit": "words/req",
            "extra": "requests=54303 minor_gcs=529 major_gcs=29"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.33,
            "unit": "words/req",
            "extra": "requests=54303 minor_gcs=529 major_gcs=29"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32170,
            "unit": "instr/req",
            "extra": "requests=78926 minor_gcs=278 major_gcs=23"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 886.3,
            "unit": "words/req",
            "extra": "requests=78926 minor_gcs=278 major_gcs=23"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.86,
            "unit": "words/req",
            "extra": "requests=78926 minor_gcs=278 major_gcs=23"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 70073,
            "unit": "instr/req",
            "extra": "requests=33812 minor_gcs=220 major_gcs=19"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1632.7,
            "unit": "words/req",
            "extra": "requests=33812 minor_gcs=220 major_gcs=19"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 47.8,
            "unit": "words/req",
            "extra": "requests=33812 minor_gcs=220 major_gcs=19"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 299377,
            "unit": "instr/req",
            "extra": "requests=8307 minor_gcs=308 major_gcs=154"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1578.4,
            "unit": "words/req",
            "extra": "requests=8307 minor_gcs=308 major_gcs=154"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 119.68,
            "unit": "words/req",
            "extra": "requests=8307 minor_gcs=308 major_gcs=154"
          }
        ]
      },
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
          "id": "85e5095629d12b581de46f93c53e36fc91ab3b9a",
          "message": "Merge pull request #47 from davesnx/t-followups-experiments\n\nache-miou: client writes in its main task; an aborted connection leaves the timers first",
          "timestamp": "2026-12-01T16:34:07+01:00",
          "tree_id": "66c503d381cbc8e423da2edab7768add84999cdc",
          "url": "https://github.com/davesnx/ache/commit/85e5095629d12b581de46f93c53e36fc91ab3b9a"
        },
        "date": 1796139758917,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15198,
            "unit": "instr/req",
            "extra": "requests=85410 minor_gcs=232 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 680,
            "unit": "words/req",
            "extra": "requests=85410 minor_gcs=232 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.26,
            "unit": "words/req",
            "extra": "requests=85410 minor_gcs=232 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37602,
            "unit": "instr/req",
            "extra": "requests=35104 minor_gcs=272 major_gcs=78"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1572.1,
            "unit": "words/req",
            "extra": "requests=35104 minor_gcs=272 major_gcs=78"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 137.76,
            "unit": "words/req",
            "extra": "requests=35104 minor_gcs=272 major_gcs=78"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24157,
            "unit": "instr/req",
            "extra": "requests=65129 minor_gcs=224 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 856.9,
            "unit": "words/req",
            "extra": "requests=65129 minor_gcs=224 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.76,
            "unit": "words/req",
            "extra": "requests=65129 minor_gcs=224 major_gcs=22"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 126933,
            "unit": "instr/req",
            "extra": "requests=12755 minor_gcs=383 major_gcs=51"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7352.2,
            "unit": "words/req",
            "extra": "requests=12755 minor_gcs=383 major_gcs=51"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 316.32,
            "unit": "words/req",
            "extra": "requests=12755 minor_gcs=383 major_gcs=51"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 346217,
            "unit": "instr/req",
            "extra": "requests=4166 minor_gcs=219 major_gcs=86"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7301.4,
            "unit": "words/req",
            "extra": "requests=4166 minor_gcs=219 major_gcs=86"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 399.96,
            "unit": "words/req",
            "extra": "requests=4166 minor_gcs=219 major_gcs=86"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15700,
            "unit": "instr/req",
            "extra": "requests=90509 minor_gcs=160 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 451.7,
            "unit": "words/req",
            "extra": "requests=90509 minor_gcs=160 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.62,
            "unit": "words/req",
            "extra": "requests=90509 minor_gcs=160 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55250,
            "unit": "instr/req",
            "extra": "requests=20558 minor_gcs=224 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2760.3,
            "unit": "words/req",
            "extra": "requests=20558 minor_gcs=224 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 53.53,
            "unit": "words/req",
            "extra": "requests=20558 minor_gcs=224 major_gcs=16"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24611,
            "unit": "instr/req",
            "extra": "requests=68928 minor_gcs=170 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 628.7,
            "unit": "words/req",
            "extra": "requests=68928 minor_gcs=170 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 11.89,
            "unit": "words/req",
            "extra": "requests=68928 minor_gcs=170 major_gcs=9"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 101336,
            "unit": "instr/req",
            "extra": "requests=14384 minor_gcs=181 major_gcs=20"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3127.8,
            "unit": "words/req",
            "extra": "requests=14384 minor_gcs=181 major_gcs=20"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 119.32,
            "unit": "words/req",
            "extra": "requests=14384 minor_gcs=181 major_gcs=20"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 339145,
            "unit": "instr/req",
            "extra": "requests=4401 minor_gcs=164 major_gcs=82"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3005.1,
            "unit": "words/req",
            "extra": "requests=4401 minor_gcs=164 major_gcs=82"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.99,
            "unit": "words/req",
            "extra": "requests=4401 minor_gcs=164 major_gcs=82"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23031,
            "unit": "instr/req",
            "extra": "requests=53223 minor_gcs=150 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 706.8,
            "unit": "words/req",
            "extra": "requests=53223 minor_gcs=150 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.21,
            "unit": "words/req",
            "extra": "requests=53223 minor_gcs=150 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46693,
            "unit": "instr/req",
            "extra": "requests=28050 minor_gcs=273 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2482.5,
            "unit": "words/req",
            "extra": "requests=28050 minor_gcs=273 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.2,
            "unit": "words/req",
            "extra": "requests=28050 minor_gcs=273 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 31984,
            "unit": "instr/req",
            "extra": "requests=43904 minor_gcs=154 major_gcs=12"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 883.8,
            "unit": "words/req",
            "extra": "requests=43904 minor_gcs=154 major_gcs=12"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 23.97,
            "unit": "words/req",
            "extra": "requests=43904 minor_gcs=154 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69327,
            "unit": "instr/req",
            "extra": "requests=18867 minor_gcs=122 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1618.9,
            "unit": "words/req",
            "extra": "requests=18867 minor_gcs=122 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.94,
            "unit": "words/req",
            "extra": "requests=18867 minor_gcs=122 major_gcs=10"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300684,
            "unit": "instr/req",
            "extra": "requests=4822 minor_gcs=184 major_gcs=92"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1584.6,
            "unit": "words/req",
            "extra": "requests=4822 minor_gcs=184 major_gcs=92"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 123.76,
            "unit": "words/req",
            "extra": "requests=4822 minor_gcs=184 major_gcs=92"
          }
        ]
      },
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
          "id": "298a859dff2d1fd1abfa5615c4f6a3fb544cbecd",
          "message": "Merge pull request #45 from davesnx/t-tls-cancelled-wait\n\nache-eio-tls server: a write cancelled while it waits behind another …",
          "timestamp": "2026-12-01T17:36:42+01:00",
          "tree_id": "026abd6496dd73ab3da4a031d3e25c84778c640f",
          "url": "https://github.com/davesnx/ache/commit/298a859dff2d1fd1abfa5615c4f6a3fb544cbecd"
        },
        "date": 1796143470836,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15181,
            "unit": "instr/req",
            "extra": "requests=83142 minor_gcs=226 major_gcs=21"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 679.9,
            "unit": "words/req",
            "extra": "requests=83142 minor_gcs=226 major_gcs=21"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.27,
            "unit": "words/req",
            "extra": "requests=83142 minor_gcs=226 major_gcs=21"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 38063,
            "unit": "instr/req",
            "extra": "requests=34764 minor_gcs=273 major_gcs=78"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1575.1,
            "unit": "words/req",
            "extra": "requests=34764 minor_gcs=273 major_gcs=78"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 140.62,
            "unit": "words/req",
            "extra": "requests=34764 minor_gcs=273 major_gcs=78"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24174,
            "unit": "instr/req",
            "extra": "requests=64395 minor_gcs=221 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 857,
            "unit": "words/req",
            "extra": "requests=64395 minor_gcs=221 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.66,
            "unit": "words/req",
            "extra": "requests=64395 minor_gcs=221 major_gcs=22"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 126643,
            "unit": "instr/req",
            "extra": "requests=12750 minor_gcs=382 major_gcs=50"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7346.7,
            "unit": "words/req",
            "extra": "requests=12750 minor_gcs=382 major_gcs=50"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 315.67,
            "unit": "words/req",
            "extra": "requests=12750 minor_gcs=382 major_gcs=50"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 336995,
            "unit": "instr/req",
            "extra": "requests=4011 minor_gcs=182 major_gcs=81"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7166.7,
            "unit": "words/req",
            "extra": "requests=4011 minor_gcs=182 major_gcs=81"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 334.75,
            "unit": "words/req",
            "extra": "requests=4011 minor_gcs=182 major_gcs=81"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15710,
            "unit": "instr/req",
            "extra": "requests=87328 minor_gcs=155 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 451.7,
            "unit": "words/req",
            "extra": "requests=87328 minor_gcs=155 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.69,
            "unit": "words/req",
            "extra": "requests=87328 minor_gcs=155 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55281,
            "unit": "instr/req",
            "extra": "requests=20413 minor_gcs=223 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2760,
            "unit": "words/req",
            "extra": "requests=20413 minor_gcs=223 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 54.16,
            "unit": "words/req",
            "extra": "requests=20413 minor_gcs=223 major_gcs=16"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24674,
            "unit": "instr/req",
            "extra": "requests=63154 minor_gcs=156 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 628.8,
            "unit": "words/req",
            "extra": "requests=63154 minor_gcs=156 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.21,
            "unit": "words/req",
            "extra": "requests=63154 minor_gcs=156 major_gcs=9"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 101285,
            "unit": "instr/req",
            "extra": "requests=13810 minor_gcs=174 major_gcs=19"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3126.7,
            "unit": "words/req",
            "extra": "requests=13810 minor_gcs=174 major_gcs=19"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 119.13,
            "unit": "words/req",
            "extra": "requests=13810 minor_gcs=174 major_gcs=19"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338729,
            "unit": "instr/req",
            "extra": "requests=4095 minor_gcs=152 major_gcs=76"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3005.9,
            "unit": "words/req",
            "extra": "requests=4095 minor_gcs=152 major_gcs=76"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.04,
            "unit": "words/req",
            "extra": "requests=4095 minor_gcs=152 major_gcs=76"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23286,
            "unit": "instr/req",
            "extra": "requests=51008 minor_gcs=144 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 712,
            "unit": "words/req",
            "extra": "requests=51008 minor_gcs=144 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 20.71,
            "unit": "words/req",
            "extra": "requests=51008 minor_gcs=144 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46686,
            "unit": "instr/req",
            "extra": "requests=28168 minor_gcs=274 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2482.4,
            "unit": "words/req",
            "extra": "requests=28168 minor_gcs=274 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.29,
            "unit": "words/req",
            "extra": "requests=28168 minor_gcs=274 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32070,
            "unit": "instr/req",
            "extra": "requests=44448 minor_gcs=156 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 884.1,
            "unit": "words/req",
            "extra": "requests=44448 minor_gcs=156 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.21,
            "unit": "words/req",
            "extra": "requests=44448 minor_gcs=156 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69348,
            "unit": "instr/req",
            "extra": "requests=18521 minor_gcs=119 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1617.3,
            "unit": "words/req",
            "extra": "requests=18521 minor_gcs=119 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43,
            "unit": "words/req",
            "extra": "requests=18521 minor_gcs=119 major_gcs=10"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 301045,
            "unit": "instr/req",
            "extra": "requests=4380 minor_gcs=169 major_gcs=85"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1587,
            "unit": "words/req",
            "extra": "requests=4380 minor_gcs=169 major_gcs=85"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 125.03,
            "unit": "words/req",
            "extra": "requests=4380 minor_gcs=169 major_gcs=85"
          }
        ]
      },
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
          "id": "032681e889cb23983aa832fb4c037e1a49e7d2ed",
          "message": "Merge pull request #48 from davesnx/t-lwt-clock-tests\n\nache-lwt-tls takes ?clock; Lwt timer tests prove the clock is used",
          "timestamp": "2026-12-01T18:33:34+01:00",
          "tree_id": "9b5b906260b915d5be957bc0a1183dac49871b88",
          "url": "https://github.com/davesnx/ache/commit/032681e889cb23983aa832fb4c037e1a49e7d2ed"
        },
        "date": 1796146952616,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15191,
            "unit": "instr/req",
            "extra": "requests=111082 minor_gcs=303 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 679.9,
            "unit": "words/req",
            "extra": "requests=111082 minor_gcs=303 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.32,
            "unit": "words/req",
            "extra": "requests=111082 minor_gcs=303 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37821,
            "unit": "instr/req",
            "extra": "requests=43781 minor_gcs=343 major_gcs=97"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1572.7,
            "unit": "words/req",
            "extra": "requests=43781 minor_gcs=343 major_gcs=97"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 139.06,
            "unit": "words/req",
            "extra": "requests=43781 minor_gcs=343 major_gcs=97"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24139,
            "unit": "instr/req",
            "extra": "requests=86456 minor_gcs=297 major_gcs=29"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 856.7,
            "unit": "words/req",
            "extra": "requests=86456 minor_gcs=297 major_gcs=29"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.73,
            "unit": "words/req",
            "extra": "requests=86456 minor_gcs=297 major_gcs=29"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 126979,
            "unit": "instr/req",
            "extra": "requests=15186 minor_gcs=456 major_gcs=61"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7353.9,
            "unit": "words/req",
            "extra": "requests=15186 minor_gcs=456 major_gcs=61"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 316.45,
            "unit": "words/req",
            "extra": "requests=15186 minor_gcs=456 major_gcs=61"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 342877,
            "unit": "instr/req",
            "extra": "requests=5090 minor_gcs=247 major_gcs=103"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7272.9,
            "unit": "words/req",
            "extra": "requests=5090 minor_gcs=247 major_gcs=103"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 376.7,
            "unit": "words/req",
            "extra": "requests=5090 minor_gcs=247 major_gcs=103"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15719,
            "unit": "instr/req",
            "extra": "requests=106409 minor_gcs=189 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 451.7,
            "unit": "words/req",
            "extra": "requests=106409 minor_gcs=189 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.66,
            "unit": "words/req",
            "extra": "requests=106409 minor_gcs=189 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55129,
            "unit": "instr/req",
            "extra": "requests=25097 minor_gcs=274 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2760.1,
            "unit": "words/req",
            "extra": "requests=25097 minor_gcs=274 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 52.44,
            "unit": "words/req",
            "extra": "requests=25097 minor_gcs=274 major_gcs=19"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24658,
            "unit": "instr/req",
            "extra": "requests=89105 minor_gcs=220 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 628.7,
            "unit": "words/req",
            "extra": "requests=89105 minor_gcs=220 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.03,
            "unit": "words/req",
            "extra": "requests=89105 minor_gcs=220 major_gcs=13"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 101443,
            "unit": "instr/req",
            "extra": "requests=17895 minor_gcs=225 major_gcs=25"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3126.3,
            "unit": "words/req",
            "extra": "requests=17895 minor_gcs=225 major_gcs=25"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 119.5,
            "unit": "words/req",
            "extra": "requests=17895 minor_gcs=225 major_gcs=25"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338794,
            "unit": "instr/req",
            "extra": "requests=5238 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3007,
            "unit": "words/req",
            "extra": "requests=5238 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.54,
            "unit": "words/req",
            "extra": "requests=5238 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23012,
            "unit": "instr/req",
            "extra": "requests=67841 minor_gcs=190 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 706.8,
            "unit": "words/req",
            "extra": "requests=67841 minor_gcs=190 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.06,
            "unit": "words/req",
            "extra": "requests=67841 minor_gcs=190 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46668,
            "unit": "instr/req",
            "extra": "requests=35866 minor_gcs=349 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2482.5,
            "unit": "words/req",
            "extra": "requests=35866 minor_gcs=349 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.29,
            "unit": "words/req",
            "extra": "requests=35866 minor_gcs=349 major_gcs=19"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32022,
            "unit": "instr/req",
            "extra": "requests=56307 minor_gcs=198 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 884,
            "unit": "words/req",
            "extra": "requests=56307 minor_gcs=198 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.07,
            "unit": "words/req",
            "extra": "requests=56307 minor_gcs=198 major_gcs=16"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69269,
            "unit": "instr/req",
            "extra": "requests=23985 minor_gcs=154 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1618.9,
            "unit": "words/req",
            "extra": "requests=23985 minor_gcs=154 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.34,
            "unit": "words/req",
            "extra": "requests=23985 minor_gcs=154 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300097,
            "unit": "instr/req",
            "extra": "requests=5584 minor_gcs=211 major_gcs=105"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1582.7,
            "unit": "words/req",
            "extra": "requests=5584 minor_gcs=211 major_gcs=105"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 122.52,
            "unit": "words/req",
            "extra": "requests=5584 minor_gcs=211 major_gcs=105"
          }
        ]
      },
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
          "id": "027f90a2fbc1e95584b5ee7a4eea2bac35c6aaeb",
          "message": "Merge pull request #49 from davesnx/t-tls-keyupdate-write-timeout\n\nTLS servers: write_timeout bounds key update answers, alerts and close_notify",
          "timestamp": "2026-12-01T22:55:21+01:00",
          "tree_id": "31792a4ba0b9120a9e66b1555e099b227f5448a2",
          "url": "https://github.com/davesnx/ache/commit/027f90a2fbc1e95584b5ee7a4eea2bac35c6aaeb"
        },
        "date": 1796162609785,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15187,
            "unit": "instr/req",
            "extra": "requests=109773 minor_gcs=299 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 679.7,
            "unit": "words/req",
            "extra": "requests=109773 minor_gcs=299 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.28,
            "unit": "words/req",
            "extra": "requests=109773 minor_gcs=299 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37546,
            "unit": "instr/req",
            "extra": "requests=41704 minor_gcs=325 major_gcs=92"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1571.4,
            "unit": "words/req",
            "extra": "requests=41704 minor_gcs=325 major_gcs=92"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 136.1,
            "unit": "words/req",
            "extra": "requests=41704 minor_gcs=325 major_gcs=92"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24131,
            "unit": "instr/req",
            "extra": "requests=85146 minor_gcs=292 major_gcs=28"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 857,
            "unit": "words/req",
            "extra": "requests=85146 minor_gcs=292 major_gcs=28"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.71,
            "unit": "words/req",
            "extra": "requests=85146 minor_gcs=292 major_gcs=28"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 127005,
            "unit": "instr/req",
            "extra": "requests=14469 minor_gcs=434 major_gcs=58"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7349.7,
            "unit": "words/req",
            "extra": "requests=14469 minor_gcs=434 major_gcs=58"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 316.4,
            "unit": "words/req",
            "extra": "requests=14469 minor_gcs=434 major_gcs=58"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 345080,
            "unit": "instr/req",
            "extra": "requests=5000 minor_gcs=256 major_gcs=102"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7279.6,
            "unit": "words/req",
            "extra": "requests=5000 minor_gcs=256 major_gcs=102"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 400.06,
            "unit": "words/req",
            "extra": "requests=5000 minor_gcs=256 major_gcs=102"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15726,
            "unit": "instr/req",
            "extra": "requests=107083 minor_gcs=191 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 451.7,
            "unit": "words/req",
            "extra": "requests=107083 minor_gcs=191 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.72,
            "unit": "words/req",
            "extra": "requests=107083 minor_gcs=191 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55169,
            "unit": "instr/req",
            "extra": "requests=25034 minor_gcs=273 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2760.1,
            "unit": "words/req",
            "extra": "requests=25034 minor_gcs=273 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 53.44,
            "unit": "words/req",
            "extra": "requests=25034 minor_gcs=273 major_gcs=19"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24661,
            "unit": "instr/req",
            "extra": "requests=84282 minor_gcs=208 major_gcs=12"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 628.7,
            "unit": "words/req",
            "extra": "requests=84282 minor_gcs=208 major_gcs=12"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.24,
            "unit": "words/req",
            "extra": "requests=84282 minor_gcs=208 major_gcs=12"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 101587,
            "unit": "instr/req",
            "extra": "requests=17028 minor_gcs=215 major_gcs=23"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3127.9,
            "unit": "words/req",
            "extra": "requests=17028 minor_gcs=215 major_gcs=23"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 120.05,
            "unit": "words/req",
            "extra": "requests=17028 minor_gcs=215 major_gcs=23"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338455,
            "unit": "instr/req",
            "extra": "requests=5251 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3005.4,
            "unit": "words/req",
            "extra": "requests=5251 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 127.78,
            "unit": "words/req",
            "extra": "requests=5251 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23028,
            "unit": "instr/req",
            "extra": "requests=65353 minor_gcs=184 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 707,
            "unit": "words/req",
            "extra": "requests=65353 minor_gcs=184 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.22,
            "unit": "words/req",
            "extra": "requests=65353 minor_gcs=184 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46684,
            "unit": "instr/req",
            "extra": "requests=35455 minor_gcs=345 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2482.5,
            "unit": "words/req",
            "extra": "requests=35455 minor_gcs=345 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.23,
            "unit": "words/req",
            "extra": "requests=35455 minor_gcs=345 major_gcs=19"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 31981,
            "unit": "instr/req",
            "extra": "requests=55023 minor_gcs=193 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 883.8,
            "unit": "words/req",
            "extra": "requests=55023 minor_gcs=193 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 23.95,
            "unit": "words/req",
            "extra": "requests=55023 minor_gcs=193 major_gcs=15"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69439,
            "unit": "instr/req",
            "extra": "requests=24915 minor_gcs=161 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1620.1,
            "unit": "words/req",
            "extra": "requests=24915 minor_gcs=161 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 44.03,
            "unit": "words/req",
            "extra": "requests=24915 minor_gcs=161 major_gcs=13"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300378,
            "unit": "instr/req",
            "extra": "requests=5541 minor_gcs=210 major_gcs=105"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1582.8,
            "unit": "words/req",
            "extra": "requests=5541 minor_gcs=210 major_gcs=105"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 122.66,
            "unit": "words/req",
            "extra": "requests=5541 minor_gcs=210 major_gcs=105"
          }
        ]
      },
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
          "id": "37e603b97241f063ef14bb44da1f8f5c5547da06",
          "message": "Merge pull request #34 from davesnx/t-tls-session-miou\n\nTLS: ache-miou-tls and the ache-eio-tls client use the shared Tls_session",
          "timestamp": "2026-12-01T23:13:23+01:00",
          "tree_id": "305022408b116d2a979c46ea32abc86ed8582628",
          "url": "https://github.com/davesnx/ache/commit/37e603b97241f063ef14bb44da1f8f5c5547da06"
        },
        "date": 1796164133066,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 16039,
            "unit": "instr/req",
            "extra": "requests=123434 minor_gcs=348 major_gcs=38"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 698.7,
            "unit": "words/req",
            "extra": "requests=123434 minor_gcs=348 major_gcs=38"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 24,
            "unit": "words/req",
            "extra": "requests=123434 minor_gcs=348 major_gcs=38"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37513,
            "unit": "instr/req",
            "extra": "requests=55808 minor_gcs=439 major_gcs=122"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1565.4,
            "unit": "words/req",
            "extra": "requests=55808 minor_gcs=439 major_gcs=122"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 135.95,
            "unit": "words/req",
            "extra": "requests=55808 minor_gcs=439 major_gcs=122"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24835,
            "unit": "instr/req",
            "extra": "requests=93776 minor_gcs=329 major_gcs=35"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 871.5,
            "unit": "words/req",
            "extra": "requests=93776 minor_gcs=329 major_gcs=35"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 29.02,
            "unit": "words/req",
            "extra": "requests=93776 minor_gcs=329 major_gcs=35"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 128672,
            "unit": "instr/req",
            "extra": "requests=18520 minor_gcs=559 major_gcs=75"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7392,
            "unit": "words/req",
            "extra": "requests=18520 minor_gcs=559 major_gcs=75"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 323.97,
            "unit": "words/req",
            "extra": "requests=18520 minor_gcs=559 major_gcs=75"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 343576,
            "unit": "instr/req",
            "extra": "requests=6679 minor_gcs=336 major_gcs=136"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7336,
            "unit": "words/req",
            "extra": "requests=6679 minor_gcs=336 major_gcs=136"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 360.58,
            "unit": "words/req",
            "extra": "requests=6679 minor_gcs=336 major_gcs=136"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15662,
            "unit": "instr/req",
            "extra": "requests=136992 minor_gcs=243 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 451.7,
            "unit": "words/req",
            "extra": "requests=136992 minor_gcs=243 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.38,
            "unit": "words/req",
            "extra": "requests=136992 minor_gcs=243 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55113,
            "unit": "instr/req",
            "extra": "requests=25092 minor_gcs=274 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2760.1,
            "unit": "words/req",
            "extra": "requests=25092 minor_gcs=274 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 52.45,
            "unit": "words/req",
            "extra": "requests=25092 minor_gcs=274 major_gcs=19"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24592,
            "unit": "instr/req",
            "extra": "requests=101568 minor_gcs=250 major_gcs=14"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 628.7,
            "unit": "words/req",
            "extra": "requests=101568 minor_gcs=250 major_gcs=14"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 11.74,
            "unit": "words/req",
            "extra": "requests=101568 minor_gcs=250 major_gcs=14"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 101447,
            "unit": "instr/req",
            "extra": "requests=22692 minor_gcs=286 major_gcs=31"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3127.6,
            "unit": "words/req",
            "extra": "requests=22692 minor_gcs=286 major_gcs=31"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 119.75,
            "unit": "words/req",
            "extra": "requests=22692 minor_gcs=286 major_gcs=31"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338412,
            "unit": "instr/req",
            "extra": "requests=6734 minor_gcs=248 major_gcs=124"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3006.6,
            "unit": "words/req",
            "extra": "requests=6734 minor_gcs=248 major_gcs=124"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 127.46,
            "unit": "words/req",
            "extra": "requests=6734 minor_gcs=248 major_gcs=124"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23236,
            "unit": "instr/req",
            "extra": "requests=85596 minor_gcs=242 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 712.2,
            "unit": "words/req",
            "extra": "requests=85596 minor_gcs=242 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 20.21,
            "unit": "words/req",
            "extra": "requests=85596 minor_gcs=242 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46701,
            "unit": "instr/req",
            "extra": "requests=37199 minor_gcs=362 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2482.5,
            "unit": "words/req",
            "extra": "requests=37199 minor_gcs=362 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.29,
            "unit": "words/req",
            "extra": "requests=37199 minor_gcs=362 major_gcs=20"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32285,
            "unit": "instr/req",
            "extra": "requests=69398 minor_gcs=246 major_gcs=21"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 889.5,
            "unit": "words/req",
            "extra": "requests=69398 minor_gcs=246 major_gcs=21"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 25.44,
            "unit": "words/req",
            "extra": "requests=69398 minor_gcs=246 major_gcs=21"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69746,
            "unit": "instr/req",
            "extra": "requests=31226 minor_gcs=202 major_gcs=16"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1627.2,
            "unit": "words/req",
            "extra": "requests=31226 minor_gcs=202 major_gcs=16"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 46.04,
            "unit": "words/req",
            "extra": "requests=31226 minor_gcs=202 major_gcs=16"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 299807,
            "unit": "instr/req",
            "extra": "requests=7425 minor_gcs=276 major_gcs=138"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1579.5,
            "unit": "words/req",
            "extra": "requests=7425 minor_gcs=276 major_gcs=138"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 120.02,
            "unit": "words/req",
            "extra": "requests=7425 minor_gcs=276 major_gcs=138"
          }
        ]
      },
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
          "id": "4948159572917421548b0e4e8e896ab791f65f85",
          "message": "Merge pull request #50 from davesnx/t-clock-tests-2",
          "timestamp": "2026-12-01T23:15:34+01:00",
          "tree_id": "bfdbed6c826815a920d34032eff0639e5be56d77",
          "url": "https://github.com/davesnx/ache/commit/4948159572917421548b0e4e8e896ab791f65f85"
        },
        "date": 1796163786500,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15200,
            "unit": "instr/req",
            "extra": "requests=109702 minor_gcs=299 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 679.9,
            "unit": "words/req",
            "extra": "requests=109702 minor_gcs=299 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.35,
            "unit": "words/req",
            "extra": "requests=109702 minor_gcs=299 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37816,
            "unit": "instr/req",
            "extra": "requests=41607 minor_gcs=327 major_gcs=91"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1573,
            "unit": "words/req",
            "extra": "requests=41607 minor_gcs=327 major_gcs=91"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 138.33,
            "unit": "words/req",
            "extra": "requests=41607 minor_gcs=327 major_gcs=91"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24127,
            "unit": "instr/req",
            "extra": "requests=82837 minor_gcs=285 major_gcs=28"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 856.7,
            "unit": "words/req",
            "extra": "requests=82837 minor_gcs=285 major_gcs=28"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.69,
            "unit": "words/req",
            "extra": "requests=82837 minor_gcs=285 major_gcs=28"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 127028,
            "unit": "instr/req",
            "extra": "requests=14003 minor_gcs=421 major_gcs=56"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7356.8,
            "unit": "words/req",
            "extra": "requests=14003 minor_gcs=421 major_gcs=56"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 316.97,
            "unit": "words/req",
            "extra": "requests=14003 minor_gcs=421 major_gcs=56"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 341734,
            "unit": "instr/req",
            "extra": "requests=4979 minor_gcs=240 major_gcs=102"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7244.1,
            "unit": "words/req",
            "extra": "requests=4979 minor_gcs=240 major_gcs=102"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 368.93,
            "unit": "words/req",
            "extra": "requests=4979 minor_gcs=240 major_gcs=102"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15727,
            "unit": "instr/req",
            "extra": "requests=106511 minor_gcs=190 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 451.7,
            "unit": "words/req",
            "extra": "requests=106511 minor_gcs=190 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.7,
            "unit": "words/req",
            "extra": "requests=106511 minor_gcs=190 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55220,
            "unit": "instr/req",
            "extra": "requests=25006 minor_gcs=273 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2760.1,
            "unit": "words/req",
            "extra": "requests=25006 minor_gcs=273 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 53.46,
            "unit": "words/req",
            "extra": "requests=25006 minor_gcs=273 major_gcs=19"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24662,
            "unit": "instr/req",
            "extra": "requests=83488 minor_gcs=206 major_gcs=12"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 628.7,
            "unit": "words/req",
            "extra": "requests=83488 minor_gcs=206 major_gcs=12"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.17,
            "unit": "words/req",
            "extra": "requests=83488 minor_gcs=206 major_gcs=12"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 101591,
            "unit": "instr/req",
            "extra": "requests=17060 minor_gcs=216 major_gcs=24"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3127.5,
            "unit": "words/req",
            "extra": "requests=17060 minor_gcs=216 major_gcs=24"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 120.45,
            "unit": "words/req",
            "extra": "requests=17060 minor_gcs=216 major_gcs=24"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338861,
            "unit": "instr/req",
            "extra": "requests=5167 minor_gcs=192 major_gcs=96"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3005.3,
            "unit": "words/req",
            "extra": "requests=5167 minor_gcs=192 major_gcs=96"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.74,
            "unit": "words/req",
            "extra": "requests=5167 minor_gcs=192 major_gcs=96"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23011,
            "unit": "instr/req",
            "extra": "requests=66036 minor_gcs=186 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 706.9,
            "unit": "words/req",
            "extra": "requests=66036 minor_gcs=186 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.2,
            "unit": "words/req",
            "extra": "requests=66036 minor_gcs=186 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46708,
            "unit": "instr/req",
            "extra": "requests=35254 minor_gcs=343 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2482.5,
            "unit": "words/req",
            "extra": "requests=35254 minor_gcs=343 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.33,
            "unit": "words/req",
            "extra": "requests=35254 minor_gcs=343 major_gcs=19"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32027,
            "unit": "instr/req",
            "extra": "requests=54936 minor_gcs=194 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 883.8,
            "unit": "words/req",
            "extra": "requests=54936 minor_gcs=194 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.15,
            "unit": "words/req",
            "extra": "requests=54936 minor_gcs=194 major_gcs=16"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69246,
            "unit": "instr/req",
            "extra": "requests=23894 minor_gcs=153 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1618.7,
            "unit": "words/req",
            "extra": "requests=23894 minor_gcs=153 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.19,
            "unit": "words/req",
            "extra": "requests=23894 minor_gcs=153 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300380,
            "unit": "instr/req",
            "extra": "requests=5683 minor_gcs=215 major_gcs=107"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1582.7,
            "unit": "words/req",
            "extra": "requests=5683 minor_gcs=215 major_gcs=107"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 123.09,
            "unit": "words/req",
            "extra": "requests=5683 minor_gcs=215 major_gcs=107"
          }
        ]
      },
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
          "id": "8b756d0bff39dffb660a3fc63a69f17855d5c5e6",
          "message": "Merge pull request #54 from davesnx/t-drain-limit-tests\n\nAdapter tests prove the 256 KiB unread-body drain limit",
          "timestamp": "2026-12-02T00:09:26+01:00",
          "tree_id": "ef040401ce96f173a29ec4e1ffa5b50eec8e8975",
          "url": "https://github.com/davesnx/ache/commit/8b756d0bff39dffb660a3fc63a69f17855d5c5e6"
        },
        "date": 1796167013905,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15193,
            "unit": "instr/req",
            "extra": "requests=109111 minor_gcs=297 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 679.8,
            "unit": "words/req",
            "extra": "requests=109111 minor_gcs=297 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.28,
            "unit": "words/req",
            "extra": "requests=109111 minor_gcs=297 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37712,
            "unit": "instr/req",
            "extra": "requests=41264 minor_gcs=324 major_gcs=90"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1571.5,
            "unit": "words/req",
            "extra": "requests=41264 minor_gcs=324 major_gcs=90"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 136.87,
            "unit": "words/req",
            "extra": "requests=41264 minor_gcs=324 major_gcs=90"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24124,
            "unit": "instr/req",
            "extra": "requests=81994 minor_gcs=281 major_gcs=27"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 856.8,
            "unit": "words/req",
            "extra": "requests=81994 minor_gcs=281 major_gcs=27"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.68,
            "unit": "words/req",
            "extra": "requests=81994 minor_gcs=281 major_gcs=27"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 126788,
            "unit": "instr/req",
            "extra": "requests=14167 minor_gcs=425 major_gcs=56"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7352.6,
            "unit": "words/req",
            "extra": "requests=14167 minor_gcs=425 major_gcs=56"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 316.22,
            "unit": "words/req",
            "extra": "requests=14167 minor_gcs=425 major_gcs=56"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 340965,
            "unit": "instr/req",
            "extra": "requests=4991 minor_gcs=243 major_gcs=102"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7214.6,
            "unit": "words/req",
            "extra": "requests=4991 minor_gcs=243 major_gcs=102"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 368.28,
            "unit": "words/req",
            "extra": "requests=4991 minor_gcs=243 major_gcs=102"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15722,
            "unit": "instr/req",
            "extra": "requests=106875 minor_gcs=190 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 451.7,
            "unit": "words/req",
            "extra": "requests=106875 minor_gcs=190 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.66,
            "unit": "words/req",
            "extra": "requests=106875 minor_gcs=190 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55159,
            "unit": "instr/req",
            "extra": "requests=25064 minor_gcs=274 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2760,
            "unit": "words/req",
            "extra": "requests=25064 minor_gcs=274 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 52.73,
            "unit": "words/req",
            "extra": "requests=25064 minor_gcs=274 major_gcs=19"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24632,
            "unit": "instr/req",
            "extra": "requests=85536 minor_gcs=212 major_gcs=12"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 628.7,
            "unit": "words/req",
            "extra": "requests=85536 minor_gcs=212 major_gcs=12"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12,
            "unit": "words/req",
            "extra": "requests=85536 minor_gcs=212 major_gcs=12"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 101389,
            "unit": "instr/req",
            "extra": "requests=17481 minor_gcs=221 major_gcs=24"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3126.5,
            "unit": "words/req",
            "extra": "requests=17481 minor_gcs=221 major_gcs=24"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 119.96,
            "unit": "words/req",
            "extra": "requests=17481 minor_gcs=221 major_gcs=24"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338564,
            "unit": "instr/req",
            "extra": "requests=5206 minor_gcs=193 major_gcs=96"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3004.4,
            "unit": "words/req",
            "extra": "requests=5206 minor_gcs=193 major_gcs=96"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.12,
            "unit": "words/req",
            "extra": "requests=5206 minor_gcs=193 major_gcs=96"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23006,
            "unit": "instr/req",
            "extra": "requests=66403 minor_gcs=187 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 706.8,
            "unit": "words/req",
            "extra": "requests=66403 minor_gcs=187 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.18,
            "unit": "words/req",
            "extra": "requests=66403 minor_gcs=187 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46679,
            "unit": "instr/req",
            "extra": "requests=34935 minor_gcs=340 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2482.5,
            "unit": "words/req",
            "extra": "requests=34935 minor_gcs=340 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.27,
            "unit": "words/req",
            "extra": "requests=34935 minor_gcs=340 major_gcs=19"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32013,
            "unit": "instr/req",
            "extra": "requests=55504 minor_gcs=196 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 883.9,
            "unit": "words/req",
            "extra": "requests=55504 minor_gcs=196 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.17,
            "unit": "words/req",
            "extra": "requests=55504 minor_gcs=196 major_gcs=16"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69171,
            "unit": "instr/req",
            "extra": "requests=24402 minor_gcs=156 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1618.1,
            "unit": "words/req",
            "extra": "requests=24402 minor_gcs=156 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 42.87,
            "unit": "words/req",
            "extra": "requests=24402 minor_gcs=156 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300168,
            "unit": "instr/req",
            "extra": "requests=5603 minor_gcs=212 major_gcs=106"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1582.4,
            "unit": "words/req",
            "extra": "requests=5603 minor_gcs=212 major_gcs=106"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 122.53,
            "unit": "words/req",
            "extra": "requests=5603 minor_gcs=212 major_gcs=106"
          }
        ]
      },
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
          "id": "68d9a6e1040457a6f1fe71c250ad513f7a27dd94",
          "message": "Merge pull request #55 from davesnx/t-eio-write-deadline\n\nache-eio test: set the socket buffer sizes in the 1 MiB write timeout test",
          "timestamp": "2026-12-02T00:16:32+01:00",
          "tree_id": "2e17adff3cdef9b7f8463395c9e25c2de4313f96",
          "url": "https://github.com/davesnx/ache/commit/68d9a6e1040457a6f1fe71c250ad513f7a27dd94"
        },
        "date": 1796167438102,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15194,
            "unit": "instr/req",
            "extra": "requests=110107 minor_gcs=300 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 679.9,
            "unit": "words/req",
            "extra": "requests=110107 minor_gcs=300 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.32,
            "unit": "words/req",
            "extra": "requests=110107 minor_gcs=300 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37610,
            "unit": "instr/req",
            "extra": "requests=42304 minor_gcs=331 major_gcs=93"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1572.1,
            "unit": "words/req",
            "extra": "requests=42304 minor_gcs=331 major_gcs=93"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 136.71,
            "unit": "words/req",
            "extra": "requests=42304 minor_gcs=331 major_gcs=93"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24139,
            "unit": "instr/req",
            "extra": "requests=83866 minor_gcs=288 major_gcs=28"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 856.8,
            "unit": "words/req",
            "extra": "requests=83866 minor_gcs=288 major_gcs=28"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.72,
            "unit": "words/req",
            "extra": "requests=83866 minor_gcs=288 major_gcs=28"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 126812,
            "unit": "instr/req",
            "extra": "requests=14565 minor_gcs=437 major_gcs=58"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7346.6,
            "unit": "words/req",
            "extra": "requests=14565 minor_gcs=437 major_gcs=58"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 316.45,
            "unit": "words/req",
            "extra": "requests=14565 minor_gcs=437 major_gcs=58"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 342366,
            "unit": "instr/req",
            "extra": "requests=5096 minor_gcs=251 major_gcs=103"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7265.2,
            "unit": "words/req",
            "extra": "requests=5096 minor_gcs=251 major_gcs=103"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 374.78,
            "unit": "words/req",
            "extra": "requests=5096 minor_gcs=251 major_gcs=103"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15734,
            "unit": "instr/req",
            "extra": "requests=105696 minor_gcs=188 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 451.7,
            "unit": "words/req",
            "extra": "requests=105696 minor_gcs=188 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.71,
            "unit": "words/req",
            "extra": "requests=105696 minor_gcs=188 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55211,
            "unit": "instr/req",
            "extra": "requests=25398 minor_gcs=277 major_gcs=20"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2760,
            "unit": "words/req",
            "extra": "requests=25398 minor_gcs=277 major_gcs=20"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 53.21,
            "unit": "words/req",
            "extra": "requests=25398 minor_gcs=277 major_gcs=20"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24654,
            "unit": "instr/req",
            "extra": "requests=88576 minor_gcs=219 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 628.7,
            "unit": "words/req",
            "extra": "requests=88576 minor_gcs=219 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.07,
            "unit": "words/req",
            "extra": "requests=88576 minor_gcs=219 major_gcs=13"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 101348,
            "unit": "instr/req",
            "extra": "requests=17839 minor_gcs=224 major_gcs=24"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3127.8,
            "unit": "words/req",
            "extra": "requests=17839 minor_gcs=224 major_gcs=24"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 119,
            "unit": "words/req",
            "extra": "requests=17839 minor_gcs=224 major_gcs=24"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338499,
            "unit": "instr/req",
            "extra": "requests=5243 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3005.7,
            "unit": "words/req",
            "extra": "requests=5243 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 127.77,
            "unit": "words/req",
            "extra": "requests=5243 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23022,
            "unit": "instr/req",
            "extra": "requests=67769 minor_gcs=191 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 706.8,
            "unit": "words/req",
            "extra": "requests=67769 minor_gcs=191 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.19,
            "unit": "words/req",
            "extra": "requests=67769 minor_gcs=191 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46694,
            "unit": "instr/req",
            "extra": "requests=36095 minor_gcs=352 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2482.4,
            "unit": "words/req",
            "extra": "requests=36095 minor_gcs=352 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.4,
            "unit": "words/req",
            "extra": "requests=36095 minor_gcs=352 major_gcs=19"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32003,
            "unit": "instr/req",
            "extra": "requests=57385 minor_gcs=201 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 883.8,
            "unit": "words/req",
            "extra": "requests=57385 minor_gcs=201 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 23.93,
            "unit": "words/req",
            "extra": "requests=57385 minor_gcs=201 major_gcs=16"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69143,
            "unit": "instr/req",
            "extra": "requests=24522 minor_gcs=157 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1617.4,
            "unit": "words/req",
            "extra": "requests=24522 minor_gcs=157 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 42.71,
            "unit": "words/req",
            "extra": "requests=24522 minor_gcs=157 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 299853,
            "unit": "instr/req",
            "extra": "requests=5686 minor_gcs=214 major_gcs=107"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1582.4,
            "unit": "words/req",
            "extra": "requests=5686 minor_gcs=214 major_gcs=107"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 121.73,
            "unit": "words/req",
            "extra": "requests=5686 minor_gcs=214 major_gcs=107"
          }
        ]
      },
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
          "id": "c7dc46dcf8952a12ccb3f0cf1ce936e373c1935d",
          "message": "Merge pull request #56 from davesnx/t-idle-request-flake\n\nIdle-then-request and graceful-stop tests wait for events, not sleeps",
          "timestamp": "2026-12-02T00:25:23+01:00",
          "tree_id": "f8071eb7235f9d207f0f922d816fae6adf57a404",
          "url": "https://github.com/davesnx/ache/commit/c7dc46dcf8952a12ccb3f0cf1ce936e373c1935d"
        },
        "date": 1796167993068,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15199,
            "unit": "instr/req",
            "extra": "requests=109601 minor_gcs=299 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 679.9,
            "unit": "words/req",
            "extra": "requests=109601 minor_gcs=299 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.35,
            "unit": "words/req",
            "extra": "requests=109601 minor_gcs=299 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37698,
            "unit": "instr/req",
            "extra": "requests=41664 minor_gcs=329 major_gcs=92"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1569.8,
            "unit": "words/req",
            "extra": "requests=41664 minor_gcs=329 major_gcs=92"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 138.11,
            "unit": "words/req",
            "extra": "requests=41664 minor_gcs=329 major_gcs=92"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24144,
            "unit": "instr/req",
            "extra": "requests=83265 minor_gcs=286 major_gcs=28"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 856.8,
            "unit": "words/req",
            "extra": "requests=83265 minor_gcs=286 major_gcs=28"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.69,
            "unit": "words/req",
            "extra": "requests=83265 minor_gcs=286 major_gcs=28"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 127154,
            "unit": "instr/req",
            "extra": "requests=14182 minor_gcs=426 major_gcs=57"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7359.8,
            "unit": "words/req",
            "extra": "requests=14182 minor_gcs=426 major_gcs=57"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 316.68,
            "unit": "words/req",
            "extra": "requests=14182 minor_gcs=426 major_gcs=57"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 342495,
            "unit": "instr/req",
            "extra": "requests=4944 minor_gcs=243 major_gcs=101"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7246,
            "unit": "words/req",
            "extra": "requests=4944 minor_gcs=243 major_gcs=101"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 376.17,
            "unit": "words/req",
            "extra": "requests=4944 minor_gcs=243 major_gcs=101"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15719,
            "unit": "instr/req",
            "extra": "requests=107134 minor_gcs=190 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 451.7,
            "unit": "words/req",
            "extra": "requests=107134 minor_gcs=190 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.65,
            "unit": "words/req",
            "extra": "requests=107134 minor_gcs=190 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55178,
            "unit": "instr/req",
            "extra": "requests=24878 minor_gcs=272 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2760.1,
            "unit": "words/req",
            "extra": "requests=24878 minor_gcs=272 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 52.9,
            "unit": "words/req",
            "extra": "requests=24878 minor_gcs=272 major_gcs=19"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24648,
            "unit": "instr/req",
            "extra": "requests=86304 minor_gcs=213 major_gcs=12"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 628.7,
            "unit": "words/req",
            "extra": "requests=86304 minor_gcs=213 major_gcs=12"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.13,
            "unit": "words/req",
            "extra": "requests=86304 minor_gcs=213 major_gcs=12"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 101387,
            "unit": "instr/req",
            "extra": "requests=17308 minor_gcs=218 major_gcs=24"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3126.8,
            "unit": "words/req",
            "extra": "requests=17308 minor_gcs=218 major_gcs=24"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 119.36,
            "unit": "words/req",
            "extra": "requests=17308 minor_gcs=218 major_gcs=24"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338635,
            "unit": "instr/req",
            "extra": "requests=5131 minor_gcs=190 major_gcs=95"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3005.3,
            "unit": "words/req",
            "extra": "requests=5131 minor_gcs=190 major_gcs=95"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.09,
            "unit": "words/req",
            "extra": "requests=5131 minor_gcs=190 major_gcs=95"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23028,
            "unit": "instr/req",
            "extra": "requests=65467 minor_gcs=185 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 706.8,
            "unit": "words/req",
            "extra": "requests=65467 minor_gcs=185 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.25,
            "unit": "words/req",
            "extra": "requests=65467 minor_gcs=185 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46655,
            "unit": "instr/req",
            "extra": "requests=34649 minor_gcs=338 major_gcs=18"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2482.5,
            "unit": "words/req",
            "extra": "requests=34649 minor_gcs=338 major_gcs=18"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.35,
            "unit": "words/req",
            "extra": "requests=34649 minor_gcs=338 major_gcs=18"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32019,
            "unit": "instr/req",
            "extra": "requests=54671 minor_gcs=192 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 883.8,
            "unit": "words/req",
            "extra": "requests=54671 minor_gcs=192 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 23.99,
            "unit": "words/req",
            "extra": "requests=54671 minor_gcs=192 major_gcs=16"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69395,
            "unit": "instr/req",
            "extra": "requests=24317 minor_gcs=157 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1619.8,
            "unit": "words/req",
            "extra": "requests=24317 minor_gcs=157 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.83,
            "unit": "words/req",
            "extra": "requests=24317 minor_gcs=157 major_gcs=13"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300279,
            "unit": "instr/req",
            "extra": "requests=5551 minor_gcs=210 major_gcs=105"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1582.8,
            "unit": "words/req",
            "extra": "requests=5551 minor_gcs=210 major_gcs=105"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 122.6,
            "unit": "words/req",
            "extra": "requests=5551 minor_gcs=210 major_gcs=105"
          }
        ]
      },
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
          "id": "e53d802337ecff4e9e4622dc00ca859d612e202e",
          "message": "Merge pull request #52 from davesnx/t-tls-session-abort\n\nTls_session.abort ends a session in both directions without the engin…",
          "timestamp": "2026-12-02T00:35:52+01:00",
          "tree_id": "a4a5dcd20baa5cfc3bff1bbe25b9ec1f9b26935b",
          "url": "https://github.com/davesnx/ache/commit/e53d802337ecff4e9e4622dc00ca859d612e202e"
        },
        "date": 1796168636800,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15174,
            "unit": "instr/req",
            "extra": "requests=86523 minor_gcs=236 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 680,
            "unit": "words/req",
            "extra": "requests=86523 minor_gcs=236 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.37,
            "unit": "words/req",
            "extra": "requests=86523 minor_gcs=236 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37659,
            "unit": "instr/req",
            "extra": "requests=37680 minor_gcs=299 major_gcs=83"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1566.7,
            "unit": "words/req",
            "extra": "requests=37680 minor_gcs=299 major_gcs=83"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 137.35,
            "unit": "words/req",
            "extra": "requests=37680 minor_gcs=299 major_gcs=83"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24161,
            "unit": "instr/req",
            "extra": "requests=67068 minor_gcs=231 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 857.5,
            "unit": "words/req",
            "extra": "requests=67068 minor_gcs=231 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 26.03,
            "unit": "words/req",
            "extra": "requests=67068 minor_gcs=231 major_gcs=22"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 127258,
            "unit": "instr/req",
            "extra": "requests=13754 minor_gcs=413 major_gcs=55"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7358.6,
            "unit": "words/req",
            "extra": "requests=13754 minor_gcs=413 major_gcs=55"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 317.09,
            "unit": "words/req",
            "extra": "requests=13754 minor_gcs=413 major_gcs=55"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 349047,
            "unit": "instr/req",
            "extra": "requests=4573 minor_gcs=243 major_gcs=92"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7384.6,
            "unit": "words/req",
            "extra": "requests=4573 minor_gcs=243 major_gcs=92"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 417.86,
            "unit": "words/req",
            "extra": "requests=4573 minor_gcs=243 major_gcs=92"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15695,
            "unit": "instr/req",
            "extra": "requests=92448 minor_gcs=164 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 451.7,
            "unit": "words/req",
            "extra": "requests=92448 minor_gcs=164 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.66,
            "unit": "words/req",
            "extra": "requests=92448 minor_gcs=164 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55273,
            "unit": "instr/req",
            "extra": "requests=21682 minor_gcs=237 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2760.1,
            "unit": "words/req",
            "extra": "requests=21682 minor_gcs=237 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 54.06,
            "unit": "words/req",
            "extra": "requests=21682 minor_gcs=237 major_gcs=17"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24640,
            "unit": "instr/req",
            "extra": "requests=70304 minor_gcs=173 major_gcs=10"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 628.7,
            "unit": "words/req",
            "extra": "requests=70304 minor_gcs=173 major_gcs=10"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 11.93,
            "unit": "words/req",
            "extra": "requests=70304 minor_gcs=173 major_gcs=10"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 101362,
            "unit": "instr/req",
            "extra": "requests=16984 minor_gcs=214 major_gcs=23"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3127.7,
            "unit": "words/req",
            "extra": "requests=16984 minor_gcs=214 major_gcs=23"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 118.97,
            "unit": "words/req",
            "extra": "requests=16984 minor_gcs=214 major_gcs=23"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338894,
            "unit": "instr/req",
            "extra": "requests=4838 minor_gcs=180 major_gcs=90"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3004.9,
            "unit": "words/req",
            "extra": "requests=4838 minor_gcs=180 major_gcs=90"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.51,
            "unit": "words/req",
            "extra": "requests=4838 minor_gcs=180 major_gcs=90"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23033,
            "unit": "instr/req",
            "extra": "requests=57351 minor_gcs=161 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 706.9,
            "unit": "words/req",
            "extra": "requests=57351 minor_gcs=161 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.16,
            "unit": "words/req",
            "extra": "requests=57351 minor_gcs=161 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46708,
            "unit": "instr/req",
            "extra": "requests=29426 minor_gcs=286 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2482.5,
            "unit": "words/req",
            "extra": "requests=29426 minor_gcs=286 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.21,
            "unit": "words/req",
            "extra": "requests=29426 minor_gcs=286 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32070,
            "unit": "instr/req",
            "extra": "requests=47921 minor_gcs=168 major_gcs=14"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 884.4,
            "unit": "words/req",
            "extra": "requests=47921 minor_gcs=168 major_gcs=14"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.17,
            "unit": "words/req",
            "extra": "requests=47921 minor_gcs=168 major_gcs=14"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69733,
            "unit": "instr/req",
            "extra": "requests=22266 minor_gcs=144 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1626.1,
            "unit": "words/req",
            "extra": "requests=22266 minor_gcs=144 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 45.97,
            "unit": "words/req",
            "extra": "requests=22266 minor_gcs=144 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300081,
            "unit": "instr/req",
            "extra": "requests=5331 minor_gcs=202 major_gcs=101"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1583.7,
            "unit": "words/req",
            "extra": "requests=5331 minor_gcs=202 major_gcs=101"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 122.77,
            "unit": "words/req",
            "extra": "requests=5331 minor_gcs=202 major_gcs=101"
          }
        ]
      },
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
          "id": "7c07608e19d340ea8b92851b6376674da47bf90a",
          "message": "Merge pull request #51 from davesnx/t-halve\n\nTLS tests: one shared suite for eio, lwt and miou",
          "timestamp": "2026-12-02T08:00:03+01:00",
          "tree_id": "634280708204ce9da3dd90e1a37779111f47b783",
          "url": "https://github.com/davesnx/ache/commit/7c07608e19d340ea8b92851b6376674da47bf90a"
        },
        "date": 1796195327973,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15179,
            "unit": "instr/req",
            "extra": "requests=108767 minor_gcs=296 major_gcs=28"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 679.7,
            "unit": "words/req",
            "extra": "requests=108767 minor_gcs=296 major_gcs=28"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.27,
            "unit": "words/req",
            "extra": "requests=108767 minor_gcs=296 major_gcs=28"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37586,
            "unit": "instr/req",
            "extra": "requests=42816 minor_gcs=336 major_gcs=93"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1572.4,
            "unit": "words/req",
            "extra": "requests=42816 minor_gcs=336 major_gcs=93"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 136.85,
            "unit": "words/req",
            "extra": "requests=42816 minor_gcs=336 major_gcs=93"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24120,
            "unit": "instr/req",
            "extra": "requests=85190 minor_gcs=292 major_gcs=28"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 856.8,
            "unit": "words/req",
            "extra": "requests=85190 minor_gcs=292 major_gcs=28"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.64,
            "unit": "words/req",
            "extra": "requests=85190 minor_gcs=292 major_gcs=28"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 127117,
            "unit": "instr/req",
            "extra": "requests=14490 minor_gcs=436 major_gcs=58"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7363.9,
            "unit": "words/req",
            "extra": "requests=14490 minor_gcs=436 major_gcs=58"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 317.03,
            "unit": "words/req",
            "extra": "requests=14490 minor_gcs=436 major_gcs=58"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 342899,
            "unit": "instr/req",
            "extra": "requests=5013 minor_gcs=246 major_gcs=102"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7282.3,
            "unit": "words/req",
            "extra": "requests=5013 minor_gcs=246 major_gcs=102"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 376.14,
            "unit": "words/req",
            "extra": "requests=5013 minor_gcs=246 major_gcs=102"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15725,
            "unit": "instr/req",
            "extra": "requests=106859 minor_gcs=190 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 451.7,
            "unit": "words/req",
            "extra": "requests=106859 minor_gcs=190 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.69,
            "unit": "words/req",
            "extra": "requests=106859 minor_gcs=190 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55170,
            "unit": "instr/req",
            "extra": "requests=25320 minor_gcs=277 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2760.1,
            "unit": "words/req",
            "extra": "requests=25320 minor_gcs=277 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 53.09,
            "unit": "words/req",
            "extra": "requests=25320 minor_gcs=277 major_gcs=19"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24663,
            "unit": "instr/req",
            "extra": "requests=87552 minor_gcs=216 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 628.7,
            "unit": "words/req",
            "extra": "requests=87552 minor_gcs=216 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.11,
            "unit": "words/req",
            "extra": "requests=87552 minor_gcs=216 major_gcs=13"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 101562,
            "unit": "instr/req",
            "extra": "requests=17106 minor_gcs=217 major_gcs=24"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3127.3,
            "unit": "words/req",
            "extra": "requests=17106 minor_gcs=217 major_gcs=24"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 120.45,
            "unit": "words/req",
            "extra": "requests=17106 minor_gcs=217 major_gcs=24"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338856,
            "unit": "instr/req",
            "extra": "requests=5221 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3004.3,
            "unit": "words/req",
            "extra": "requests=5221 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.63,
            "unit": "words/req",
            "extra": "requests=5221 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 22998,
            "unit": "instr/req",
            "extra": "requests=66650 minor_gcs=187 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 706.8,
            "unit": "words/req",
            "extra": "requests=66650 minor_gcs=187 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.09,
            "unit": "words/req",
            "extra": "requests=66650 minor_gcs=187 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46683,
            "unit": "instr/req",
            "extra": "requests=34797 minor_gcs=339 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2482.5,
            "unit": "words/req",
            "extra": "requests=34797 minor_gcs=339 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.27,
            "unit": "words/req",
            "extra": "requests=34797 minor_gcs=339 major_gcs=19"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32022,
            "unit": "instr/req",
            "extra": "requests=54128 minor_gcs=190 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 883.9,
            "unit": "words/req",
            "extra": "requests=54128 minor_gcs=190 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.02,
            "unit": "words/req",
            "extra": "requests=54128 minor_gcs=190 major_gcs=15"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69213,
            "unit": "instr/req",
            "extra": "requests=24097 minor_gcs=154 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1618.2,
            "unit": "words/req",
            "extra": "requests=24097 minor_gcs=154 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 42.94,
            "unit": "words/req",
            "extra": "requests=24097 minor_gcs=154 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300197,
            "unit": "instr/req",
            "extra": "requests=5631 minor_gcs=213 major_gcs=107"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1582.5,
            "unit": "words/req",
            "extra": "requests=5631 minor_gcs=213 major_gcs=107"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 122.37,
            "unit": "words/req",
            "extra": "requests=5631 minor_gcs=213 major_gcs=107"
          }
        ]
      },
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
          "id": "c272d837e32c3a837ae4ed5f0f45743532e1104d",
          "message": "Merge pull request #53 from davesnx/t-eio-stray-coverage\n\nTLS stray-records test: test the Eio idle-input check",
          "timestamp": "2026-12-02T08:13:08+01:00",
          "tree_id": "ca35023cb6eec5d19d43edd517bb2cae16ba388f",
          "url": "https://github.com/davesnx/ache/commit/c272d837e32c3a837ae4ed5f0f45743532e1104d"
        },
        "date": 1796196453274,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15952,
            "unit": "instr/req",
            "extra": "requests=122790 minor_gcs=345 major_gcs=37"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 697.1,
            "unit": "words/req",
            "extra": "requests=122790 minor_gcs=345 major_gcs=37"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 23.7,
            "unit": "words/req",
            "extra": "requests=122790 minor_gcs=345 major_gcs=37"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37620,
            "unit": "instr/req",
            "extra": "requests=55434 minor_gcs=438 major_gcs=121"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1565.6,
            "unit": "words/req",
            "extra": "requests=55434 minor_gcs=438 major_gcs=121"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 137.09,
            "unit": "words/req",
            "extra": "requests=55434 minor_gcs=438 major_gcs=121"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24976,
            "unit": "instr/req",
            "extra": "requests=94026 minor_gcs=331 major_gcs=36"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 874.2,
            "unit": "words/req",
            "extra": "requests=94026 minor_gcs=331 major_gcs=36"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 29.78,
            "unit": "words/req",
            "extra": "requests=94026 minor_gcs=331 major_gcs=36"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 128750,
            "unit": "instr/req",
            "extra": "requests=18540 minor_gcs=561 major_gcs=76"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7390.5,
            "unit": "words/req",
            "extra": "requests=18540 minor_gcs=561 major_gcs=76"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 323.89,
            "unit": "words/req",
            "extra": "requests=18540 minor_gcs=561 major_gcs=76"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 342850,
            "unit": "instr/req",
            "extra": "requests=6727 minor_gcs=339 major_gcs=137"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7300.2,
            "unit": "words/req",
            "extra": "requests=6727 minor_gcs=339 major_gcs=137"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 367.31,
            "unit": "words/req",
            "extra": "requests=6727 minor_gcs=339 major_gcs=137"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15665,
            "unit": "instr/req",
            "extra": "requests=135296 minor_gcs=239 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 451.7,
            "unit": "words/req",
            "extra": "requests=135296 minor_gcs=239 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.39,
            "unit": "words/req",
            "extra": "requests=135296 minor_gcs=239 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55163,
            "unit": "instr/req",
            "extra": "requests=25020 minor_gcs=273 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2760.2,
            "unit": "words/req",
            "extra": "requests=25020 minor_gcs=273 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 52.73,
            "unit": "words/req",
            "extra": "requests=25020 minor_gcs=273 major_gcs=19"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24551,
            "unit": "instr/req",
            "extra": "requests=100640 minor_gcs=248 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 628.7,
            "unit": "words/req",
            "extra": "requests=100640 minor_gcs=248 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 11.58,
            "unit": "words/req",
            "extra": "requests=100640 minor_gcs=248 major_gcs=13"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 101387,
            "unit": "instr/req",
            "extra": "requests=22706 minor_gcs=286 major_gcs=31"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3127.5,
            "unit": "words/req",
            "extra": "requests=22706 minor_gcs=286 major_gcs=31"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 119.33,
            "unit": "words/req",
            "extra": "requests=22706 minor_gcs=286 major_gcs=31"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338667,
            "unit": "instr/req",
            "extra": "requests=6783 minor_gcs=251 major_gcs=125"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3005.4,
            "unit": "words/req",
            "extra": "requests=6783 minor_gcs=251 major_gcs=125"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.08,
            "unit": "words/req",
            "extra": "requests=6783 minor_gcs=251 major_gcs=125"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23250,
            "unit": "instr/req",
            "extra": "requests=83647 minor_gcs=237 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 712.5,
            "unit": "words/req",
            "extra": "requests=83647 minor_gcs=237 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 20.34,
            "unit": "words/req",
            "extra": "requests=83647 minor_gcs=237 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46685,
            "unit": "instr/req",
            "extra": "requests=36196 minor_gcs=352 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2482.5,
            "unit": "words/req",
            "extra": "requests=36196 minor_gcs=352 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.23,
            "unit": "words/req",
            "extra": "requests=36196 minor_gcs=352 major_gcs=19"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32282,
            "unit": "instr/req",
            "extra": "requests=67129 minor_gcs=238 major_gcs=20"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 889.8,
            "unit": "words/req",
            "extra": "requests=67129 minor_gcs=238 major_gcs=20"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 25.53,
            "unit": "words/req",
            "extra": "requests=67129 minor_gcs=238 major_gcs=20"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69679,
            "unit": "instr/req",
            "extra": "requests=31022 minor_gcs=200 major_gcs=16"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1626.6,
            "unit": "words/req",
            "extra": "requests=31022 minor_gcs=200 major_gcs=16"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 45.78,
            "unit": "words/req",
            "extra": "requests=31022 minor_gcs=200 major_gcs=16"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300144,
            "unit": "instr/req",
            "extra": "requests=7416 minor_gcs=276 major_gcs=138"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1579.3,
            "unit": "words/req",
            "extra": "requests=7416 minor_gcs=276 major_gcs=138"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 120.29,
            "unit": "words/req",
            "extra": "requests=7416 minor_gcs=276 major_gcs=138"
          }
        ]
      },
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
          "id": "e44edf907fac5b1b0f75a9bab304dae76c5ec722",
          "message": "Merge pull request #57 from davesnx/t-tls-minor-words\n\nTls_session: read without an option or variant payload; 1-2 % fewer minor words on TLS",
          "timestamp": "2026-12-02T08:15:01+01:00",
          "tree_id": "e5bd128bb382bf2070d37a6c0a9cb39de5f2d87d",
          "url": "https://github.com/davesnx/ache/commit/e44edf907fac5b1b0f75a9bab304dae76c5ec722"
        },
        "date": 1796196154676,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 15224,
            "unit": "instr/req",
            "extra": "requests=85059 minor_gcs=232 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 680,
            "unit": "words/req",
            "extra": "requests=85059 minor_gcs=232 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.38,
            "unit": "words/req",
            "extra": "requests=85059 minor_gcs=232 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37683,
            "unit": "instr/req",
            "extra": "requests=35233 minor_gcs=276 major_gcs=77"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1570.5,
            "unit": "words/req",
            "extra": "requests=35233 minor_gcs=276 major_gcs=77"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 137.44,
            "unit": "words/req",
            "extra": "requests=35233 minor_gcs=276 major_gcs=77"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24145,
            "unit": "instr/req",
            "extra": "requests=65999 minor_gcs=226 major_gcs=21"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 857.1,
            "unit": "words/req",
            "extra": "requests=65999 minor_gcs=226 major_gcs=21"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.71,
            "unit": "words/req",
            "extra": "requests=65999 minor_gcs=226 major_gcs=21"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 126690,
            "unit": "instr/req",
            "extra": "requests=12625 minor_gcs=379 major_gcs=50"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7343.7,
            "unit": "words/req",
            "extra": "requests=12625 minor_gcs=379 major_gcs=50"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 316.13,
            "unit": "words/req",
            "extra": "requests=12625 minor_gcs=379 major_gcs=50"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 343928,
            "unit": "instr/req",
            "extra": "requests=4177 minor_gcs=212 major_gcs=85"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7285.3,
            "unit": "words/req",
            "extra": "requests=4177 minor_gcs=212 major_gcs=85"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 383.29,
            "unit": "words/req",
            "extra": "requests=4177 minor_gcs=212 major_gcs=85"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15694,
            "unit": "instr/req",
            "extra": "requests=91392 minor_gcs=162 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 451.7,
            "unit": "words/req",
            "extra": "requests=91392 minor_gcs=162 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.6,
            "unit": "words/req",
            "extra": "requests=91392 minor_gcs=162 major_gcs=9"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55348,
            "unit": "instr/req",
            "extra": "requests=20864 minor_gcs=229 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2760,
            "unit": "words/req",
            "extra": "requests=20864 minor_gcs=229 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 54.49,
            "unit": "words/req",
            "extra": "requests=20864 minor_gcs=229 major_gcs=17"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24609,
            "unit": "instr/req",
            "extra": "requests=69152 minor_gcs=170 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 628.7,
            "unit": "words/req",
            "extra": "requests=69152 minor_gcs=170 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 11.82,
            "unit": "words/req",
            "extra": "requests=69152 minor_gcs=170 major_gcs=9"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 101282,
            "unit": "instr/req",
            "extra": "requests=15053 minor_gcs=190 major_gcs=20"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3125.8,
            "unit": "words/req",
            "extra": "requests=15053 minor_gcs=190 major_gcs=20"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 119.75,
            "unit": "words/req",
            "extra": "requests=15053 minor_gcs=190 major_gcs=20"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 339015,
            "unit": "instr/req",
            "extra": "requests=4395 minor_gcs=163 major_gcs=81"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3006.1,
            "unit": "words/req",
            "extra": "requests=4395 minor_gcs=163 major_gcs=81"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.34,
            "unit": "words/req",
            "extra": "requests=4395 minor_gcs=163 major_gcs=81"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23020,
            "unit": "instr/req",
            "extra": "requests=53402 minor_gcs=150 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 706.8,
            "unit": "words/req",
            "extra": "requests=53402 minor_gcs=150 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.12,
            "unit": "words/req",
            "extra": "requests=53402 minor_gcs=150 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46674,
            "unit": "instr/req",
            "extra": "requests=28107 minor_gcs=274 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2482.5,
            "unit": "words/req",
            "extra": "requests=28107 minor_gcs=274 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.33,
            "unit": "words/req",
            "extra": "requests=28107 minor_gcs=274 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32028,
            "unit": "instr/req",
            "extra": "requests=44205 minor_gcs=156 major_gcs=12"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 884,
            "unit": "words/req",
            "extra": "requests=44205 minor_gcs=156 major_gcs=12"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.2,
            "unit": "words/req",
            "extra": "requests=44205 minor_gcs=156 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69255,
            "unit": "instr/req",
            "extra": "requests=19059 minor_gcs=123 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1617.6,
            "unit": "words/req",
            "extra": "requests=19059 minor_gcs=123 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.36,
            "unit": "words/req",
            "extra": "requests=19059 minor_gcs=123 major_gcs=10"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300927,
            "unit": "instr/req",
            "extra": "requests=4826 minor_gcs=185 major_gcs=92"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1584.7,
            "unit": "words/req",
            "extra": "requests=4826 minor_gcs=185 major_gcs=92"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 124.56,
            "unit": "words/req",
            "extra": "requests=4826 minor_gcs=185 major_gcs=92"
          }
        ]
      },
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
          "id": "f62420b476f44414374047e9425f7fb830b500d6",
          "message": "Merge pull request #58 from davesnx/t-halve-helpers\n\nAdapter tests: one shared module for the runtime-free helpers",
          "timestamp": "2026-12-02T09:14:44+01:00",
          "tree_id": "f875346450fe51df9ff348645dae65ac2865418d",
          "url": "https://github.com/davesnx/ache/commit/f62420b476f44414374047e9425f7fb830b500d6"
        },
        "date": 1796199836370,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 16036,
            "unit": "instr/req",
            "extra": "requests=122127 minor_gcs=345 major_gcs=38"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 698.4,
            "unit": "words/req",
            "extra": "requests=122127 minor_gcs=345 major_gcs=38"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 24.02,
            "unit": "words/req",
            "extra": "requests=122127 minor_gcs=345 major_gcs=38"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 37517,
            "unit": "instr/req",
            "extra": "requests=56326 minor_gcs=444 major_gcs=123"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1566.4,
            "unit": "words/req",
            "extra": "requests=56326 minor_gcs=444 major_gcs=123"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 135.09,
            "unit": "words/req",
            "extra": "requests=56326 minor_gcs=444 major_gcs=123"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24968,
            "unit": "instr/req",
            "extra": "requests=93441 minor_gcs=329 major_gcs=35"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 874.2,
            "unit": "words/req",
            "extra": "requests=93441 minor_gcs=329 major_gcs=35"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 29.88,
            "unit": "words/req",
            "extra": "requests=93441 minor_gcs=329 major_gcs=35"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 128929,
            "unit": "instr/req",
            "extra": "requests=18475 minor_gcs=559 major_gcs=75"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7398.9,
            "unit": "words/req",
            "extra": "requests=18475 minor_gcs=559 major_gcs=75"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 325.2,
            "unit": "words/req",
            "extra": "requests=18475 minor_gcs=559 major_gcs=75"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 341597,
            "unit": "instr/req",
            "extra": "requests=6759 minor_gcs=336 major_gcs=137"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7280,
            "unit": "words/req",
            "extra": "requests=6759 minor_gcs=336 major_gcs=137"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 355.64,
            "unit": "words/req",
            "extra": "requests=6759 minor_gcs=336 major_gcs=137"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 15657,
            "unit": "instr/req",
            "extra": "requests=137475 minor_gcs=243 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 451.7,
            "unit": "words/req",
            "extra": "requests=137475 minor_gcs=243 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.39,
            "unit": "words/req",
            "extra": "requests=137475 minor_gcs=243 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 55111,
            "unit": "instr/req",
            "extra": "requests=25062 minor_gcs=273 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2760,
            "unit": "words/req",
            "extra": "requests=25062 minor_gcs=273 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 52.24,
            "unit": "words/req",
            "extra": "requests=25062 minor_gcs=273 major_gcs=19"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 24583,
            "unit": "instr/req",
            "extra": "requests=103008 minor_gcs=254 major_gcs=14"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 628.7,
            "unit": "words/req",
            "extra": "requests=103008 minor_gcs=254 major_gcs=14"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 11.67,
            "unit": "words/req",
            "extra": "requests=103008 minor_gcs=254 major_gcs=14"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 101363,
            "unit": "instr/req",
            "extra": "requests=23119 minor_gcs=291 major_gcs=31"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3127.6,
            "unit": "words/req",
            "extra": "requests=23119 minor_gcs=291 major_gcs=31"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 119.69,
            "unit": "words/req",
            "extra": "requests=23119 minor_gcs=291 major_gcs=31"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 338746,
            "unit": "instr/req",
            "extra": "requests=6796 minor_gcs=252 major_gcs=126"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3005.9,
            "unit": "words/req",
            "extra": "requests=6796 minor_gcs=252 major_gcs=126"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 127.85,
            "unit": "words/req",
            "extra": "requests=6796 minor_gcs=252 major_gcs=126"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 23261,
            "unit": "instr/req",
            "extra": "requests=83331 minor_gcs=236 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 712.8,
            "unit": "words/req",
            "extra": "requests=83331 minor_gcs=236 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 20.4,
            "unit": "words/req",
            "extra": "requests=83331 minor_gcs=236 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 46692,
            "unit": "instr/req",
            "extra": "requests=36967 minor_gcs=360 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2482.5,
            "unit": "words/req",
            "extra": "requests=36967 minor_gcs=360 major_gcs=20"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 38.3,
            "unit": "words/req",
            "extra": "requests=36967 minor_gcs=360 major_gcs=20"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 32336,
            "unit": "instr/req",
            "extra": "requests=68800 minor_gcs=244 major_gcs=21"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 890.8,
            "unit": "words/req",
            "extra": "requests=68800 minor_gcs=244 major_gcs=21"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 25.73,
            "unit": "words/req",
            "extra": "requests=68800 minor_gcs=244 major_gcs=21"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 69540,
            "unit": "instr/req",
            "extra": "requests=31419 minor_gcs=202 major_gcs=16"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1625.4,
            "unit": "words/req",
            "extra": "requests=31419 minor_gcs=202 major_gcs=16"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 45.29,
            "unit": "words/req",
            "extra": "requests=31419 minor_gcs=202 major_gcs=16"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300191,
            "unit": "instr/req",
            "extra": "requests=7411 minor_gcs=276 major_gcs=138"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1579.2,
            "unit": "words/req",
            "extra": "requests=7411 minor_gcs=276 major_gcs=138"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 120.38,
            "unit": "words/req",
            "extra": "requests=7411 minor_gcs=276 major_gcs=138"
          }
        ]
      },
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
          "id": "bcefc562bc14d002561cb3e95bb4efe9c6b58cbb",
          "message": "Merge pull request #61 from davesnx/t-uring-loop\n\nResponses serialize with fewer instructions: the head in one pass into reserved encoder space, field names checked 8 bytes at a time",
          "timestamp": "2026-12-02T11:40:30+01:00",
          "tree_id": "10426d939e7e9ac3571152a6a2e1a913e5f0a696",
          "url": "https://github.com/davesnx/ache/commit/bcefc562bc14d002561cb3e95bb4efe9c6b58cbb"
        },
        "date": 1796208470694,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 14333,
            "unit": "instr/req",
            "extra": "requests=115331 minor_gcs=311 major_gcs=30"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 673.1,
            "unit": "words/req",
            "extra": "requests=115331 minor_gcs=311 major_gcs=30"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.16,
            "unit": "words/req",
            "extra": "requests=115331 minor_gcs=311 major_gcs=30"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36761,
            "unit": "instr/req",
            "extra": "requests=43278 minor_gcs=347 major_gcs=95"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1560.7,
            "unit": "words/req",
            "extra": "requests=43278 minor_gcs=347 major_gcs=95"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 139.53,
            "unit": "words/req",
            "extra": "requests=43278 minor_gcs=347 major_gcs=95"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 23292,
            "unit": "instr/req",
            "extra": "requests=86449 minor_gcs=295 major_gcs=29"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 849.9,
            "unit": "words/req",
            "extra": "requests=86449 minor_gcs=295 major_gcs=29"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.59,
            "unit": "words/req",
            "extra": "requests=86449 minor_gcs=295 major_gcs=29"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 126283,
            "unit": "instr/req",
            "extra": "requests=14677 minor_gcs=442 major_gcs=59"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7353.5,
            "unit": "words/req",
            "extra": "requests=14677 minor_gcs=442 major_gcs=59"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 317.52,
            "unit": "words/req",
            "extra": "requests=14677 minor_gcs=442 major_gcs=59"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 342532,
            "unit": "instr/req",
            "extra": "requests=5028 minor_gcs=242 major_gcs=102"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7258.1,
            "unit": "words/req",
            "extra": "requests=5028 minor_gcs=242 major_gcs=102"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 375.35,
            "unit": "words/req",
            "extra": "requests=5028 minor_gcs=242 major_gcs=102"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14851,
            "unit": "instr/req",
            "extra": "requests=112254 minor_gcs=196 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 444.7,
            "unit": "words/req",
            "extra": "requests=112254 minor_gcs=196 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.55,
            "unit": "words/req",
            "extra": "requests=112254 minor_gcs=196 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53839,
            "unit": "instr/req",
            "extra": "requests=25523 minor_gcs=277 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2750,
            "unit": "words/req",
            "extra": "requests=25523 minor_gcs=277 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 51.77,
            "unit": "words/req",
            "extra": "requests=25523 minor_gcs=277 major_gcs=19"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 23802,
            "unit": "instr/req",
            "extra": "requests=90686 minor_gcs=222 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 621.7,
            "unit": "words/req",
            "extra": "requests=90686 minor_gcs=222 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 12.03,
            "unit": "words/req",
            "extra": "requests=90686 minor_gcs=222 major_gcs=13"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 100601,
            "unit": "instr/req",
            "extra": "requests=17852 minor_gcs=225 major_gcs=25"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3119.8,
            "unit": "words/req",
            "extra": "requests=17852 minor_gcs=225 major_gcs=25"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 119.39,
            "unit": "words/req",
            "extra": "requests=17852 minor_gcs=225 major_gcs=25"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 339064,
            "unit": "instr/req",
            "extra": "requests=5239 minor_gcs=195 major_gcs=98"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3006.8,
            "unit": "words/req",
            "extra": "requests=5239 minor_gcs=195 major_gcs=98"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.08,
            "unit": "words/req",
            "extra": "requests=5239 minor_gcs=195 major_gcs=98"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 22167,
            "unit": "instr/req",
            "extra": "requests=68557 minor_gcs=191 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 699.9,
            "unit": "words/req",
            "extra": "requests=68557 minor_gcs=191 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 18.99,
            "unit": "words/req",
            "extra": "requests=68557 minor_gcs=191 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 45158,
            "unit": "instr/req",
            "extra": "requests=36272 minor_gcs=350 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2472.5,
            "unit": "words/req",
            "extra": "requests=36272 minor_gcs=350 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 33.27,
            "unit": "words/req",
            "extra": "requests=36272 minor_gcs=350 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 31132,
            "unit": "instr/req",
            "extra": "requests=57625 minor_gcs=200 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 876.8,
            "unit": "words/req",
            "extra": "requests=57625 minor_gcs=200 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 23.69,
            "unit": "words/req",
            "extra": "requests=57625 minor_gcs=200 major_gcs=16"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 68480,
            "unit": "instr/req",
            "extra": "requests=24792 minor_gcs=159 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1611.9,
            "unit": "words/req",
            "extra": "requests=24792 minor_gcs=159 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.29,
            "unit": "words/req",
            "extra": "requests=24792 minor_gcs=159 major_gcs=13"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300239,
            "unit": "instr/req",
            "extra": "requests=5683 minor_gcs=215 major_gcs=107"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1582.6,
            "unit": "words/req",
            "extra": "requests=5683 minor_gcs=215 major_gcs=107"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 123.11,
            "unit": "words/req",
            "extra": "requests=5683 minor_gcs=215 major_gcs=107"
          }
        ]
      },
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
          "id": "506bdb030fb2fc81a189fad0068d0c29529ff945",
          "message": "Merge pull request #59 from davesnx/t-parse-cost\n\nRequest heads parse with fewer instructions: 4-byte scan steps, word copies and word compares for methods and HTTP/1.1",
          "timestamp": "2026-12-02T11:40:41+01:00",
          "tree_id": "8673736482c390d54086f1814d1ade2ebb2ea4e8",
          "url": "https://github.com/davesnx/ache/commit/506bdb030fb2fc81a189fad0068d0c29529ff945"
        },
        "date": 1796208510865,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13883,
            "unit": "instr/req",
            "extra": "requests=106995 minor_gcs=289 major_gcs=28"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 673,
            "unit": "words/req",
            "extra": "requests=106995 minor_gcs=289 major_gcs=28"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.22,
            "unit": "words/req",
            "extra": "requests=106995 minor_gcs=289 major_gcs=28"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36091,
            "unit": "instr/req",
            "extra": "requests=41667 minor_gcs=332 major_gcs=92"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1561.7,
            "unit": "words/req",
            "extra": "requests=41667 minor_gcs=332 major_gcs=92"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 138.74,
            "unit": "words/req",
            "extra": "requests=41667 minor_gcs=332 major_gcs=92"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22062,
            "unit": "instr/req",
            "extra": "requests=82941 minor_gcs=283 major_gcs=28"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 849.9,
            "unit": "words/req",
            "extra": "requests=82941 minor_gcs=283 major_gcs=28"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.57,
            "unit": "words/req",
            "extra": "requests=82941 minor_gcs=283 major_gcs=28"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 125282,
            "unit": "instr/req",
            "extra": "requests=13900 minor_gcs=416 major_gcs=55"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7338.6,
            "unit": "words/req",
            "extra": "requests=13900 minor_gcs=416 major_gcs=55"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 315.72,
            "unit": "words/req",
            "extra": "requests=13900 minor_gcs=416 major_gcs=55"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 343815,
            "unit": "instr/req",
            "extra": "requests=4663 minor_gcs=229 major_gcs=95"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7314.4,
            "unit": "words/req",
            "extra": "requests=4663 minor_gcs=229 major_gcs=95"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 377.86,
            "unit": "words/req",
            "extra": "requests=4663 minor_gcs=229 major_gcs=95"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14383,
            "unit": "instr/req",
            "extra": "requests=113888 minor_gcs=199 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 444.7,
            "unit": "words/req",
            "extra": "requests=113888 minor_gcs=199 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 8.53,
            "unit": "words/req",
            "extra": "requests=113888 minor_gcs=199 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53257,
            "unit": "instr/req",
            "extra": "requests=25795 minor_gcs=280 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2750.1,
            "unit": "words/req",
            "extra": "requests=25795 minor_gcs=280 major_gcs=19"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 51.62,
            "unit": "words/req",
            "extra": "requests=25795 minor_gcs=280 major_gcs=19"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22578,
            "unit": "instr/req",
            "extra": "requests=90148 minor_gcs=220 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 621.7,
            "unit": "words/req",
            "extra": "requests=90148 minor_gcs=220 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 11.99,
            "unit": "words/req",
            "extra": "requests=90148 minor_gcs=220 major_gcs=13"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 99898,
            "unit": "instr/req",
            "extra": "requests=16945 minor_gcs=213 major_gcs=23"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 3121.2,
            "unit": "words/req",
            "extra": "requests=16945 minor_gcs=213 major_gcs=23"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 119.21,
            "unit": "words/req",
            "extra": "requests=16945 minor_gcs=213 major_gcs=23"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 339149,
            "unit": "instr/req",
            "extra": "requests=5106 minor_gcs=190 major_gcs=95"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 3005.6,
            "unit": "words/req",
            "extra": "requests=5106 minor_gcs=190 major_gcs=95"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 128.55,
            "unit": "words/req",
            "extra": "requests=5106 minor_gcs=190 major_gcs=95"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21681,
            "unit": "instr/req",
            "extra": "requests=67528 minor_gcs=188 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 699.9,
            "unit": "words/req",
            "extra": "requests=67528 minor_gcs=188 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 18.97,
            "unit": "words/req",
            "extra": "requests=67528 minor_gcs=188 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 44569,
            "unit": "instr/req",
            "extra": "requests=34715 minor_gcs=336 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2472.4,
            "unit": "words/req",
            "extra": "requests=34715 minor_gcs=336 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 33.36,
            "unit": "words/req",
            "extra": "requests=34715 minor_gcs=336 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 29936,
            "unit": "instr/req",
            "extra": "requests=57206 minor_gcs=200 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 877,
            "unit": "words/req",
            "extra": "requests=57206 minor_gcs=200 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 23.94,
            "unit": "words/req",
            "extra": "requests=57206 minor_gcs=200 major_gcs=16"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67719,
            "unit": "instr/req",
            "extra": "requests=23214 minor_gcs=149 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1611.3,
            "unit": "words/req",
            "extra": "requests=23214 minor_gcs=149 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.22,
            "unit": "words/req",
            "extra": "requests=23214 minor_gcs=149 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 299678,
            "unit": "instr/req",
            "extra": "requests=5634 minor_gcs=212 major_gcs=106"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1583.1,
            "unit": "words/req",
            "extra": "requests=5634 minor_gcs=212 major_gcs=106"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 122.21,
            "unit": "words/req",
            "extra": "requests=5634 minor_gcs=212 major_gcs=106"
          }
        ]
      },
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
          "id": "44377db1a0aafd063e4cb480acb4e843119982be",
          "message": "Merge pull request #60 from davesnx/t-eio-alloc\n\nache-eio: 46 fewer minor words per keep-alive request",
          "timestamp": "2026-12-02T11:40:52+01:00",
          "tree_id": "de583ec080943224d369d41d6e7732f79e9cebcb",
          "url": "https://github.com/davesnx/ache/commit/44377db1a0aafd063e4cb480acb4e843119982be"
        },
        "date": 1796208611614,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13924,
            "unit": "instr/req",
            "extra": "requests=167926 minor_gcs=454 major_gcs=44"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 674.1,
            "unit": "words/req",
            "extra": "requests=167926 minor_gcs=454 major_gcs=44"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.38,
            "unit": "words/req",
            "extra": "requests=167926 minor_gcs=454 major_gcs=44"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 35963,
            "unit": "instr/req",
            "extra": "requests=68480 minor_gcs=538 major_gcs=151"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1560.2,
            "unit": "words/req",
            "extra": "requests=68480 minor_gcs=538 major_gcs=151"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 138.03,
            "unit": "words/req",
            "extra": "requests=68480 minor_gcs=538 major_gcs=151"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22044,
            "unit": "instr/req",
            "extra": "requests=129768 minor_gcs=442 major_gcs=43"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 849.8,
            "unit": "words/req",
            "extra": "requests=129768 minor_gcs=442 major_gcs=43"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.48,
            "unit": "words/req",
            "extra": "requests=129768 minor_gcs=442 major_gcs=43"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 126864,
            "unit": "instr/req",
            "extra": "requests=23016 minor_gcs=695 major_gcs=94"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7381,
            "unit": "words/req",
            "extra": "requests=23016 minor_gcs=695 major_gcs=94"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 322.28,
            "unit": "words/req",
            "extra": "requests=23016 minor_gcs=695 major_gcs=94"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 344591,
            "unit": "instr/req",
            "extra": "requests=7154 minor_gcs=365 major_gcs=145"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7297.9,
            "unit": "words/req",
            "extra": "requests=7154 minor_gcs=365 major_gcs=145"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 392.85,
            "unit": "words/req",
            "extra": "requests=7154 minor_gcs=365 major_gcs=145"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14001,
            "unit": "instr/req",
            "extra": "requests=157465 minor_gcs=245 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=157465 minor_gcs=245 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 6,
            "unit": "words/req",
            "extra": "requests=157465 minor_gcs=245 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53136,
            "unit": "instr/req",
            "extra": "requests=38182 minor_gcs=412 major_gcs=28"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.1,
            "unit": "words/req",
            "extra": "requests=38182 minor_gcs=412 major_gcs=28"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 49.71,
            "unit": "words/req",
            "extra": "requests=38182 minor_gcs=412 major_gcs=28"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22082,
            "unit": "instr/req",
            "extra": "requests=124058 minor_gcs=278 major_gcs=12"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=124058 minor_gcs=278 major_gcs=12"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.73,
            "unit": "words/req",
            "extra": "requests=124058 minor_gcs=278 major_gcs=12"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95475,
            "unit": "instr/req",
            "extra": "requests=26832 minor_gcs=287 major_gcs=28"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2664.5,
            "unit": "words/req",
            "extra": "requests=26832 minor_gcs=287 major_gcs=28"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.64,
            "unit": "words/req",
            "extra": "requests=26832 minor_gcs=287 major_gcs=28"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 333958,
            "unit": "instr/req",
            "extra": "requests=7604 minor_gcs=276 major_gcs=138"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2549.7,
            "unit": "words/req",
            "extra": "requests=7604 minor_gcs=276 major_gcs=138"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.51,
            "unit": "words/req",
            "extra": "requests=7604 minor_gcs=276 major_gcs=138"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21744,
            "unit": "instr/req",
            "extra": "requests=100982 minor_gcs=281 major_gcs=22"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 701,
            "unit": "words/req",
            "extra": "requests=100982 minor_gcs=281 major_gcs=22"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.3,
            "unit": "words/req",
            "extra": "requests=100982 minor_gcs=281 major_gcs=22"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 44583,
            "unit": "instr/req",
            "extra": "requests=58427 minor_gcs=565 major_gcs=27"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2472.5,
            "unit": "words/req",
            "extra": "requests=58427 minor_gcs=565 major_gcs=27"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 33.34,
            "unit": "words/req",
            "extra": "requests=58427 minor_gcs=565 major_gcs=27"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 29988,
            "unit": "instr/req",
            "extra": "requests=87528 minor_gcs=305 major_gcs=25"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 878.2,
            "unit": "words/req",
            "extra": "requests=87528 minor_gcs=305 major_gcs=25"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.18,
            "unit": "words/req",
            "extra": "requests=87528 minor_gcs=305 major_gcs=25"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 68461,
            "unit": "instr/req",
            "extra": "requests=36536 minor_gcs=237 major_gcs=21"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1623.9,
            "unit": "words/req",
            "extra": "requests=36536 minor_gcs=237 major_gcs=21"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 47.33,
            "unit": "words/req",
            "extra": "requests=36536 minor_gcs=237 major_gcs=21"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 299357,
            "unit": "instr/req",
            "extra": "requests=8846 minor_gcs=326 major_gcs=163"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1577.6,
            "unit": "words/req",
            "extra": "requests=8846 minor_gcs=326 major_gcs=163"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 118.49,
            "unit": "words/req",
            "extra": "requests=8846 minor_gcs=326 major_gcs=163"
          }
        ]
      },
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
          "id": "8f7564381501c4ba4896e39b9c9c2f054cdd28e0",
          "message": "Merge pull request #63 from davesnx/t-eio-accept-flake\n\nAccept-error tests report the child's exit and stderr on failure",
          "timestamp": "2026-12-02T11:46:02+01:00",
          "tree_id": "25fb29e8b7eff2405f4c546a0a8f4b37dfbfe0bf",
          "url": "https://github.com/davesnx/ache/commit/8f7564381501c4ba4896e39b9c9c2f054cdd28e0"
        },
        "date": 1796208842780,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13877,
            "unit": "instr/req",
            "extra": "requests=119321 minor_gcs=322 major_gcs=31"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 673.1,
            "unit": "words/req",
            "extra": "requests=119321 minor_gcs=322 major_gcs=31"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.16,
            "unit": "words/req",
            "extra": "requests=119321 minor_gcs=322 major_gcs=31"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 35999,
            "unit": "instr/req",
            "extra": "requests=44204 minor_gcs=351 major_gcs=97"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1558.6,
            "unit": "words/req",
            "extra": "requests=44204 minor_gcs=351 major_gcs=97"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 138.19,
            "unit": "words/req",
            "extra": "requests=44204 minor_gcs=351 major_gcs=97"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22073,
            "unit": "instr/req",
            "extra": "requests=89042 minor_gcs=304 major_gcs=30"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 850,
            "unit": "words/req",
            "extra": "requests=89042 minor_gcs=304 major_gcs=30"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.59,
            "unit": "words/req",
            "extra": "requests=89042 minor_gcs=304 major_gcs=30"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 125252,
            "unit": "instr/req",
            "extra": "requests=14790 minor_gcs=444 major_gcs=59"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7346.4,
            "unit": "words/req",
            "extra": "requests=14790 minor_gcs=444 major_gcs=59"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 315.94,
            "unit": "words/req",
            "extra": "requests=14790 minor_gcs=444 major_gcs=59"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 347781,
            "unit": "instr/req",
            "extra": "requests=5127 minor_gcs=271 major_gcs=104"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7326.5,
            "unit": "words/req",
            "extra": "requests=5127 minor_gcs=271 major_gcs=104"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 411,
            "unit": "words/req",
            "extra": "requests=5127 minor_gcs=271 major_gcs=104"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 13992,
            "unit": "instr/req",
            "extra": "requests=112704 minor_gcs=175 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=112704 minor_gcs=175 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 6.01,
            "unit": "words/req",
            "extra": "requests=112704 minor_gcs=175 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53534,
            "unit": "instr/req",
            "extra": "requests=21093 minor_gcs=228 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.1,
            "unit": "words/req",
            "extra": "requests=21093 minor_gcs=228 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 54.42,
            "unit": "words/req",
            "extra": "requests=21093 minor_gcs=228 major_gcs=17"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22097,
            "unit": "instr/req",
            "extra": "requests=91808 minor_gcs=207 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=91808 minor_gcs=207 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.86,
            "unit": "words/req",
            "extra": "requests=91808 minor_gcs=207 major_gcs=9"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95578,
            "unit": "instr/req",
            "extra": "requests=17664 minor_gcs=190 major_gcs=19"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2664.1,
            "unit": "words/req",
            "extra": "requests=17664 minor_gcs=190 major_gcs=19"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 92.21,
            "unit": "words/req",
            "extra": "requests=17664 minor_gcs=190 major_gcs=19"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 334080,
            "unit": "instr/req",
            "extra": "requests=5334 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2549.4,
            "unit": "words/req",
            "extra": "requests=5334 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.41,
            "unit": "words/req",
            "extra": "requests=5334 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21690,
            "unit": "instr/req",
            "extra": "requests=63033 minor_gcs=176 major_gcs=14"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 699.8,
            "unit": "words/req",
            "extra": "requests=63033 minor_gcs=176 major_gcs=14"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.02,
            "unit": "words/req",
            "extra": "requests=63033 minor_gcs=176 major_gcs=14"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 44597,
            "unit": "instr/req",
            "extra": "requests=29567 minor_gcs=286 major_gcs=14"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2472.5,
            "unit": "words/req",
            "extra": "requests=29567 minor_gcs=286 major_gcs=14"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 33.34,
            "unit": "words/req",
            "extra": "requests=29567 minor_gcs=286 major_gcs=14"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 29958,
            "unit": "instr/req",
            "extra": "requests=54264 minor_gcs=189 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 876.8,
            "unit": "words/req",
            "extra": "requests=54264 minor_gcs=189 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 23.81,
            "unit": "words/req",
            "extra": "requests=54264 minor_gcs=189 major_gcs=16"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67665,
            "unit": "instr/req",
            "extra": "requests=23752 minor_gcs=151 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1610.8,
            "unit": "words/req",
            "extra": "requests=23752 minor_gcs=151 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 42.54,
            "unit": "words/req",
            "extra": "requests=23752 minor_gcs=151 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300031,
            "unit": "instr/req",
            "extra": "requests=5821 minor_gcs=220 major_gcs=110"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1582.4,
            "unit": "words/req",
            "extra": "requests=5821 minor_gcs=220 major_gcs=110"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 122.25,
            "unit": "words/req",
            "extra": "requests=5821 minor_gcs=220 major_gcs=110"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "dsnxmoreno@gmail.com",
            "name": "David Sancho Moreno",
            "username": "davesnx"
          },
          "committer": {
            "email": "dsnxmoreno@gmail.com",
            "name": "David Sancho Moreno",
            "username": "davesnx"
          },
          "distinct": true,
          "id": "d777341b4d5671dbc69f7f0a7d0e67353606e5ef",
          "message": "A response head whose length wraps takes the checked path; cost.sh fails when perf record or the callgrind copy fails\n\nFollow-up to the CodeRabbit comments on #61. Encoder.reserve returns -1 for a negative length, and Serialize keeps the summed field length at min_int once it wraps, so where int is 31 bits a head over 1 GiB is written by the old, checked writer instead of past the reserved space (+6 instructions per response in core_bench, words equal). cost.sh rejects a PERF_PERIOD that is not a positive integer, fails when the background perf record fails, creates CALLGRIND_OUT and fails when the dump copy fails.",
          "timestamp": "2026-12-02T10:55:23Z",
          "tree_id": "78af2d74e24b147d3c458f08830c0601459aa71c",
          "url": "https://github.com/davesnx/ache/commit/d777341b4d5671dbc69f7f0a7d0e67353606e5ef"
        },
        "date": 1796209391421,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13855,
            "unit": "instr/req",
            "extra": "requests=86435 minor_gcs=233 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 673,
            "unit": "words/req",
            "extra": "requests=86435 minor_gcs=233 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.09,
            "unit": "words/req",
            "extra": "requests=86435 minor_gcs=233 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 35974,
            "unit": "instr/req",
            "extra": "requests=35915 minor_gcs=285 major_gcs=79"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1560.8,
            "unit": "words/req",
            "extra": "requests=35915 minor_gcs=285 major_gcs=79"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 137.97,
            "unit": "words/req",
            "extra": "requests=35915 minor_gcs=285 major_gcs=79"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22086,
            "unit": "instr/req",
            "extra": "requests=67975 minor_gcs=232 major_gcs=23"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 849.9,
            "unit": "words/req",
            "extra": "requests=67975 minor_gcs=232 major_gcs=23"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.63,
            "unit": "words/req",
            "extra": "requests=67975 minor_gcs=232 major_gcs=23"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 125905,
            "unit": "instr/req",
            "extra": "requests=11594 minor_gcs=349 major_gcs=46"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7367.8,
            "unit": "words/req",
            "extra": "requests=11594 minor_gcs=349 major_gcs=46"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 318.57,
            "unit": "words/req",
            "extra": "requests=11594 minor_gcs=349 major_gcs=46"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 342013,
            "unit": "instr/req",
            "extra": "requests=4043 minor_gcs=202 major_gcs=83"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7226.7,
            "unit": "words/req",
            "extra": "requests=4043 minor_gcs=202 major_gcs=83"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 377.26,
            "unit": "words/req",
            "extra": "requests=4043 minor_gcs=202 major_gcs=83"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 13989,
            "unit": "instr/req",
            "extra": "requests=92930 minor_gcs=144 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=92930 minor_gcs=144 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 5.98,
            "unit": "words/req",
            "extra": "requests=92930 minor_gcs=144 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53546,
            "unit": "instr/req",
            "extra": "requests=20855 minor_gcs=226 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.1,
            "unit": "words/req",
            "extra": "requests=20855 minor_gcs=226 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 54.64,
            "unit": "words/req",
            "extra": "requests=20855 minor_gcs=226 major_gcs=17"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22095,
            "unit": "instr/req",
            "extra": "requests=72512 minor_gcs=163 major_gcs=7"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=72512 minor_gcs=163 major_gcs=7"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.74,
            "unit": "words/req",
            "extra": "requests=72512 minor_gcs=163 major_gcs=7"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95443,
            "unit": "instr/req",
            "extra": "requests=14473 minor_gcs=154 major_gcs=15"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2663.6,
            "unit": "words/req",
            "extra": "requests=14473 minor_gcs=154 major_gcs=15"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.09,
            "unit": "words/req",
            "extra": "requests=14473 minor_gcs=154 major_gcs=15"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 334539,
            "unit": "instr/req",
            "extra": "requests=4265 minor_gcs=156 major_gcs=78"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2550.8,
            "unit": "words/req",
            "extra": "requests=4265 minor_gcs=156 major_gcs=78"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.94,
            "unit": "words/req",
            "extra": "requests=4265 minor_gcs=156 major_gcs=78"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21713,
            "unit": "instr/req",
            "extra": "requests=52830 minor_gcs=147 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 700,
            "unit": "words/req",
            "extra": "requests=52830 minor_gcs=147 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.03,
            "unit": "words/req",
            "extra": "requests=52830 minor_gcs=147 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 44608,
            "unit": "instr/req",
            "extra": "requests=28931 minor_gcs=279 major_gcs=14"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2472.5,
            "unit": "words/req",
            "extra": "requests=28931 minor_gcs=279 major_gcs=14"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 33.35,
            "unit": "words/req",
            "extra": "requests=28931 minor_gcs=279 major_gcs=14"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 29946,
            "unit": "instr/req",
            "extra": "requests=44584 minor_gcs=156 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 877.1,
            "unit": "words/req",
            "extra": "requests=44584 minor_gcs=156 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.03,
            "unit": "words/req",
            "extra": "requests=44584 minor_gcs=156 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67887,
            "unit": "instr/req",
            "extra": "requests=18554 minor_gcs=119 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1611.9,
            "unit": "words/req",
            "extra": "requests=18554 minor_gcs=119 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.45,
            "unit": "words/req",
            "extra": "requests=18554 minor_gcs=119 major_gcs=10"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300541,
            "unit": "instr/req",
            "extra": "requests=4632 minor_gcs=178 major_gcs=89"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1585.4,
            "unit": "words/req",
            "extra": "requests=4632 minor_gcs=178 major_gcs=89"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 124.68,
            "unit": "words/req",
            "extra": "requests=4632 minor_gcs=178 major_gcs=89"
          }
        ]
      },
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
          "id": "9c54a339d4da7680d4ea67b81b0cc6c7243516c1",
          "message": "Merge pull request #62 from davesnx/t-halve-step4\n\nFewer lines: nine covered lib tests removed, adapter cold-path code written once",
          "timestamp": "2026-12-02T12:32:19+01:00",
          "tree_id": "8e18e16212f04b8d3cfc221888d589373d72bb09",
          "url": "https://github.com/davesnx/ache/commit/9c54a339d4da7680d4ea67b81b0cc6c7243516c1"
        },
        "date": 1796211583053,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13882,
            "unit": "instr/req",
            "extra": "requests=109769 minor_gcs=296 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 672.9,
            "unit": "words/req",
            "extra": "requests=109769 minor_gcs=296 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.12,
            "unit": "words/req",
            "extra": "requests=109769 minor_gcs=296 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36129,
            "unit": "instr/req",
            "extra": "requests=40656 minor_gcs=324 major_gcs=90"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1561.3,
            "unit": "words/req",
            "extra": "requests=40656 minor_gcs=324 major_gcs=90"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 139,
            "unit": "words/req",
            "extra": "requests=40656 minor_gcs=324 major_gcs=90"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22056,
            "unit": "instr/req",
            "extra": "requests=85848 minor_gcs=293 major_gcs=28"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 849.8,
            "unit": "words/req",
            "extra": "requests=85848 minor_gcs=293 major_gcs=28"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.56,
            "unit": "words/req",
            "extra": "requests=85848 minor_gcs=293 major_gcs=28"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 125354,
            "unit": "instr/req",
            "extra": "requests=13777 minor_gcs=413 major_gcs=55"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7341.6,
            "unit": "words/req",
            "extra": "requests=13777 minor_gcs=413 major_gcs=55"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 316.23,
            "unit": "words/req",
            "extra": "requests=13777 minor_gcs=413 major_gcs=55"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 338087,
            "unit": "instr/req",
            "extra": "requests=4860 minor_gcs=231 major_gcs=98"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7217.3,
            "unit": "words/req",
            "extra": "requests=4860 minor_gcs=231 major_gcs=98"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 343.18,
            "unit": "words/req",
            "extra": "requests=4860 minor_gcs=231 major_gcs=98"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 13992,
            "unit": "instr/req",
            "extra": "requests=112672 minor_gcs=175 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=112672 minor_gcs=175 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 5.98,
            "unit": "words/req",
            "extra": "requests=112672 minor_gcs=175 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53058,
            "unit": "instr/req",
            "extra": "requests=25494 minor_gcs=275 major_gcs=18"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.1,
            "unit": "words/req",
            "extra": "requests=25494 minor_gcs=275 major_gcs=18"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 49.09,
            "unit": "words/req",
            "extra": "requests=25494 minor_gcs=275 major_gcs=18"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22090,
            "unit": "instr/req",
            "extra": "requests=85314 minor_gcs=191 major_gcs=8"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=85314 minor_gcs=191 major_gcs=8"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.77,
            "unit": "words/req",
            "extra": "requests=85314 minor_gcs=191 major_gcs=8"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95539,
            "unit": "instr/req",
            "extra": "requests=17255 minor_gcs=185 major_gcs=18"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2665.4,
            "unit": "words/req",
            "extra": "requests=17255 minor_gcs=185 major_gcs=18"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.77,
            "unit": "words/req",
            "extra": "requests=17255 minor_gcs=185 major_gcs=18"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 333877,
            "unit": "instr/req",
            "extra": "requests=5085 minor_gcs=185 major_gcs=93"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2547.1,
            "unit": "words/req",
            "extra": "requests=5085 minor_gcs=185 major_gcs=93"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.28,
            "unit": "words/req",
            "extra": "requests=5085 minor_gcs=185 major_gcs=93"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21691,
            "unit": "instr/req",
            "extra": "requests=67174 minor_gcs=186 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 700,
            "unit": "words/req",
            "extra": "requests=67174 minor_gcs=186 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 18.92,
            "unit": "words/req",
            "extra": "requests=67174 minor_gcs=186 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 44777,
            "unit": "instr/req",
            "extra": "requests=35888 minor_gcs=347 major_gcs=18"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2472.5,
            "unit": "words/req",
            "extra": "requests=35888 minor_gcs=347 major_gcs=18"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 36.83,
            "unit": "words/req",
            "extra": "requests=35888 minor_gcs=347 major_gcs=18"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 29918,
            "unit": "instr/req",
            "extra": "requests=57485 minor_gcs=200 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 876.8,
            "unit": "words/req",
            "extra": "requests=57485 minor_gcs=200 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 23.77,
            "unit": "words/req",
            "extra": "requests=57485 minor_gcs=200 major_gcs=16"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67739,
            "unit": "instr/req",
            "extra": "requests=24461 minor_gcs=157 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1612,
            "unit": "words/req",
            "extra": "requests=24461 minor_gcs=157 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.42,
            "unit": "words/req",
            "extra": "requests=24461 minor_gcs=157 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300357,
            "unit": "instr/req",
            "extra": "requests=5652 minor_gcs=214 major_gcs=107"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1582.6,
            "unit": "words/req",
            "extra": "requests=5652 minor_gcs=214 major_gcs=107"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 122.82,
            "unit": "words/req",
            "extra": "requests=5652 minor_gcs=214 major_gcs=107"
          }
        ]
      },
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
          "id": "810ba6df4e2dd3c5fc935bd8dc310b7f7717809b",
          "message": "Merge pull request #64 from davesnx/t-miou-listening-timeout\n\nmiou accept-error test: read the listening line inside the timeout",
          "timestamp": "2026-12-02T12:59:51+01:00",
          "tree_id": "9bab5d57a4db35fa121ff3ad2ffff28836e2588f",
          "url": "https://github.com/davesnx/ache/commit/810ba6df4e2dd3c5fc935bd8dc310b7f7717809b"
        },
        "date": 1796213545628,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 14697,
            "unit": "instr/req",
            "extra": "requests=131234 minor_gcs=366 major_gcs=40"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 691.2,
            "unit": "words/req",
            "extra": "requests=131234 minor_gcs=366 major_gcs=40"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 23.7,
            "unit": "words/req",
            "extra": "requests=131234 minor_gcs=366 major_gcs=40"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36008,
            "unit": "instr/req",
            "extra": "requests=56749 minor_gcs=454 major_gcs=125"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1556.6,
            "unit": "words/req",
            "extra": "requests=56749 minor_gcs=454 major_gcs=125"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 137.93,
            "unit": "words/req",
            "extra": "requests=56749 minor_gcs=454 major_gcs=125"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22998,
            "unit": "instr/req",
            "extra": "requests=100559 minor_gcs=353 major_gcs=39"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 869,
            "unit": "words/req",
            "extra": "requests=100559 minor_gcs=353 major_gcs=39"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 30.25,
            "unit": "words/req",
            "extra": "requests=100559 minor_gcs=353 major_gcs=39"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 127094,
            "unit": "instr/req",
            "extra": "requests=18774 minor_gcs=567 major_gcs=76"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7388.2,
            "unit": "words/req",
            "extra": "requests=18774 minor_gcs=567 major_gcs=76"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 323.45,
            "unit": "words/req",
            "extra": "requests=18774 minor_gcs=567 major_gcs=76"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 342044,
            "unit": "instr/req",
            "extra": "requests=6757 minor_gcs=335 major_gcs=137"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7283.2,
            "unit": "words/req",
            "extra": "requests=6757 minor_gcs=335 major_gcs=137"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 361.06,
            "unit": "words/req",
            "extra": "requests=6757 minor_gcs=335 major_gcs=137"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 13973,
            "unit": "instr/req",
            "extra": "requests=147897 minor_gcs=230 major_gcs=10"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=147897 minor_gcs=230 major_gcs=10"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 5.79,
            "unit": "words/req",
            "extra": "requests=147897 minor_gcs=230 major_gcs=10"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53465,
            "unit": "instr/req",
            "extra": "requests=25728 minor_gcs=278 major_gcs=20"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.2,
            "unit": "words/req",
            "extra": "requests=25728 minor_gcs=278 major_gcs=20"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 54.5,
            "unit": "words/req",
            "extra": "requests=25728 minor_gcs=278 major_gcs=20"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22057,
            "unit": "instr/req",
            "extra": "requests=112487 minor_gcs=253 major_gcs=11"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=112487 minor_gcs=253 major_gcs=11"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.47,
            "unit": "words/req",
            "extra": "requests=112487 minor_gcs=253 major_gcs=11"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95477,
            "unit": "instr/req",
            "extra": "requests=24239 minor_gcs=259 major_gcs=25"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2664.4,
            "unit": "words/req",
            "extra": "requests=24239 minor_gcs=259 major_gcs=25"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.6,
            "unit": "words/req",
            "extra": "requests=24239 minor_gcs=259 major_gcs=25"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 333635,
            "unit": "instr/req",
            "extra": "requests=6861 minor_gcs=248 major_gcs=124"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2549.2,
            "unit": "words/req",
            "extra": "requests=6861 minor_gcs=248 major_gcs=124"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.07,
            "unit": "words/req",
            "extra": "requests=6861 minor_gcs=248 major_gcs=124"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21947,
            "unit": "instr/req",
            "extra": "requests=87256 minor_gcs=246 major_gcs=21"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 705.4,
            "unit": "words/req",
            "extra": "requests=87256 minor_gcs=246 major_gcs=21"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 20.23,
            "unit": "words/req",
            "extra": "requests=87256 minor_gcs=246 major_gcs=21"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 44575,
            "unit": "instr/req",
            "extra": "requests=37440 minor_gcs=362 major_gcs=17"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2472.5,
            "unit": "words/req",
            "extra": "requests=37440 minor_gcs=362 major_gcs=17"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 33.33,
            "unit": "words/req",
            "extra": "requests=37440 minor_gcs=362 major_gcs=17"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 30174,
            "unit": "instr/req",
            "extra": "requests=73550 minor_gcs=259 major_gcs=22"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 882.2,
            "unit": "words/req",
            "extra": "requests=73550 minor_gcs=259 major_gcs=22"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 25.17,
            "unit": "words/req",
            "extra": "requests=73550 minor_gcs=259 major_gcs=22"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 68022,
            "unit": "instr/req",
            "extra": "requests=31748 minor_gcs=204 major_gcs=17"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1618.3,
            "unit": "words/req",
            "extra": "requests=31748 minor_gcs=204 major_gcs=17"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 45.21,
            "unit": "words/req",
            "extra": "requests=31748 minor_gcs=204 major_gcs=17"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 299929,
            "unit": "instr/req",
            "extra": "requests=7384 minor_gcs=275 major_gcs=137"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1579.4,
            "unit": "words/req",
            "extra": "requests=7384 minor_gcs=275 major_gcs=137"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 120.54,
            "unit": "words/req",
            "extra": "requests=7384 minor_gcs=275 major_gcs=137"
          }
        ]
      },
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
          "id": "eca6f90cb29999b6eee27f728ab94130e7900e4c",
          "message": "Merge pull request #66 from davesnx/t-ocaml-tls-pin",
          "timestamp": "2026-12-02T13:07:25+01:00",
          "tree_id": "2833e43d4b72743b7aa52feea912ba747fc043c1",
          "url": "https://github.com/davesnx/ache/commit/eca6f90cb29999b6eee27f728ab94130e7900e4c"
        },
        "date": 1796213766688,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13881,
            "unit": "instr/req",
            "extra": "requests=109034 minor_gcs=295 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 672.9,
            "unit": "words/req",
            "extra": "requests=109034 minor_gcs=295 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.19,
            "unit": "words/req",
            "extra": "requests=109034 minor_gcs=295 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 35977,
            "unit": "instr/req",
            "extra": "requests=43388 minor_gcs=345 major_gcs=96"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1557.8,
            "unit": "words/req",
            "extra": "requests=43388 minor_gcs=345 major_gcs=96"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 137.79,
            "unit": "words/req",
            "extra": "requests=43388 minor_gcs=345 major_gcs=96"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22077,
            "unit": "instr/req",
            "extra": "requests=86062 minor_gcs=294 major_gcs=29"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 849.9,
            "unit": "words/req",
            "extra": "requests=86062 minor_gcs=294 major_gcs=29"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.62,
            "unit": "words/req",
            "extra": "requests=86062 minor_gcs=294 major_gcs=29"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 125631,
            "unit": "instr/req",
            "extra": "requests=14022 minor_gcs=422 major_gcs=56"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7350.1,
            "unit": "words/req",
            "extra": "requests=14022 minor_gcs=422 major_gcs=56"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 318.09,
            "unit": "words/req",
            "extra": "requests=14022 minor_gcs=422 major_gcs=56"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 346301,
            "unit": "instr/req",
            "extra": "requests=5072 minor_gcs=264 major_gcs=102"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7316.8,
            "unit": "words/req",
            "extra": "requests=5072 minor_gcs=264 major_gcs=102"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 404.35,
            "unit": "words/req",
            "extra": "requests=5072 minor_gcs=264 major_gcs=102"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 13998,
            "unit": "instr/req",
            "extra": "requests=112640 minor_gcs=175 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=112640 minor_gcs=175 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 6,
            "unit": "words/req",
            "extra": "requests=112640 minor_gcs=175 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53519,
            "unit": "instr/req",
            "extra": "requests=21384 minor_gcs=231 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.1,
            "unit": "words/req",
            "extra": "requests=21384 minor_gcs=231 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 54.47,
            "unit": "words/req",
            "extra": "requests=21384 minor_gcs=231 major_gcs=17"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22099,
            "unit": "instr/req",
            "extra": "requests=90430 minor_gcs=203 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=90430 minor_gcs=203 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.74,
            "unit": "words/req",
            "extra": "requests=90430 minor_gcs=203 major_gcs=9"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95547,
            "unit": "instr/req",
            "extra": "requests=17124 minor_gcs=183 major_gcs=18"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2665.1,
            "unit": "words/req",
            "extra": "requests=17124 minor_gcs=183 major_gcs=18"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.73,
            "unit": "words/req",
            "extra": "requests=17124 minor_gcs=183 major_gcs=18"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 334378,
            "unit": "instr/req",
            "extra": "requests=5262 minor_gcs=192 major_gcs=96"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2548.6,
            "unit": "words/req",
            "extra": "requests=5262 minor_gcs=192 major_gcs=96"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 92.12,
            "unit": "words/req",
            "extra": "requests=5262 minor_gcs=192 major_gcs=96"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21689,
            "unit": "instr/req",
            "extra": "requests=62804 minor_gcs=174 major_gcs=14"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 699.9,
            "unit": "words/req",
            "extra": "requests=62804 minor_gcs=174 major_gcs=14"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 18.9,
            "unit": "words/req",
            "extra": "requests=62804 minor_gcs=174 major_gcs=14"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 44836,
            "unit": "instr/req",
            "extra": "requests=29858 minor_gcs=289 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2472.5,
            "unit": "words/req",
            "extra": "requests=29858 minor_gcs=289 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 36.83,
            "unit": "words/req",
            "extra": "requests=29858 minor_gcs=289 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 29910,
            "unit": "instr/req",
            "extra": "requests=52801 minor_gcs=184 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 876.8,
            "unit": "words/req",
            "extra": "requests=52801 minor_gcs=184 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 23.8,
            "unit": "words/req",
            "extra": "requests=52801 minor_gcs=184 major_gcs=15"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 68131,
            "unit": "instr/req",
            "extra": "requests=23967 minor_gcs=154 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1617.6,
            "unit": "words/req",
            "extra": "requests=23967 minor_gcs=154 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 45.2,
            "unit": "words/req",
            "extra": "requests=23967 minor_gcs=154 major_gcs=13"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300322,
            "unit": "instr/req",
            "extra": "requests=5753 minor_gcs=218 major_gcs=109"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1582.5,
            "unit": "words/req",
            "extra": "requests=5753 minor_gcs=218 major_gcs=109"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 122.84,
            "unit": "words/req",
            "extra": "requests=5753 minor_gcs=218 major_gcs=109"
          }
        ]
      },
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
          "id": "966bc0465a56ed8bcff3a93296ac12a6e386f2d0",
          "message": "Merge pull request #67 from davesnx/t-bench-read3\n\ncore_bench: get_browser_head_read3, a handler that reads three request headers",
          "timestamp": "2026-12-02T15:23:26+01:00",
          "tree_id": "4be818b19f3d1d0c149c440a97a603fe7d228dab",
          "url": "https://github.com/davesnx/ache/commit/966bc0465a56ed8bcff3a93296ac12a6e386f2d0"
        },
        "date": 1796221886778,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13853,
            "unit": "instr/req",
            "extra": "requests=115185 minor_gcs=310 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 672.8,
            "unit": "words/req",
            "extra": "requests=115185 minor_gcs=310 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.05,
            "unit": "words/req",
            "extra": "requests=115185 minor_gcs=310 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36048,
            "unit": "instr/req",
            "extra": "requests=42303 minor_gcs=333 major_gcs=93"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1562,
            "unit": "words/req",
            "extra": "requests=42303 minor_gcs=333 major_gcs=93"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 138.14,
            "unit": "words/req",
            "extra": "requests=42303 minor_gcs=333 major_gcs=93"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22067,
            "unit": "instr/req",
            "extra": "requests=90252 minor_gcs=308 major_gcs=30"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 850,
            "unit": "words/req",
            "extra": "requests=90252 minor_gcs=308 major_gcs=30"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.58,
            "unit": "words/req",
            "extra": "requests=90252 minor_gcs=308 major_gcs=30"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 125106,
            "unit": "instr/req",
            "extra": "requests=14197 minor_gcs=425 major_gcs=56"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7339.2,
            "unit": "words/req",
            "extra": "requests=14197 minor_gcs=425 major_gcs=56"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 315.62,
            "unit": "words/req",
            "extra": "requests=14197 minor_gcs=425 major_gcs=56"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 342142,
            "unit": "instr/req",
            "extra": "requests=5041 minor_gcs=247 major_gcs=102"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7252,
            "unit": "words/req",
            "extra": "requests=5041 minor_gcs=247 major_gcs=102"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 374.01,
            "unit": "words/req",
            "extra": "requests=5041 minor_gcs=247 major_gcs=102"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 13996,
            "unit": "instr/req",
            "extra": "requests=111714 minor_gcs=173 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=111714 minor_gcs=173 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 5.97,
            "unit": "words/req",
            "extra": "requests=111714 minor_gcs=173 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53499,
            "unit": "instr/req",
            "extra": "requests=25619 minor_gcs=277 major_gcs=20"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.1,
            "unit": "words/req",
            "extra": "requests=25619 minor_gcs=277 major_gcs=20"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 54.5,
            "unit": "words/req",
            "extra": "requests=25619 minor_gcs=277 major_gcs=20"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22086,
            "unit": "instr/req",
            "extra": "requests=92316 minor_gcs=207 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=92316 minor_gcs=207 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.74,
            "unit": "words/req",
            "extra": "requests=92316 minor_gcs=207 major_gcs=9"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95473,
            "unit": "instr/req",
            "extra": "requests=18175 minor_gcs=194 major_gcs=19"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2664.6,
            "unit": "words/req",
            "extra": "requests=18175 minor_gcs=194 major_gcs=19"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.42,
            "unit": "words/req",
            "extra": "requests=18175 minor_gcs=194 major_gcs=19"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 333826,
            "unit": "instr/req",
            "extra": "requests=5298 minor_gcs=192 major_gcs=96"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2550.9,
            "unit": "words/req",
            "extra": "requests=5298 minor_gcs=192 major_gcs=96"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.24,
            "unit": "words/req",
            "extra": "requests=5298 minor_gcs=192 major_gcs=96"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21709,
            "unit": "instr/req",
            "extra": "requests=68795 minor_gcs=192 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 699.9,
            "unit": "words/req",
            "extra": "requests=68795 minor_gcs=192 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.03,
            "unit": "words/req",
            "extra": "requests=68795 minor_gcs=192 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 44592,
            "unit": "instr/req",
            "extra": "requests=35681 minor_gcs=345 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2472.5,
            "unit": "words/req",
            "extra": "requests=35681 minor_gcs=345 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 33.34,
            "unit": "words/req",
            "extra": "requests=35681 minor_gcs=345 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 29911,
            "unit": "instr/req",
            "extra": "requests=58390 minor_gcs=204 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 876.9,
            "unit": "words/req",
            "extra": "requests=58390 minor_gcs=204 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 23.88,
            "unit": "words/req",
            "extra": "requests=58390 minor_gcs=204 major_gcs=16"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67769,
            "unit": "instr/req",
            "extra": "requests=24509 minor_gcs=157 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1612.1,
            "unit": "words/req",
            "extra": "requests=24509 minor_gcs=157 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.31,
            "unit": "words/req",
            "extra": "requests=24509 minor_gcs=157 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300237,
            "unit": "instr/req",
            "extra": "requests=5516 minor_gcs=208 major_gcs=104"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1583.1,
            "unit": "words/req",
            "extra": "requests=5516 minor_gcs=208 major_gcs=104"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 122.31,
            "unit": "words/req",
            "extra": "requests=5516 minor_gcs=208 major_gcs=104"
          }
        ]
      },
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
          "id": "44e4d24f6056a5be2daeb51bfc59935b1998c46f",
          "message": "Merge pull request #68 from davesnx/t-headers-lookup\n\nHeaders lookups skip fields of another name length before comparing",
          "timestamp": "2026-12-02T15:23:39+01:00",
          "tree_id": "6621802022020032b6e002195689638dde71fc06",
          "url": "https://github.com/davesnx/ache/commit/44e4d24f6056a5be2daeb51bfc59935b1998c46f"
        },
        "date": 1796221874007,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13921,
            "unit": "instr/req",
            "extra": "requests=116372 minor_gcs=314 major_gcs=30"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 673,
            "unit": "words/req",
            "extra": "requests=116372 minor_gcs=314 major_gcs=30"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.15,
            "unit": "words/req",
            "extra": "requests=116372 minor_gcs=314 major_gcs=30"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36213,
            "unit": "instr/req",
            "extra": "requests=43082 minor_gcs=342 major_gcs=96"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1561.8,
            "unit": "words/req",
            "extra": "requests=43082 minor_gcs=342 major_gcs=96"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 139.47,
            "unit": "words/req",
            "extra": "requests=43082 minor_gcs=342 major_gcs=96"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22100,
            "unit": "instr/req",
            "extra": "requests=88961 minor_gcs=303 major_gcs=30"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 849.8,
            "unit": "words/req",
            "extra": "requests=88961 minor_gcs=303 major_gcs=30"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.51,
            "unit": "words/req",
            "extra": "requests=88961 minor_gcs=303 major_gcs=30"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 125351,
            "unit": "instr/req",
            "extra": "requests=14800 minor_gcs=444 major_gcs=59"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7343.2,
            "unit": "words/req",
            "extra": "requests=14800 minor_gcs=444 major_gcs=59"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 316.25,
            "unit": "words/req",
            "extra": "requests=14800 minor_gcs=444 major_gcs=59"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 341897,
            "unit": "instr/req",
            "extra": "requests=5020 minor_gcs=238 major_gcs=101"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7258.3,
            "unit": "words/req",
            "extra": "requests=5020 minor_gcs=238 major_gcs=101"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 368.49,
            "unit": "words/req",
            "extra": "requests=5020 minor_gcs=238 major_gcs=101"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14029,
            "unit": "instr/req",
            "extra": "requests=112770 minor_gcs=175 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=112770 minor_gcs=175 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 5.98,
            "unit": "words/req",
            "extra": "requests=112770 minor_gcs=175 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53549,
            "unit": "instr/req",
            "extra": "requests=25546 minor_gcs=276 major_gcs=20"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.1,
            "unit": "words/req",
            "extra": "requests=25546 minor_gcs=276 major_gcs=20"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 54.42,
            "unit": "words/req",
            "extra": "requests=25546 minor_gcs=276 major_gcs=20"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22125,
            "unit": "instr/req",
            "extra": "requests=91231 minor_gcs=205 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=91231 minor_gcs=205 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.74,
            "unit": "words/req",
            "extra": "requests=91231 minor_gcs=205 major_gcs=9"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95467,
            "unit": "instr/req",
            "extra": "requests=17314 minor_gcs=185 major_gcs=18"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2665.4,
            "unit": "words/req",
            "extra": "requests=17314 minor_gcs=185 major_gcs=18"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.03,
            "unit": "words/req",
            "extra": "requests=17314 minor_gcs=185 major_gcs=18"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 334018,
            "unit": "instr/req",
            "extra": "requests=5273 minor_gcs=192 major_gcs=96"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2548.2,
            "unit": "words/req",
            "extra": "requests=5273 minor_gcs=192 major_gcs=96"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.5,
            "unit": "words/req",
            "extra": "requests=5273 minor_gcs=192 major_gcs=96"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21734,
            "unit": "instr/req",
            "extra": "requests=67825 minor_gcs=189 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 700,
            "unit": "words/req",
            "extra": "requests=67825 minor_gcs=189 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.01,
            "unit": "words/req",
            "extra": "requests=67825 minor_gcs=189 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 44644,
            "unit": "instr/req",
            "extra": "requests=35741 minor_gcs=346 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2472.5,
            "unit": "words/req",
            "extra": "requests=35741 minor_gcs=346 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 33.38,
            "unit": "words/req",
            "extra": "requests=35741 minor_gcs=346 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 29959,
            "unit": "instr/req",
            "extra": "requests=57744 minor_gcs=201 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 877,
            "unit": "words/req",
            "extra": "requests=57744 minor_gcs=201 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 23.8,
            "unit": "words/req",
            "extra": "requests=57744 minor_gcs=201 major_gcs=16"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67765,
            "unit": "instr/req",
            "extra": "requests=24367 minor_gcs=156 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1611.9,
            "unit": "words/req",
            "extra": "requests=24367 minor_gcs=156 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.29,
            "unit": "words/req",
            "extra": "requests=24367 minor_gcs=156 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 300031,
            "unit": "instr/req",
            "extra": "requests=5597 minor_gcs=211 major_gcs=106"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1582.7,
            "unit": "words/req",
            "extra": "requests=5597 minor_gcs=211 major_gcs=106"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 121.64,
            "unit": "words/req",
            "extra": "requests=5597 minor_gcs=211 major_gcs=106"
          }
        ]
      },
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
          "id": "2013b956fdef7d43e6c821244569636643f15a37",
          "message": "Merge pull request #70 from davesnx/t-tls-dead-after-alert\n\nTLS: send no record after a fatal alert (lwt, miou; all clients)",
          "timestamp": "2026-12-02T15:50:01+01:00",
          "tree_id": "341acf3aade7af87487f245d44ee59227d2a732c",
          "url": "https://github.com/davesnx/ache/commit/2013b956fdef7d43e6c821244569636643f15a37"
        },
        "date": 1796223544353,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13950,
            "unit": "instr/req",
            "extra": "requests=165651 minor_gcs=447 major_gcs=43"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 674,
            "unit": "words/req",
            "extra": "requests=165651 minor_gcs=447 major_gcs=43"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.33,
            "unit": "words/req",
            "extra": "requests=165651 minor_gcs=447 major_gcs=43"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36038,
            "unit": "instr/req",
            "extra": "requests=68460 minor_gcs=540 major_gcs=151"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1560,
            "unit": "words/req",
            "extra": "requests=68460 minor_gcs=540 major_gcs=151"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 138.28,
            "unit": "words/req",
            "extra": "requests=68460 minor_gcs=540 major_gcs=151"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22097,
            "unit": "instr/req",
            "extra": "requests=127750 minor_gcs=435 major_gcs=42"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 850.2,
            "unit": "words/req",
            "extra": "requests=127750 minor_gcs=435 major_gcs=42"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.59,
            "unit": "words/req",
            "extra": "requests=127750 minor_gcs=435 major_gcs=42"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 125868,
            "unit": "instr/req",
            "extra": "requests=24157 minor_gcs=726 major_gcs=96"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7354.4,
            "unit": "words/req",
            "extra": "requests=24157 minor_gcs=726 major_gcs=96"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 318.41,
            "unit": "words/req",
            "extra": "requests=24157 minor_gcs=726 major_gcs=96"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 345817,
            "unit": "instr/req",
            "extra": "requests=7010 minor_gcs=370 major_gcs=142"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7301.8,
            "unit": "words/req",
            "extra": "requests=7010 minor_gcs=370 major_gcs=142"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 397.4,
            "unit": "words/req",
            "extra": "requests=7010 minor_gcs=370 major_gcs=142"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14030,
            "unit": "instr/req",
            "extra": "requests=170240 minor_gcs=264 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=170240 minor_gcs=264 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 6,
            "unit": "words/req",
            "extra": "requests=170240 minor_gcs=264 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53529,
            "unit": "instr/req",
            "extra": "requests=40286 minor_gcs=436 major_gcs=32"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.1,
            "unit": "words/req",
            "extra": "requests=40286 minor_gcs=436 major_gcs=32"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 54.23,
            "unit": "words/req",
            "extra": "requests=40286 minor_gcs=436 major_gcs=32"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22125,
            "unit": "instr/req",
            "extra": "requests=131010 minor_gcs=294 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=131010 minor_gcs=294 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.7,
            "unit": "words/req",
            "extra": "requests=131010 minor_gcs=294 major_gcs=13"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95507,
            "unit": "instr/req",
            "extra": "requests=29214 minor_gcs=313 major_gcs=31"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2664.4,
            "unit": "words/req",
            "extra": "requests=29214 minor_gcs=313 major_gcs=31"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.94,
            "unit": "words/req",
            "extra": "requests=29214 minor_gcs=313 major_gcs=31"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 333897,
            "unit": "instr/req",
            "extra": "requests=7714 minor_gcs=280 major_gcs=140"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2549.8,
            "unit": "words/req",
            "extra": "requests=7714 minor_gcs=280 major_gcs=140"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.38,
            "unit": "words/req",
            "extra": "requests=7714 minor_gcs=280 major_gcs=140"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21784,
            "unit": "instr/req",
            "extra": "requests=97572 minor_gcs=272 major_gcs=22"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 700.8,
            "unit": "words/req",
            "extra": "requests=97572 minor_gcs=272 major_gcs=22"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.26,
            "unit": "words/req",
            "extra": "requests=97572 minor_gcs=272 major_gcs=22"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 44667,
            "unit": "instr/req",
            "extra": "requests=57596 minor_gcs=557 major_gcs=27"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2472.5,
            "unit": "words/req",
            "extra": "requests=57596 minor_gcs=557 major_gcs=27"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 33.34,
            "unit": "words/req",
            "extra": "requests=57596 minor_gcs=557 major_gcs=27"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 30031,
            "unit": "instr/req",
            "extra": "requests=88625 minor_gcs=309 major_gcs=25"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 878.4,
            "unit": "words/req",
            "extra": "requests=88625 minor_gcs=309 major_gcs=25"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.32,
            "unit": "words/req",
            "extra": "requests=88625 minor_gcs=309 major_gcs=25"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 68415,
            "unit": "instr/req",
            "extra": "requests=35490 minor_gcs=230 major_gcs=20"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1622.5,
            "unit": "words/req",
            "extra": "requests=35490 minor_gcs=230 major_gcs=20"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 46.97,
            "unit": "words/req",
            "extra": "requests=35490 minor_gcs=230 major_gcs=20"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 299044,
            "unit": "instr/req",
            "extra": "requests=8110 minor_gcs=300 major_gcs=150"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1578.3,
            "unit": "words/req",
            "extra": "requests=8110 minor_gcs=300 major_gcs=150"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 119.34,
            "unit": "words/req",
            "extra": "requests=8110 minor_gcs=300 major_gcs=150"
          }
        ]
      },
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
          "id": "34f076bc41bb942e034020fe13568e6d3ad199f8",
          "message": "Merge pull request #69 from davesnx/t-tls-fresh-input\n\nTLS tests catch a reused input buffer passed to handle_tls; decision 0030",
          "timestamp": "2026-12-02T17:01:18+01:00",
          "tree_id": "6b0169245620f676d56e9a6334409d096e3580ec",
          "url": "https://github.com/davesnx/ache/commit/34f076bc41bb942e034020fe13568e6d3ad199f8"
        },
        "date": 1796227759811,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13917,
            "unit": "instr/req",
            "extra": "requests=168287 minor_gcs=454 major_gcs=44"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 673.2,
            "unit": "words/req",
            "extra": "requests=168287 minor_gcs=454 major_gcs=44"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.16,
            "unit": "words/req",
            "extra": "requests=168287 minor_gcs=454 major_gcs=44"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36104,
            "unit": "instr/req",
            "extra": "requests=68945 minor_gcs=545 major_gcs=152"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1560.4,
            "unit": "words/req",
            "extra": "requests=68945 minor_gcs=545 major_gcs=152"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 138.95,
            "unit": "words/req",
            "extra": "requests=68945 minor_gcs=545 major_gcs=152"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22097,
            "unit": "instr/req",
            "extra": "requests=127182 minor_gcs=433 major_gcs=42"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 850.1,
            "unit": "words/req",
            "extra": "requests=127182 minor_gcs=433 major_gcs=42"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.58,
            "unit": "words/req",
            "extra": "requests=127182 minor_gcs=433 major_gcs=42"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 126459,
            "unit": "instr/req",
            "extra": "requests=23978 minor_gcs=723 major_gcs=97"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7372.2,
            "unit": "words/req",
            "extra": "requests=23978 minor_gcs=723 major_gcs=97"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 320.29,
            "unit": "words/req",
            "extra": "requests=23978 minor_gcs=723 major_gcs=97"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 348015,
            "unit": "instr/req",
            "extra": "requests=7352 minor_gcs=393 major_gcs=150"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7339.3,
            "unit": "words/req",
            "extra": "requests=7352 minor_gcs=393 major_gcs=150"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 411.92,
            "unit": "words/req",
            "extra": "requests=7352 minor_gcs=393 major_gcs=150"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14041,
            "unit": "instr/req",
            "extra": "requests=171184 minor_gcs=267 major_gcs=12"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=171184 minor_gcs=267 major_gcs=12"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 6.04,
            "unit": "words/req",
            "extra": "requests=171184 minor_gcs=267 major_gcs=12"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53533,
            "unit": "instr/req",
            "extra": "requests=37988 minor_gcs=411 major_gcs=30"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730,
            "unit": "words/req",
            "extra": "requests=37988 minor_gcs=411 major_gcs=30"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 54.03,
            "unit": "words/req",
            "extra": "requests=37988 minor_gcs=411 major_gcs=30"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22122,
            "unit": "instr/req",
            "extra": "requests=132034 minor_gcs=296 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=132034 minor_gcs=296 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.71,
            "unit": "words/req",
            "extra": "requests=132034 minor_gcs=296 major_gcs=13"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95506,
            "unit": "instr/req",
            "extra": "requests=28641 minor_gcs=306 major_gcs=30"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2664.5,
            "unit": "words/req",
            "extra": "requests=28641 minor_gcs=306 major_gcs=30"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.44,
            "unit": "words/req",
            "extra": "requests=28641 minor_gcs=306 major_gcs=30"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 333821,
            "unit": "instr/req",
            "extra": "requests=7766 minor_gcs=281 major_gcs=140"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2550.7,
            "unit": "words/req",
            "extra": "requests=7766 minor_gcs=281 major_gcs=140"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.07,
            "unit": "words/req",
            "extra": "requests=7766 minor_gcs=281 major_gcs=140"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21768,
            "unit": "instr/req",
            "extra": "requests=98748 minor_gcs=275 major_gcs=22"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 700.8,
            "unit": "words/req",
            "extra": "requests=98748 minor_gcs=275 major_gcs=22"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.22,
            "unit": "words/req",
            "extra": "requests=98748 minor_gcs=275 major_gcs=22"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 44672,
            "unit": "instr/req",
            "extra": "requests=56459 minor_gcs=546 major_gcs=26"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2472.5,
            "unit": "words/req",
            "extra": "requests=56459 minor_gcs=546 major_gcs=26"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 33.34,
            "unit": "words/req",
            "extra": "requests=56459 minor_gcs=546 major_gcs=26"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 30033,
            "unit": "instr/req",
            "extra": "requests=80841 minor_gcs=282 major_gcs=23"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 878.3,
            "unit": "words/req",
            "extra": "requests=80841 minor_gcs=282 major_gcs=23"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.28,
            "unit": "words/req",
            "extra": "requests=80841 minor_gcs=282 major_gcs=23"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 68512,
            "unit": "instr/req",
            "extra": "requests=33692 minor_gcs=219 major_gcs=19"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1623.8,
            "unit": "words/req",
            "extra": "requests=33692 minor_gcs=219 major_gcs=19"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 47.39,
            "unit": "words/req",
            "extra": "requests=33692 minor_gcs=219 major_gcs=19"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 299448,
            "unit": "instr/req",
            "extra": "requests=7648 minor_gcs=284 major_gcs=142"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1579.4,
            "unit": "words/req",
            "extra": "requests=7648 minor_gcs=284 major_gcs=142"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 120.14,
            "unit": "words/req",
            "extra": "requests=7648 minor_gcs=284 major_gcs=142"
          }
        ]
      },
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
          "id": "a242cda8ffbce4dccaac27283262b61d08bf4e65",
          "message": "Merge pull request #73 from davesnx/t-vendor-tls\n\nache-tls: ocaml-tls and mirage-crypto's ciphers as ache code, faster AES-GCM, kernel TLS key export",
          "timestamp": "2026-12-02T22:37:23+01:00",
          "tree_id": "b4ffc07b37ba0c494b0296425a02c4e2346d264c",
          "url": "https://github.com/davesnx/ache/commit/a242cda8ffbce4dccaac27283262b61d08bf4e65"
        },
        "date": 1796248294010,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13905,
            "unit": "instr/req",
            "extra": "requests=95718 minor_gcs=258 major_gcs=25"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 672.8,
            "unit": "words/req",
            "extra": "requests=95718 minor_gcs=258 major_gcs=25"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.09,
            "unit": "words/req",
            "extra": "requests=95718 minor_gcs=258 major_gcs=25"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36024,
            "unit": "instr/req",
            "extra": "requests=39530 minor_gcs=313 major_gcs=88"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1558.6,
            "unit": "words/req",
            "extra": "requests=39530 minor_gcs=313 major_gcs=88"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 138,
            "unit": "words/req",
            "extra": "requests=39530 minor_gcs=313 major_gcs=88"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22072,
            "unit": "instr/req",
            "extra": "requests=73115 minor_gcs=249 major_gcs=24"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 849.7,
            "unit": "words/req",
            "extra": "requests=73115 minor_gcs=249 major_gcs=24"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.45,
            "unit": "words/req",
            "extra": "requests=73115 minor_gcs=249 major_gcs=24"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 125756,
            "unit": "instr/req",
            "extra": "requests=13801 minor_gcs=415 major_gcs=55"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7356.2,
            "unit": "words/req",
            "extra": "requests=13801 minor_gcs=415 major_gcs=55"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 317.99,
            "unit": "words/req",
            "extra": "requests=13801 minor_gcs=415 major_gcs=55"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 349745,
            "unit": "instr/req",
            "extra": "requests=4664 minor_gcs=246 major_gcs=95"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7354.6,
            "unit": "words/req",
            "extra": "requests=4664 minor_gcs=246 major_gcs=95"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 428.13,
            "unit": "words/req",
            "extra": "requests=4664 minor_gcs=246 major_gcs=95"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14050,
            "unit": "instr/req",
            "extra": "requests=105854 minor_gcs=164 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=105854 minor_gcs=164 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 5.99,
            "unit": "words/req",
            "extra": "requests=105854 minor_gcs=164 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53175,
            "unit": "instr/req",
            "extra": "requests=23144 minor_gcs=249 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.1,
            "unit": "words/req",
            "extra": "requests=23144 minor_gcs=249 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 48.92,
            "unit": "words/req",
            "extra": "requests=23144 minor_gcs=249 major_gcs=17"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22159,
            "unit": "instr/req",
            "extra": "requests=81314 minor_gcs=183 major_gcs=8"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=81314 minor_gcs=183 major_gcs=8"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.79,
            "unit": "words/req",
            "extra": "requests=81314 minor_gcs=183 major_gcs=8"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95701,
            "unit": "instr/req",
            "extra": "requests=17111 minor_gcs=183 major_gcs=18"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2664.5,
            "unit": "words/req",
            "extra": "requests=17111 minor_gcs=183 major_gcs=18"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.61,
            "unit": "words/req",
            "extra": "requests=17111 minor_gcs=183 major_gcs=18"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 334407,
            "unit": "instr/req",
            "extra": "requests=4989 minor_gcs=182 major_gcs=91"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2549,
            "unit": "words/req",
            "extra": "requests=4989 minor_gcs=182 major_gcs=91"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.85,
            "unit": "words/req",
            "extra": "requests=4989 minor_gcs=182 major_gcs=91"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21859,
            "unit": "instr/req",
            "extra": "requests=59387 minor_gcs=159 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 672.5,
            "unit": "words/req",
            "extra": "requests=59387 minor_gcs=159 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.16,
            "unit": "words/req",
            "extra": "requests=59387 minor_gcs=159 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 34166,
            "unit": "instr/req",
            "extra": "requests=36536 minor_gcs=291 major_gcs=21"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2009.5,
            "unit": "words/req",
            "extra": "requests=36536 minor_gcs=291 major_gcs=21"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 40.6,
            "unit": "words/req",
            "extra": "requests=36536 minor_gcs=291 major_gcs=21"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 30165,
            "unit": "instr/req",
            "extra": "requests=50299 minor_gcs=171 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 849.5,
            "unit": "words/req",
            "extra": "requests=50299 minor_gcs=171 major_gcs=15"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.36,
            "unit": "words/req",
            "extra": "requests=50299 minor_gcs=171 major_gcs=15"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67446,
            "unit": "instr/req",
            "extra": "requests=23339 minor_gcs=148 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1595.6,
            "unit": "words/req",
            "extra": "requests=23339 minor_gcs=148 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 44.46,
            "unit": "words/req",
            "extra": "requests=23339 minor_gcs=148 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 288787,
            "unit": "instr/req",
            "extra": "requests=5678 minor_gcs=223 major_gcs=111"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1195.6,
            "unit": "words/req",
            "extra": "requests=5678 minor_gcs=223 major_gcs=111"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 88.84,
            "unit": "words/req",
            "extra": "requests=5678 minor_gcs=223 major_gcs=111"
          }
        ]
      },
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
          "id": "4c041031280b5bee514b1bcbacd1c6f0bad78ca2",
          "message": "Merge pull request #72 from davesnx/t-tls-adapter-copies\n\nTLS sends of 16 KiB or more reuse a per-domain pool of chunks instead…",
          "timestamp": "2026-12-02T22:38:02+01:00",
          "tree_id": "d5dc49ef87da507549f1ad96b0ba2612df2bd74d",
          "url": "https://github.com/davesnx/ache/commit/4c041031280b5bee514b1bcbacd1c6f0bad78ca2"
        },
        "date": 1796248383241,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13906,
            "unit": "instr/req",
            "extra": "requests=89161 minor_gcs=241 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 672.9,
            "unit": "words/req",
            "extra": "requests=89161 minor_gcs=241 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 20.16,
            "unit": "words/req",
            "extra": "requests=89161 minor_gcs=241 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 35997,
            "unit": "instr/req",
            "extra": "requests=36430 minor_gcs=285 major_gcs=81"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1560.5,
            "unit": "words/req",
            "extra": "requests=36430 minor_gcs=285 major_gcs=81"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 137.94,
            "unit": "words/req",
            "extra": "requests=36430 minor_gcs=285 major_gcs=81"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22082,
            "unit": "instr/req",
            "extra": "requests=69851 minor_gcs=238 major_gcs=23"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 849.8,
            "unit": "words/req",
            "extra": "requests=69851 minor_gcs=238 major_gcs=23"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.54,
            "unit": "words/req",
            "extra": "requests=69851 minor_gcs=238 major_gcs=23"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 125619,
            "unit": "instr/req",
            "extra": "requests=12282 minor_gcs=370 major_gcs=49"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 7356.5,
            "unit": "words/req",
            "extra": "requests=12282 minor_gcs=370 major_gcs=49"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 317.64,
            "unit": "words/req",
            "extra": "requests=12282 minor_gcs=370 major_gcs=49"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 347064,
            "unit": "instr/req",
            "extra": "requests=4185 minor_gcs=221 major_gcs=87"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7295.1,
            "unit": "words/req",
            "extra": "requests=4185 minor_gcs=221 major_gcs=87"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 411.56,
            "unit": "words/req",
            "extra": "requests=4185 minor_gcs=221 major_gcs=87"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14018,
            "unit": "instr/req",
            "extra": "requests=95840 minor_gcs=148 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=95840 minor_gcs=148 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 5.93,
            "unit": "words/req",
            "extra": "requests=95840 minor_gcs=148 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53122,
            "unit": "instr/req",
            "extra": "requests=21143 minor_gcs=228 major_gcs=15"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.1,
            "unit": "words/req",
            "extra": "requests=21143 minor_gcs=228 major_gcs=15"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 49.07,
            "unit": "words/req",
            "extra": "requests=21143 minor_gcs=228 major_gcs=15"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22127,
            "unit": "instr/req",
            "extra": "requests=74720 minor_gcs=168 major_gcs=7"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=74720 minor_gcs=168 major_gcs=7"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.72,
            "unit": "words/req",
            "extra": "requests=74720 minor_gcs=168 major_gcs=7"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95683,
            "unit": "instr/req",
            "extra": "requests=15268 minor_gcs=163 major_gcs=16"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2664.6,
            "unit": "words/req",
            "extra": "requests=15268 minor_gcs=163 major_gcs=16"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.19,
            "unit": "words/req",
            "extra": "requests=15268 minor_gcs=163 major_gcs=16"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 334443,
            "unit": "instr/req",
            "extra": "requests=4472 minor_gcs=163 major_gcs=81"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2549.3,
            "unit": "words/req",
            "extra": "requests=4472 minor_gcs=163 major_gcs=81"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.75,
            "unit": "words/req",
            "extra": "requests=4472 minor_gcs=163 major_gcs=81"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21847,
            "unit": "instr/req",
            "extra": "requests=53784 minor_gcs=143 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 672.4,
            "unit": "words/req",
            "extra": "requests=53784 minor_gcs=143 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.01,
            "unit": "words/req",
            "extra": "requests=53784 minor_gcs=143 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 34083,
            "unit": "instr/req",
            "extra": "requests=32833 minor_gcs=260 major_gcs=18"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2009.5,
            "unit": "words/req",
            "extra": "requests=32833 minor_gcs=260 major_gcs=18"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 40.36,
            "unit": "words/req",
            "extra": "requests=32833 minor_gcs=260 major_gcs=18"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 30123,
            "unit": "instr/req",
            "extra": "requests=45482 minor_gcs=154 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 849.4,
            "unit": "words/req",
            "extra": "requests=45482 minor_gcs=154 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.27,
            "unit": "words/req",
            "extra": "requests=45482 minor_gcs=154 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67580,
            "unit": "instr/req",
            "extra": "requests=19058 minor_gcs=121 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1594.6,
            "unit": "words/req",
            "extra": "requests=19058 minor_gcs=121 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.23,
            "unit": "words/req",
            "extra": "requests=19058 minor_gcs=121 major_gcs=10"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 289456,
            "unit": "instr/req",
            "extra": "requests=5000 minor_gcs=201 major_gcs=100"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1197.6,
            "unit": "words/req",
            "extra": "requests=5000 minor_gcs=201 major_gcs=100"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 90.28,
            "unit": "words/req",
            "extra": "requests=5000 minor_gcs=201 major_gcs=100"
          }
        ]
      },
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
          "id": "ea3b2190c1bbd676b402ad1ad322bf07e1e4c532",
          "message": "Merge pull request #74 from davesnx/t-lwt-auto-pause\n\nache-lwt: pause after immediate reads only every 0.5 ms (body) or 0.025 ms (other), on the monotonic clock",
          "timestamp": "2026-12-02T22:38:58+01:00",
          "tree_id": "eb6f656cf0c87bb2fcb1ca17f03f148a24f07563",
          "url": "https://github.com/davesnx/ache/commit/ea3b2190c1bbd676b402ad1ad322bf07e1e4c532"
        },
        "date": 1796248412478,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13867,
            "unit": "instr/req",
            "extra": "requests=88481 minor_gcs=232 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 656.8,
            "unit": "words/req",
            "extra": "requests=88481 minor_gcs=232 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 19.21,
            "unit": "words/req",
            "extra": "requests=88481 minor_gcs=232 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36672,
            "unit": "instr/req",
            "extra": "requests=36807 minor_gcs=296 major_gcs=78"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1552.3,
            "unit": "words/req",
            "extra": "requests=36807 minor_gcs=296 major_gcs=78"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 139.14,
            "unit": "words/req",
            "extra": "requests=36807 minor_gcs=296 major_gcs=78"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22018,
            "unit": "instr/req",
            "extra": "requests=69388 minor_gcs=231 major_gcs=21"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 833.8,
            "unit": "words/req",
            "extra": "requests=69388 minor_gcs=231 major_gcs=21"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 24.52,
            "unit": "words/req",
            "extra": "requests=69388 minor_gcs=231 major_gcs=21"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 89844,
            "unit": "instr/req",
            "extra": "requests=16398 minor_gcs=330 major_gcs=45"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 4930.7,
            "unit": "words/req",
            "extra": "requests=16398 minor_gcs=330 major_gcs=45"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 215.87,
            "unit": "words/req",
            "extra": "requests=16398 minor_gcs=330 major_gcs=45"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 345535,
            "unit": "instr/req",
            "extra": "requests=3895 minor_gcs=200 major_gcs=79"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7011.5,
            "unit": "words/req",
            "extra": "requests=3895 minor_gcs=200 major_gcs=79"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 395.94,
            "unit": "words/req",
            "extra": "requests=3895 minor_gcs=200 major_gcs=79"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14031,
            "unit": "instr/req",
            "extra": "requests=95328 minor_gcs=148 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=95328 minor_gcs=148 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 5.98,
            "unit": "words/req",
            "extra": "requests=95328 minor_gcs=148 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53566,
            "unit": "instr/req",
            "extra": "requests=20825 minor_gcs=225 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.1,
            "unit": "words/req",
            "extra": "requests=20825 minor_gcs=225 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 54.28,
            "unit": "words/req",
            "extra": "requests=20825 minor_gcs=225 major_gcs=16"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22118,
            "unit": "instr/req",
            "extra": "requests=74369 minor_gcs=166 major_gcs=7"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=74369 minor_gcs=166 major_gcs=7"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.71,
            "unit": "words/req",
            "extra": "requests=74369 minor_gcs=166 major_gcs=7"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95749,
            "unit": "instr/req",
            "extra": "requests=15391 minor_gcs=165 major_gcs=16"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2664.7,
            "unit": "words/req",
            "extra": "requests=15391 minor_gcs=165 major_gcs=16"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.71,
            "unit": "words/req",
            "extra": "requests=15391 minor_gcs=165 major_gcs=16"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 334636,
            "unit": "instr/req",
            "extra": "requests=4469 minor_gcs=163 major_gcs=81"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2549.4,
            "unit": "words/req",
            "extra": "requests=4469 minor_gcs=163 major_gcs=81"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.23,
            "unit": "words/req",
            "extra": "requests=4469 minor_gcs=163 major_gcs=81"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21876,
            "unit": "instr/req",
            "extra": "requests=53869 minor_gcs=145 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 672.7,
            "unit": "words/req",
            "extra": "requests=53869 minor_gcs=145 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.34,
            "unit": "words/req",
            "extra": "requests=53869 minor_gcs=145 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 34112,
            "unit": "instr/req",
            "extra": "requests=32279 minor_gcs=256 major_gcs=18"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2009.5,
            "unit": "words/req",
            "extra": "requests=32279 minor_gcs=256 major_gcs=18"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 40.4,
            "unit": "words/req",
            "extra": "requests=32279 minor_gcs=256 major_gcs=18"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 30138,
            "unit": "instr/req",
            "extra": "requests=44894 minor_gcs=152 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 849.5,
            "unit": "words/req",
            "extra": "requests=44894 minor_gcs=152 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.26,
            "unit": "words/req",
            "extra": "requests=44894 minor_gcs=152 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67747,
            "unit": "instr/req",
            "extra": "requests=19076 minor_gcs=121 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1596.9,
            "unit": "words/req",
            "extra": "requests=19076 minor_gcs=121 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.58,
            "unit": "words/req",
            "extra": "requests=19076 minor_gcs=121 major_gcs=10"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 289040,
            "unit": "instr/req",
            "extra": "requests=5037 minor_gcs=200 major_gcs=100"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1197.3,
            "unit": "words/req",
            "extra": "requests=5037 minor_gcs=200 major_gcs=100"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 89.19,
            "unit": "words/req",
            "extra": "requests=5037 minor_gcs=200 major_gcs=100"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "dsnxmoreno@gmail.com",
            "name": "David Sancho Moreno",
            "username": "davesnx"
          },
          "committer": {
            "email": "dsnxmoreno@gmail.com",
            "name": "David Sancho Moreno",
            "username": "davesnx"
          },
          "distinct": true,
          "id": "978f3d1a07bdc0374f61ce9b2229ef47217a4a54",
          "message": "Tls_crypto GCM: the unsafe functions reject a negative length; the fast paths clear their stack copy of the round keys\n\nA negative length passed the GCM block check (len // block_size is 0) and reached the C code as a huge size_t: unsafe_authenticate_encrypt_into and unsafe_authenticate_decrypt_into crashed with SIGSEGV on every path. check_blocks now raises Invalid_argument; the differential test checks both functions. The AES-NI and AVX-512 GCM paths copied the round keys to a stack struct and left them there; they now clear it before returning (memset with a compiler barrier), also when the tag check fails. Cost on the micro benchmark: encrypt unchanged, decrypt 16 KiB 0.489 -> 0.497 instructions per byte. Findings L2 and L3 of the AES-GCM review.",
          "timestamp": "2026-12-02T22:01:16Z",
          "tree_id": "1b8c9d457f9eaa62cef6e3c41059fde676e046d6",
          "url": "https://github.com/davesnx/ache/commit/978f3d1a07bdc0374f61ce9b2229ef47217a4a54"
        },
        "date": 1796249353343,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13971,
            "unit": "instr/req",
            "extra": "requests=85813 minor_gcs=226 major_gcs=21"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 659.2,
            "unit": "words/req",
            "extra": "requests=85813 minor_gcs=226 major_gcs=21"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 19.78,
            "unit": "words/req",
            "extra": "requests=85813 minor_gcs=226 major_gcs=21"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36293,
            "unit": "instr/req",
            "extra": "requests=37540 minor_gcs=299 major_gcs=80"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1547.5,
            "unit": "words/req",
            "extra": "requests=37540 minor_gcs=299 major_gcs=80"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 136.78,
            "unit": "words/req",
            "extra": "requests=37540 minor_gcs=299 major_gcs=80"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22142,
            "unit": "instr/req",
            "extra": "requests=67804 minor_gcs=227 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 836.4,
            "unit": "words/req",
            "extra": "requests=67804 minor_gcs=227 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 25.13,
            "unit": "words/req",
            "extra": "requests=67804 minor_gcs=227 major_gcs=22"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 92235,
            "unit": "instr/req",
            "extra": "requests=18221 minor_gcs=371 major_gcs=53"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 4945.8,
            "unit": "words/req",
            "extra": "requests=18221 minor_gcs=371 major_gcs=53"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 233.21,
            "unit": "words/req",
            "extra": "requests=18221 minor_gcs=371 major_gcs=53"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 350763,
            "unit": "instr/req",
            "extra": "requests=4558 minor_gcs=242 major_gcs=92"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7163.2,
            "unit": "words/req",
            "extra": "requests=4558 minor_gcs=242 major_gcs=92"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 408,
            "unit": "words/req",
            "extra": "requests=4558 minor_gcs=242 major_gcs=92"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14049,
            "unit": "instr/req",
            "extra": "requests=99522 minor_gcs=155 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=99522 minor_gcs=155 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 6,
            "unit": "words/req",
            "extra": "requests=99522 minor_gcs=155 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53601,
            "unit": "instr/req",
            "extra": "requests=21061 minor_gcs=228 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730,
            "unit": "words/req",
            "extra": "requests=21061 minor_gcs=228 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 54.56,
            "unit": "words/req",
            "extra": "requests=21061 minor_gcs=228 major_gcs=17"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22141,
            "unit": "instr/req",
            "extra": "requests=75487 minor_gcs=170 major_gcs=7"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=75487 minor_gcs=170 major_gcs=7"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.78,
            "unit": "words/req",
            "extra": "requests=75487 minor_gcs=170 major_gcs=7"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95727,
            "unit": "instr/req",
            "extra": "requests=17219 minor_gcs=184 major_gcs=18"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2665,
            "unit": "words/req",
            "extra": "requests=17219 minor_gcs=184 major_gcs=18"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.32,
            "unit": "words/req",
            "extra": "requests=17219 minor_gcs=184 major_gcs=18"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 334442,
            "unit": "instr/req",
            "extra": "requests=4934 minor_gcs=180 major_gcs=90"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2549.9,
            "unit": "words/req",
            "extra": "requests=4934 minor_gcs=180 major_gcs=90"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.72,
            "unit": "words/req",
            "extra": "requests=4934 minor_gcs=180 major_gcs=90"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21900,
            "unit": "instr/req",
            "extra": "requests=57505 minor_gcs=154 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 673.1,
            "unit": "words/req",
            "extra": "requests=57505 minor_gcs=154 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.47,
            "unit": "words/req",
            "extra": "requests=57505 minor_gcs=154 major_gcs=13"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 34145,
            "unit": "instr/req",
            "extra": "requests=33519 minor_gcs=266 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2009.5,
            "unit": "words/req",
            "extra": "requests=33519 minor_gcs=266 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 40.45,
            "unit": "words/req",
            "extra": "requests=33519 minor_gcs=266 major_gcs=19"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 30181,
            "unit": "instr/req",
            "extra": "requests=48583 minor_gcs=165 major_gcs=14"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 850.5,
            "unit": "words/req",
            "extra": "requests=48583 minor_gcs=165 major_gcs=14"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.73,
            "unit": "words/req",
            "extra": "requests=48583 minor_gcs=165 major_gcs=14"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67591,
            "unit": "instr/req",
            "extra": "requests=21875 minor_gcs=140 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1600.5,
            "unit": "words/req",
            "extra": "requests=21875 minor_gcs=140 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 47.25,
            "unit": "words/req",
            "extra": "requests=21875 minor_gcs=140 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 288674,
            "unit": "instr/req",
            "extra": "requests=5458 minor_gcs=214 major_gcs=107"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1196.1,
            "unit": "words/req",
            "extra": "requests=5458 minor_gcs=214 major_gcs=107"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 88.63,
            "unit": "words/req",
            "extra": "requests=5458 minor_gcs=214 major_gcs=107"
          }
        ]
      },
      {
        "commit": {
          "author": {
            "email": "dsnxmoreno@gmail.com",
            "name": "David Sancho Moreno",
            "username": "davesnx"
          },
          "committer": {
            "email": "dsnxmoreno@gmail.com",
            "name": "David Sancho Moreno",
            "username": "davesnx"
          },
          "distinct": true,
          "id": "30cbe6a2bc559c7d93d9952df9aaf8739b996e63",
          "message": "ache-tls: no library has the dune name tls, so opam's tls can be used next to it (make build)\n\nDune matches the tls that installed libraries require (tls-lwt, httpcats) against any library of this project whose dune name is tls, so the comparison servers server_httpcats_miou and server_httpun_lwt failed with 'Conflict between ache-tls and tls'. The engine is now library ache_tls_engine (ache-tls.engine); ache-tls is a one-module library, module Tls = include Ache_tls_engine, that re-exports it. Users still write Tls.Config.server; no executable links both. Decision 0032.",
          "timestamp": "2026-12-02T22:07:23Z",
          "tree_id": "873c85273a3bebc8b840d728296f41c8586ed5b4",
          "url": "https://github.com/davesnx/ache/commit/30cbe6a2bc559c7d93d9952df9aaf8739b996e63"
        },
        "date": 1796249708846,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13891,
            "unit": "instr/req",
            "extra": "requests=112317 minor_gcs=296 major_gcs=28"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 657.2,
            "unit": "words/req",
            "extra": "requests=112317 minor_gcs=296 major_gcs=28"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 19.42,
            "unit": "words/req",
            "extra": "requests=112317 minor_gcs=296 major_gcs=28"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36611,
            "unit": "instr/req",
            "extra": "requests=41856 minor_gcs=335 major_gcs=89"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1550.7,
            "unit": "words/req",
            "extra": "requests=41856 minor_gcs=335 major_gcs=89"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 139,
            "unit": "words/req",
            "extra": "requests=41856 minor_gcs=335 major_gcs=89"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22058,
            "unit": "instr/req",
            "extra": "requests=87035 minor_gcs=291 major_gcs=28"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 834,
            "unit": "words/req",
            "extra": "requests=87035 minor_gcs=291 major_gcs=28"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 24.66,
            "unit": "words/req",
            "extra": "requests=87035 minor_gcs=291 major_gcs=28"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 87608,
            "unit": "instr/req",
            "extra": "requests=20767 minor_gcs=410 major_gcs=52"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 4853.9,
            "unit": "words/req",
            "extra": "requests=20767 minor_gcs=410 major_gcs=52"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 197.53,
            "unit": "words/req",
            "extra": "requests=20767 minor_gcs=410 major_gcs=52"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 341297,
            "unit": "instr/req",
            "extra": "requests=4981 minor_gcs=232 major_gcs=101"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 6978.6,
            "unit": "words/req",
            "extra": "requests=4981 minor_gcs=232 major_gcs=101"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 350.67,
            "unit": "words/req",
            "extra": "requests=4981 minor_gcs=232 major_gcs=101"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14055,
            "unit": "instr/req",
            "extra": "requests=112339 minor_gcs=175 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=112339 minor_gcs=175 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 6.03,
            "unit": "words/req",
            "extra": "requests=112339 minor_gcs=175 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53120,
            "unit": "instr/req",
            "extra": "requests=25564 minor_gcs=275 major_gcs=18"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.1,
            "unit": "words/req",
            "extra": "requests=25564 minor_gcs=275 major_gcs=18"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 48.96,
            "unit": "words/req",
            "extra": "requests=25564 minor_gcs=275 major_gcs=18"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22138,
            "unit": "instr/req",
            "extra": "requests=92255 minor_gcs=207 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=92255 minor_gcs=207 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.76,
            "unit": "words/req",
            "extra": "requests=92255 minor_gcs=207 major_gcs=9"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95573,
            "unit": "instr/req",
            "extra": "requests=17717 minor_gcs=189 major_gcs=18"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2664.5,
            "unit": "words/req",
            "extra": "requests=17717 minor_gcs=189 major_gcs=18"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.75,
            "unit": "words/req",
            "extra": "requests=17717 minor_gcs=189 major_gcs=18"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 333798,
            "unit": "instr/req",
            "extra": "requests=5223 minor_gcs=189 major_gcs=95"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2548.4,
            "unit": "words/req",
            "extra": "requests=5223 minor_gcs=189 major_gcs=95"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.23,
            "unit": "words/req",
            "extra": "requests=5223 minor_gcs=189 major_gcs=95"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21853,
            "unit": "instr/req",
            "extra": "requests=66887 minor_gcs=179 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 672.4,
            "unit": "words/req",
            "extra": "requests=66887 minor_gcs=179 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.13,
            "unit": "words/req",
            "extra": "requests=66887 minor_gcs=179 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 34130,
            "unit": "instr/req",
            "extra": "requests=41877 minor_gcs=333 major_gcs=24"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2009.4,
            "unit": "words/req",
            "extra": "requests=41877 minor_gcs=333 major_gcs=24"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 40.58,
            "unit": "words/req",
            "extra": "requests=41877 minor_gcs=333 major_gcs=24"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 30128,
            "unit": "instr/req",
            "extra": "requests=56670 minor_gcs=191 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 849.5,
            "unit": "words/req",
            "extra": "requests=56670 minor_gcs=191 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.15,
            "unit": "words/req",
            "extra": "requests=56670 minor_gcs=191 major_gcs=16"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67358,
            "unit": "instr/req",
            "extra": "requests=24544 minor_gcs=155 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1593.4,
            "unit": "words/req",
            "extra": "requests=24544 minor_gcs=155 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.1,
            "unit": "words/req",
            "extra": "requests=24544 minor_gcs=155 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 289065,
            "unit": "instr/req",
            "extra": "requests=5811 minor_gcs=228 major_gcs=114"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1195.6,
            "unit": "words/req",
            "extra": "requests=5811 minor_gcs=228 major_gcs=114"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 88.62,
            "unit": "words/req",
            "extra": "requests=5811 minor_gcs=228 major_gcs=114"
          }
        ]
      },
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
          "id": "ef9feb0d5b1f1ac43690f355520d28b7020a77f3",
          "message": "Merge pull request #78 from davesnx/t-bug-chacha20-counter-wrap\n\nTls_crypto Chacha20.crypt: raise when the block counter would wrap",
          "timestamp": "2026-12-03T00:11:56+01:00",
          "tree_id": "8014146418929f028e09a5c0640891a013ccda1c",
          "url": "https://github.com/davesnx/ache/commit/ef9feb0d5b1f1ac43690f355520d28b7020a77f3"
        },
        "date": 1796253573316,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13891,
            "unit": "instr/req",
            "extra": "requests=89620 minor_gcs=236 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 657.2,
            "unit": "words/req",
            "extra": "requests=89620 minor_gcs=236 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 19.35,
            "unit": "words/req",
            "extra": "requests=89620 minor_gcs=236 major_gcs=23"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36589,
            "unit": "instr/req",
            "extra": "requests=36965 minor_gcs=297 major_gcs=78"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1550.8,
            "unit": "words/req",
            "extra": "requests=36965 minor_gcs=297 major_gcs=78"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 138.57,
            "unit": "words/req",
            "extra": "requests=36965 minor_gcs=297 major_gcs=78"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22040,
            "unit": "instr/req",
            "extra": "requests=70337 minor_gcs=234 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 833.8,
            "unit": "words/req",
            "extra": "requests=70337 minor_gcs=234 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 24.48,
            "unit": "words/req",
            "extra": "requests=70337 minor_gcs=234 major_gcs=22"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 89558,
            "unit": "instr/req",
            "extra": "requests=16817 minor_gcs=339 major_gcs=46"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 4922.8,
            "unit": "words/req",
            "extra": "requests=16817 minor_gcs=339 major_gcs=46"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 214.24,
            "unit": "words/req",
            "extra": "requests=16817 minor_gcs=339 major_gcs=46"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 346309,
            "unit": "instr/req",
            "extra": "requests=4139 minor_gcs=216 major_gcs=84"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7055,
            "unit": "words/req",
            "extra": "requests=4139 minor_gcs=216 major_gcs=84"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 398.65,
            "unit": "words/req",
            "extra": "requests=4139 minor_gcs=216 major_gcs=84"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14034,
            "unit": "instr/req",
            "extra": "requests=99744 minor_gcs=154 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=99744 minor_gcs=154 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 5.91,
            "unit": "words/req",
            "extra": "requests=99744 minor_gcs=154 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53562,
            "unit": "instr/req",
            "extra": "requests=21570 minor_gcs=233 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.1,
            "unit": "words/req",
            "extra": "requests=21570 minor_gcs=233 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 54.4,
            "unit": "words/req",
            "extra": "requests=21570 minor_gcs=233 major_gcs=17"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22127,
            "unit": "instr/req",
            "extra": "requests=75808 minor_gcs=170 major_gcs=7"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=75808 minor_gcs=170 major_gcs=7"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.71,
            "unit": "words/req",
            "extra": "requests=75808 minor_gcs=170 major_gcs=7"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95609,
            "unit": "instr/req",
            "extra": "requests=15629 minor_gcs=167 major_gcs=16"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2664.9,
            "unit": "words/req",
            "extra": "requests=15629 minor_gcs=167 major_gcs=16"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.63,
            "unit": "words/req",
            "extra": "requests=15629 minor_gcs=167 major_gcs=16"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 334100,
            "unit": "instr/req",
            "extra": "requests=4520 minor_gcs=164 major_gcs=82"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2549.9,
            "unit": "words/req",
            "extra": "requests=4520 minor_gcs=164 major_gcs=82"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.54,
            "unit": "words/req",
            "extra": "requests=4520 minor_gcs=164 major_gcs=82"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21846,
            "unit": "instr/req",
            "extra": "requests=53647 minor_gcs=143 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 672.4,
            "unit": "words/req",
            "extra": "requests=53647 minor_gcs=143 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.07,
            "unit": "words/req",
            "extra": "requests=53647 minor_gcs=143 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 34107,
            "unit": "instr/req",
            "extra": "requests=32662 minor_gcs=259 major_gcs=18"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2009.5,
            "unit": "words/req",
            "extra": "requests=32662 minor_gcs=259 major_gcs=18"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 40.4,
            "unit": "words/req",
            "extra": "requests=32662 minor_gcs=259 major_gcs=18"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 30128,
            "unit": "instr/req",
            "extra": "requests=45922 minor_gcs=156 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 849.5,
            "unit": "words/req",
            "extra": "requests=45922 minor_gcs=156 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.36,
            "unit": "words/req",
            "extra": "requests=45922 minor_gcs=156 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67610,
            "unit": "instr/req",
            "extra": "requests=18956 minor_gcs=120 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1595.6,
            "unit": "words/req",
            "extra": "requests=18956 minor_gcs=120 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.51,
            "unit": "words/req",
            "extra": "requests=18956 minor_gcs=120 major_gcs=10"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 288821,
            "unit": "instr/req",
            "extra": "requests=5059 minor_gcs=200 major_gcs=100"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1196.9,
            "unit": "words/req",
            "extra": "requests=5059 minor_gcs=200 major_gcs=100"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 89.31,
            "unit": "words/req",
            "extra": "requests=5059 minor_gcs=200 major_gcs=100"
          }
        ]
      },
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
          "id": "aa88f89d8395b6852c1bd5c72f808dd757d055f5",
          "message": "Merge pull request #82 from davesnx/t-bug-crypto-unaligned\n\nTls_crypto C: ChaCha20 and xor_into store to dst through memcpy, not an unaligned pointer",
          "timestamp": "2026-12-03T00:26:38+01:00",
          "tree_id": "09ce298bc5b273bd24b5acb6360342501913b7d4",
          "url": "https://github.com/davesnx/ache/commit/aa88f89d8395b6852c1bd5c72f808dd757d055f5"
        },
        "date": 1796254447308,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13859,
            "unit": "instr/req",
            "extra": "requests=171287 minor_gcs=450 major_gcs=42"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 656.8,
            "unit": "words/req",
            "extra": "requests=171287 minor_gcs=450 major_gcs=42"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 19.26,
            "unit": "words/req",
            "extra": "requests=171287 minor_gcs=450 major_gcs=42"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36327,
            "unit": "instr/req",
            "extra": "requests=67797 minor_gcs=540 major_gcs=145"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1549.6,
            "unit": "words/req",
            "extra": "requests=67797 minor_gcs=540 major_gcs=145"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 138.09,
            "unit": "words/req",
            "extra": "requests=67797 minor_gcs=540 major_gcs=145"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22038,
            "unit": "instr/req",
            "extra": "requests=132921 minor_gcs=444 major_gcs=42"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 833.9,
            "unit": "words/req",
            "extra": "requests=132921 minor_gcs=444 major_gcs=42"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 24.58,
            "unit": "words/req",
            "extra": "requests=132921 minor_gcs=444 major_gcs=42"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 88498,
            "unit": "instr/req",
            "extra": "requests=32142 minor_gcs=637 major_gcs=83"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 4857,
            "unit": "words/req",
            "extra": "requests=32142 minor_gcs=637 major_gcs=83"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 202.91,
            "unit": "words/req",
            "extra": "requests=32142 minor_gcs=637 major_gcs=83"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 337714,
            "unit": "instr/req",
            "extra": "requests=7739 minor_gcs=329 major_gcs=156"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 6699.6,
            "unit": "words/req",
            "extra": "requests=7739 minor_gcs=329 major_gcs=156"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 338.61,
            "unit": "words/req",
            "extra": "requests=7739 minor_gcs=329 major_gcs=156"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14047,
            "unit": "instr/req",
            "extra": "requests=183074 minor_gcs=285 major_gcs=12"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=183074 minor_gcs=285 major_gcs=12"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 5.98,
            "unit": "words/req",
            "extra": "requests=183074 minor_gcs=285 major_gcs=12"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53557,
            "unit": "instr/req",
            "extra": "requests=42448 minor_gcs=459 major_gcs=34"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.1,
            "unit": "words/req",
            "extra": "requests=42448 minor_gcs=459 major_gcs=34"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 54.38,
            "unit": "words/req",
            "extra": "requests=42448 minor_gcs=459 major_gcs=34"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22155,
            "unit": "instr/req",
            "extra": "requests=139202 minor_gcs=313 major_gcs=14"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=139202 minor_gcs=313 major_gcs=14"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.75,
            "unit": "words/req",
            "extra": "requests=139202 minor_gcs=313 major_gcs=14"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95680,
            "unit": "instr/req",
            "extra": "requests=32343 minor_gcs=345 major_gcs=34"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2664.9,
            "unit": "words/req",
            "extra": "requests=32343 minor_gcs=345 major_gcs=34"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.19,
            "unit": "words/req",
            "extra": "requests=32343 minor_gcs=345 major_gcs=34"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 333909,
            "unit": "instr/req",
            "extra": "requests=8547 minor_gcs=309 major_gcs=154"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2550.9,
            "unit": "words/req",
            "extra": "requests=8547 minor_gcs=309 major_gcs=154"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.12,
            "unit": "words/req",
            "extra": "requests=8547 minor_gcs=309 major_gcs=154"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21911,
            "unit": "instr/req",
            "extra": "requests=105449 minor_gcs=283 major_gcs=24"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 673.4,
            "unit": "words/req",
            "extra": "requests=105449 minor_gcs=283 major_gcs=24"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.45,
            "unit": "words/req",
            "extra": "requests=105449 minor_gcs=283 major_gcs=24"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 34115,
            "unit": "instr/req",
            "extra": "requests=66076 minor_gcs=525 major_gcs=37"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2009.4,
            "unit": "words/req",
            "extra": "requests=66076 minor_gcs=525 major_gcs=37"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 40.46,
            "unit": "words/req",
            "extra": "requests=66076 minor_gcs=525 major_gcs=37"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 30252,
            "unit": "instr/req",
            "extra": "requests=90998 minor_gcs=309 major_gcs=27"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 851.4,
            "unit": "words/req",
            "extra": "requests=90998 minor_gcs=309 major_gcs=27"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.95,
            "unit": "words/req",
            "extra": "requests=90998 minor_gcs=309 major_gcs=27"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67614,
            "unit": "instr/req",
            "extra": "requests=36904 minor_gcs=236 major_gcs=21"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1600.1,
            "unit": "words/req",
            "extra": "requests=36904 minor_gcs=236 major_gcs=21"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 47.15,
            "unit": "words/req",
            "extra": "requests=36904 minor_gcs=236 major_gcs=21"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 287784,
            "unit": "instr/req",
            "extra": "requests=8966 minor_gcs=335 major_gcs=167"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1191.3,
            "unit": "words/req",
            "extra": "requests=8966 minor_gcs=335 major_gcs=167"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 84.65,
            "unit": "words/req",
            "extra": "requests=8966 minor_gcs=335 major_gcs=167"
          }
        ]
      },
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
          "id": "052da6571a1ef616ab7db1d6f47b1280b1282f8e",
          "message": "Merge pull request #77 from davesnx/t-bug-crypto-errors\n\nTls_crypto: invalid_arg keeps its message on every domain; fix the ChaCha20 key and nonce message",
          "timestamp": "2026-12-03T09:37:58+01:00",
          "tree_id": "72e12de07d128dcc9a2825a866d8d91d16ce36cb",
          "url": "https://github.com/davesnx/ache/commit/052da6571a1ef616ab7db1d6f47b1280b1282f8e"
        },
        "date": 1796287529608,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13880,
            "unit": "instr/req",
            "extra": "requests=116331 minor_gcs=306 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 657,
            "unit": "words/req",
            "extra": "requests=116331 minor_gcs=306 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 19.28,
            "unit": "words/req",
            "extra": "requests=116331 minor_gcs=306 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36384,
            "unit": "instr/req",
            "extra": "requests=43434 minor_gcs=347 major_gcs=93"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1550.9,
            "unit": "words/req",
            "extra": "requests=43434 minor_gcs=347 major_gcs=93"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 138.94,
            "unit": "words/req",
            "extra": "requests=43434 minor_gcs=347 major_gcs=93"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22062,
            "unit": "instr/req",
            "extra": "requests=90161 minor_gcs=301 major_gcs=29"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 834,
            "unit": "words/req",
            "extra": "requests=90161 minor_gcs=301 major_gcs=29"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 24.63,
            "unit": "words/req",
            "extra": "requests=90161 minor_gcs=301 major_gcs=29"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 87150,
            "unit": "instr/req",
            "extra": "requests=20667 minor_gcs=407 major_gcs=50"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 4851.1,
            "unit": "words/req",
            "extra": "requests=20667 minor_gcs=407 major_gcs=50"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 193.97,
            "unit": "words/req",
            "extra": "requests=20667 minor_gcs=407 major_gcs=50"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 342522,
            "unit": "instr/req",
            "extra": "requests=4976 minor_gcs=231 major_gcs=101"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7018,
            "unit": "words/req",
            "extra": "requests=4976 minor_gcs=231 major_gcs=101"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 356.69,
            "unit": "words/req",
            "extra": "requests=4976 minor_gcs=231 major_gcs=101"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14058,
            "unit": "instr/req",
            "extra": "requests=112320 minor_gcs=175 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=112320 minor_gcs=175 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 6.02,
            "unit": "words/req",
            "extra": "requests=112320 minor_gcs=175 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53585,
            "unit": "instr/req",
            "extra": "requests=25605 minor_gcs=277 major_gcs=20"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.1,
            "unit": "words/req",
            "extra": "requests=25605 minor_gcs=277 major_gcs=20"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 54.49,
            "unit": "words/req",
            "extra": "requests=25605 minor_gcs=277 major_gcs=20"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22138,
            "unit": "instr/req",
            "extra": "requests=92592 minor_gcs=208 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=92592 minor_gcs=208 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.77,
            "unit": "words/req",
            "extra": "requests=92592 minor_gcs=208 major_gcs=9"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95543,
            "unit": "instr/req",
            "extra": "requests=18023 minor_gcs=193 major_gcs=19"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2664.6,
            "unit": "words/req",
            "extra": "requests=18023 minor_gcs=193 major_gcs=19"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.35,
            "unit": "words/req",
            "extra": "requests=18023 minor_gcs=193 major_gcs=19"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 333974,
            "unit": "instr/req",
            "extra": "requests=5351 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2550.3,
            "unit": "words/req",
            "extra": "requests=5351 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.16,
            "unit": "words/req",
            "extra": "requests=5351 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21852,
            "unit": "instr/req",
            "extra": "requests=68609 minor_gcs=184 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 672.4,
            "unit": "words/req",
            "extra": "requests=68609 minor_gcs=184 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.18,
            "unit": "words/req",
            "extra": "requests=68609 minor_gcs=184 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 34122,
            "unit": "instr/req",
            "extra": "requests=43770 minor_gcs=348 major_gcs=25"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2009.4,
            "unit": "words/req",
            "extra": "requests=43770 minor_gcs=348 major_gcs=25"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 40.5,
            "unit": "words/req",
            "extra": "requests=43770 minor_gcs=348 major_gcs=25"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 30123,
            "unit": "instr/req",
            "extra": "requests=59979 minor_gcs=203 major_gcs=17"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 849.5,
            "unit": "words/req",
            "extra": "requests=59979 minor_gcs=203 major_gcs=17"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.27,
            "unit": "words/req",
            "extra": "requests=59979 minor_gcs=203 major_gcs=17"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67611,
            "unit": "instr/req",
            "extra": "requests=25250 minor_gcs=160 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1595.9,
            "unit": "words/req",
            "extra": "requests=25250 minor_gcs=160 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.47,
            "unit": "words/req",
            "extra": "requests=25250 minor_gcs=160 major_gcs=13"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 288730,
            "unit": "instr/req",
            "extra": "requests=5912 minor_gcs=230 major_gcs=115"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1195.5,
            "unit": "words/req",
            "extra": "requests=5912 minor_gcs=230 major_gcs=115"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 88.03,
            "unit": "words/req",
            "extra": "requests=5912 minor_gcs=230 major_gcs=115"
          }
        ]
      },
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
          "id": "6f596df37c541f328962834e61d20ef5a633e2e1",
          "message": "Merge pull request #79 from davesnx/t-bug-tls13-certverify-pss\n\nache-tls: TLS 1.3 CertificateVerify rejects RSA-PKCS1 signature schemes",
          "timestamp": "2026-12-03T09:38:14+01:00",
          "tree_id": "b00ee52718a5c157c97984f76dbc128fc6a97153",
          "url": "https://github.com/davesnx/ache/commit/6f596df37c541f328962834e61d20ef5a633e2e1"
        },
        "date": 1796287625692,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13914,
            "unit": "instr/req",
            "extra": "requests=145704 minor_gcs=385 major_gcs=37"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 657.8,
            "unit": "words/req",
            "extra": "requests=145704 minor_gcs=385 major_gcs=37"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 19.47,
            "unit": "words/req",
            "extra": "requests=145704 minor_gcs=385 major_gcs=37"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36313,
            "unit": "instr/req",
            "extra": "requests=58559 minor_gcs=468 major_gcs=124"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1548.2,
            "unit": "words/req",
            "extra": "requests=58559 minor_gcs=468 major_gcs=124"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 136.92,
            "unit": "words/req",
            "extra": "requests=58559 minor_gcs=468 major_gcs=124"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22056,
            "unit": "instr/req",
            "extra": "requests=112157 minor_gcs=374 major_gcs=35"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 834.2,
            "unit": "words/req",
            "extra": "requests=112157 minor_gcs=374 major_gcs=35"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 24.63,
            "unit": "words/req",
            "extra": "requests=112157 minor_gcs=374 major_gcs=35"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 92758,
            "unit": "instr/req",
            "extra": "requests=27118 minor_gcs=549 major_gcs=79"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 4922.3,
            "unit": "words/req",
            "extra": "requests=27118 minor_gcs=549 major_gcs=79"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 231.98,
            "unit": "words/req",
            "extra": "requests=27118 minor_gcs=549 major_gcs=79"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 346628,
            "unit": "instr/req",
            "extra": "requests=6585 minor_gcs=339 major_gcs=134"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7063.9,
            "unit": "words/req",
            "extra": "requests=6585 minor_gcs=339 major_gcs=134"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 393.26,
            "unit": "words/req",
            "extra": "requests=6585 minor_gcs=339 major_gcs=134"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14067,
            "unit": "instr/req",
            "extra": "requests=153506 minor_gcs=239 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=153506 minor_gcs=239 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 5.99,
            "unit": "words/req",
            "extra": "requests=153506 minor_gcs=239 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53570,
            "unit": "instr/req",
            "extra": "requests=35601 minor_gcs=385 major_gcs=28"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.1,
            "unit": "words/req",
            "extra": "requests=35601 minor_gcs=385 major_gcs=28"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 54.47,
            "unit": "words/req",
            "extra": "requests=35601 minor_gcs=385 major_gcs=28"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22126,
            "unit": "instr/req",
            "extra": "requests=116704 minor_gcs=262 major_gcs=11"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=116704 minor_gcs=262 major_gcs=11"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.71,
            "unit": "words/req",
            "extra": "requests=116704 minor_gcs=262 major_gcs=11"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95603,
            "unit": "instr/req",
            "extra": "requests=25284 minor_gcs=270 major_gcs=26"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2664.5,
            "unit": "words/req",
            "extra": "requests=25284 minor_gcs=270 major_gcs=26"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.36,
            "unit": "words/req",
            "extra": "requests=25284 minor_gcs=270 major_gcs=26"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 334138,
            "unit": "instr/req",
            "extra": "requests=7074 minor_gcs=256 major_gcs=128"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2549,
            "unit": "words/req",
            "extra": "requests=7074 minor_gcs=256 major_gcs=128"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.24,
            "unit": "words/req",
            "extra": "requests=7074 minor_gcs=256 major_gcs=128"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21955,
            "unit": "instr/req",
            "extra": "requests=93774 minor_gcs=252 major_gcs=22"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 673.8,
            "unit": "words/req",
            "extra": "requests=93774 minor_gcs=252 major_gcs=22"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.65,
            "unit": "words/req",
            "extra": "requests=93774 minor_gcs=252 major_gcs=22"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 34142,
            "unit": "instr/req",
            "extra": "requests=60366 minor_gcs=480 major_gcs=34"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2009.4,
            "unit": "words/req",
            "extra": "requests=60366 minor_gcs=480 major_gcs=34"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 40.56,
            "unit": "words/req",
            "extra": "requests=60366 minor_gcs=480 major_gcs=34"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 30219,
            "unit": "instr/req",
            "extra": "requests=83813 minor_gcs=285 major_gcs=25"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 851,
            "unit": "words/req",
            "extra": "requests=83813 minor_gcs=285 major_gcs=25"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.91,
            "unit": "words/req",
            "extra": "requests=83813 minor_gcs=285 major_gcs=25"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67521,
            "unit": "instr/req",
            "extra": "requests=33855 minor_gcs=216 major_gcs=19"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1600.8,
            "unit": "words/req",
            "extra": "requests=33855 minor_gcs=216 major_gcs=19"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 47.49,
            "unit": "words/req",
            "extra": "requests=33855 minor_gcs=216 major_gcs=19"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 287742,
            "unit": "instr/req",
            "extra": "requests=7904 minor_gcs=298 major_gcs=149"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1192.4,
            "unit": "words/req",
            "extra": "requests=7904 minor_gcs=298 major_gcs=149"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 85.42,
            "unit": "words/req",
            "extra": "requests=7904 minor_gcs=298 major_gcs=149"
          }
        ]
      },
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
          "id": "9bf64a8c09a4506b297369574195ae49359de936",
          "message": "Merge pull request #81 from davesnx/t-bug-tls-config-server-error\n\nache-tls: Config.server returns Error when certificate names overlap",
          "timestamp": "2026-12-03T09:38:18+01:00",
          "tree_id": "1f58ee57d69c3275c49ec92c01f7303ce8d0d335",
          "url": "https://github.com/davesnx/ache/commit/9bf64a8c09a4506b297369574195ae49359de936"
        },
        "date": 1796287551433,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13875,
            "unit": "instr/req",
            "extra": "requests=86726 minor_gcs=228 major_gcs=21"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 657,
            "unit": "words/req",
            "extra": "requests=86726 minor_gcs=228 major_gcs=21"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 19.25,
            "unit": "words/req",
            "extra": "requests=86726 minor_gcs=228 major_gcs=21"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36646,
            "unit": "instr/req",
            "extra": "requests=35998 minor_gcs=289 major_gcs=76"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1551.2,
            "unit": "words/req",
            "extra": "requests=35998 minor_gcs=289 major_gcs=76"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 139.27,
            "unit": "words/req",
            "extra": "requests=35998 minor_gcs=289 major_gcs=76"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22063,
            "unit": "instr/req",
            "extra": "requests=67733 minor_gcs=226 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 833.9,
            "unit": "words/req",
            "extra": "requests=67733 minor_gcs=226 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 24.6,
            "unit": "words/req",
            "extra": "requests=67733 minor_gcs=226 major_gcs=22"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 89854,
            "unit": "instr/req",
            "extra": "requests=16320 minor_gcs=329 major_gcs=45"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 4929.9,
            "unit": "words/req",
            "extra": "requests=16320 minor_gcs=329 major_gcs=45"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 215.48,
            "unit": "words/req",
            "extra": "requests=16320 minor_gcs=329 major_gcs=45"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 346042,
            "unit": "instr/req",
            "extra": "requests=4167 minor_gcs=216 major_gcs=85"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7046.9,
            "unit": "words/req",
            "extra": "requests=4167 minor_gcs=216 major_gcs=85"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 390.33,
            "unit": "words/req",
            "extra": "requests=4167 minor_gcs=216 major_gcs=85"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14024,
            "unit": "instr/req",
            "extra": "requests=96529 minor_gcs=150 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=96529 minor_gcs=150 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 5.96,
            "unit": "words/req",
            "extra": "requests=96529 minor_gcs=150 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53594,
            "unit": "instr/req",
            "extra": "requests=21009 minor_gcs=227 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730,
            "unit": "words/req",
            "extra": "requests=21009 minor_gcs=227 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 54.45,
            "unit": "words/req",
            "extra": "requests=21009 minor_gcs=227 major_gcs=17"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22153,
            "unit": "instr/req",
            "extra": "requests=71840 minor_gcs=161 major_gcs=7"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=71840 minor_gcs=161 major_gcs=7"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.76,
            "unit": "words/req",
            "extra": "requests=71840 minor_gcs=161 major_gcs=7"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95614,
            "unit": "instr/req",
            "extra": "requests=14579 minor_gcs=156 major_gcs=15"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2664,
            "unit": "words/req",
            "extra": "requests=14579 minor_gcs=156 major_gcs=15"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.91,
            "unit": "words/req",
            "extra": "requests=14579 minor_gcs=156 major_gcs=15"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 334519,
            "unit": "instr/req",
            "extra": "requests=4306 minor_gcs=157 major_gcs=78"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2550.8,
            "unit": "words/req",
            "extra": "requests=4306 minor_gcs=157 major_gcs=78"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.69,
            "unit": "words/req",
            "extra": "requests=4306 minor_gcs=157 major_gcs=78"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21870,
            "unit": "instr/req",
            "extra": "requests=53661 minor_gcs=144 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 672.4,
            "unit": "words/req",
            "extra": "requests=53661 minor_gcs=144 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.19,
            "unit": "words/req",
            "extra": "requests=53661 minor_gcs=144 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 34123,
            "unit": "instr/req",
            "extra": "requests=32434 minor_gcs=257 major_gcs=18"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2009.5,
            "unit": "words/req",
            "extra": "requests=32434 minor_gcs=257 major_gcs=18"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 40.4,
            "unit": "words/req",
            "extra": "requests=32434 minor_gcs=257 major_gcs=18"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 30164,
            "unit": "instr/req",
            "extra": "requests=44840 minor_gcs=152 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 849.8,
            "unit": "words/req",
            "extra": "requests=44840 minor_gcs=152 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.4,
            "unit": "words/req",
            "extra": "requests=44840 minor_gcs=152 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67686,
            "unit": "instr/req",
            "extra": "requests=19498 minor_gcs=124 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1596.8,
            "unit": "words/req",
            "extra": "requests=19498 minor_gcs=124 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.81,
            "unit": "words/req",
            "extra": "requests=19498 minor_gcs=124 major_gcs=10"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 289056,
            "unit": "instr/req",
            "extra": "requests=4979 minor_gcs=198 major_gcs=99"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1197.8,
            "unit": "words/req",
            "extra": "requests=4979 minor_gcs=198 major_gcs=99"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 89.5,
            "unit": "words/req",
            "extra": "requests=4979 minor_gcs=198 major_gcs=99"
          }
        ]
      },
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
          "id": "a4fb750fc4238eeea9914ef7bc20b025b53fd72f",
          "message": "Merge pull request #85 from davesnx/t-bug-miou-msg-nosignal\n\nache-miou: sendmsg with MSG_NOSIGNAL, so a write to a closed peer does not kill the process",
          "timestamp": "2026-12-03T09:38:24+01:00",
          "tree_id": "7b0ce4ef8a6352276ff045c7ab140db0bbad5700",
          "url": "https://github.com/davesnx/ache/commit/a4fb750fc4238eeea9914ef7bc20b025b53fd72f"
        },
        "date": 1796287571799,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13895,
            "unit": "instr/req",
            "extra": "requests=173186 minor_gcs=456 major_gcs=43"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 657.4,
            "unit": "words/req",
            "extra": "requests=173186 minor_gcs=456 major_gcs=43"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 19.4,
            "unit": "words/req",
            "extra": "requests=173186 minor_gcs=456 major_gcs=43"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36407,
            "unit": "instr/req",
            "extra": "requests=71799 minor_gcs=572 major_gcs=152"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1548.8,
            "unit": "words/req",
            "extra": "requests=71799 minor_gcs=572 major_gcs=152"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 137.92,
            "unit": "words/req",
            "extra": "requests=71799 minor_gcs=572 major_gcs=152"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22045,
            "unit": "instr/req",
            "extra": "requests=136341 minor_gcs=455 major_gcs=43"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 834,
            "unit": "words/req",
            "extra": "requests=136341 minor_gcs=455 major_gcs=43"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 24.58,
            "unit": "words/req",
            "extra": "requests=136341 minor_gcs=455 major_gcs=43"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 86001,
            "unit": "instr/req",
            "extra": "requests=33636 minor_gcs=658 major_gcs=79"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 4822.7,
            "unit": "words/req",
            "extra": "requests=33636 minor_gcs=658 major_gcs=79"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 185.49,
            "unit": "words/req",
            "extra": "requests=33636 minor_gcs=658 major_gcs=79"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 338866,
            "unit": "instr/req",
            "extra": "requests=7527 minor_gcs=326 major_gcs=152"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 6755.5,
            "unit": "words/req",
            "extra": "requests=7527 minor_gcs=326 major_gcs=152"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 346.95,
            "unit": "words/req",
            "extra": "requests=7527 minor_gcs=326 major_gcs=152"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14046,
            "unit": "instr/req",
            "extra": "requests=184701 minor_gcs=287 major_gcs=12"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=184701 minor_gcs=287 major_gcs=12"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 5.97,
            "unit": "words/req",
            "extra": "requests=184701 minor_gcs=287 major_gcs=12"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53551,
            "unit": "instr/req",
            "extra": "requests=41969 minor_gcs=453 major_gcs=33"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.1,
            "unit": "words/req",
            "extra": "requests=41969 minor_gcs=453 major_gcs=33"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 54.05,
            "unit": "words/req",
            "extra": "requests=41969 minor_gcs=453 major_gcs=33"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22155,
            "unit": "instr/req",
            "extra": "requests=139676 minor_gcs=314 major_gcs=14"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=139676 minor_gcs=314 major_gcs=14"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.76,
            "unit": "words/req",
            "extra": "requests=139676 minor_gcs=314 major_gcs=14"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95645,
            "unit": "instr/req",
            "extra": "requests=31947 minor_gcs=341 major_gcs=34"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2664.7,
            "unit": "words/req",
            "extra": "requests=31947 minor_gcs=341 major_gcs=34"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.09,
            "unit": "words/req",
            "extra": "requests=31947 minor_gcs=341 major_gcs=34"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 333904,
            "unit": "instr/req",
            "extra": "requests=8286 minor_gcs=300 major_gcs=150"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2548.8,
            "unit": "words/req",
            "extra": "requests=8286 minor_gcs=300 major_gcs=150"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.2,
            "unit": "words/req",
            "extra": "requests=8286 minor_gcs=300 major_gcs=150"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21937,
            "unit": "instr/req",
            "extra": "requests=108956 minor_gcs=293 major_gcs=25"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 673.7,
            "unit": "words/req",
            "extra": "requests=108956 minor_gcs=293 major_gcs=25"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.57,
            "unit": "words/req",
            "extra": "requests=108956 minor_gcs=293 major_gcs=25"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 34127,
            "unit": "instr/req",
            "extra": "requests=66408 minor_gcs=528 major_gcs=38"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2009.4,
            "unit": "words/req",
            "extra": "requests=66408 minor_gcs=528 major_gcs=38"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 40.55,
            "unit": "words/req",
            "extra": "requests=66408 minor_gcs=528 major_gcs=38"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 30251,
            "unit": "instr/req",
            "extra": "requests=92854 minor_gcs=315 major_gcs=28"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 851.5,
            "unit": "words/req",
            "extra": "requests=92854 minor_gcs=315 major_gcs=28"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 25,
            "unit": "words/req",
            "extra": "requests=92854 minor_gcs=315 major_gcs=28"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67602,
            "unit": "instr/req",
            "extra": "requests=37925 minor_gcs=242 major_gcs=21"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1599.6,
            "unit": "words/req",
            "extra": "requests=37925 minor_gcs=242 major_gcs=21"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 46.61,
            "unit": "words/req",
            "extra": "requests=37925 minor_gcs=242 major_gcs=21"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 287508,
            "unit": "instr/req",
            "extra": "requests=9051 minor_gcs=338 major_gcs=169"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1190.9,
            "unit": "words/req",
            "extra": "requests=9051 minor_gcs=338 major_gcs=169"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 84.54,
            "unit": "words/req",
            "extra": "requests=9051 minor_gcs=338 major_gcs=169"
          }
        ]
      },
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
          "id": "a077a49f77dcf4385f6a7a09d655d9609e1acd81",
          "message": "Merge pull request #84 from davesnx/t-bug-tls-hrr-group\n\nache-tls: client aborts on a HelloRetryRequest for a group it already sent a key share for",
          "timestamp": "2026-12-03T09:52:45+01:00",
          "tree_id": "112cb7595390cc7090170d5f48ddf176b3d33bfa",
          "url": "https://github.com/davesnx/ache/commit/a077a49f77dcf4385f6a7a09d655d9609e1acd81"
        },
        "date": 1796288690844,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 16172,
            "unit": "instr/req",
            "extra": "requests=139508 minor_gcs=403 major_gcs=55"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 705.6,
            "unit": "words/req",
            "extra": "requests=139508 minor_gcs=403 major_gcs=55"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 30.97,
            "unit": "words/req",
            "extra": "requests=139508 minor_gcs=403 major_gcs=55"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 35994,
            "unit": "instr/req",
            "extra": "requests=67504 minor_gcs=534 major_gcs=144"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1546.6,
            "unit": "words/req",
            "extra": "requests=67504 minor_gcs=534 major_gcs=144"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 137.11,
            "unit": "words/req",
            "extra": "requests=67504 minor_gcs=534 major_gcs=144"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 24719,
            "unit": "instr/req",
            "extra": "requests=112062 minor_gcs=406 major_gcs=55"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 887.2,
            "unit": "words/req",
            "extra": "requests=112062 minor_gcs=406 major_gcs=55"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 38.91,
            "unit": "words/req",
            "extra": "requests=112062 minor_gcs=406 major_gcs=55"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 98067,
            "unit": "instr/req",
            "extra": "requests=29253 minor_gcs=605 major_gcs=99"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 4977.3,
            "unit": "words/req",
            "extra": "requests=29253 minor_gcs=605 major_gcs=99"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 273.31,
            "unit": "words/req",
            "extra": "requests=29253 minor_gcs=605 major_gcs=99"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 345806,
            "unit": "instr/req",
            "extra": "requests=7756 minor_gcs=389 major_gcs=158"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7015.7,
            "unit": "words/req",
            "extra": "requests=7756 minor_gcs=389 major_gcs=158"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 391.18,
            "unit": "words/req",
            "extra": "requests=7756 minor_gcs=389 major_gcs=158"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14052,
            "unit": "instr/req",
            "extra": "requests=171018 minor_gcs=266 major_gcs=12"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=171018 minor_gcs=266 major_gcs=12"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 5.97,
            "unit": "words/req",
            "extra": "requests=171018 minor_gcs=266 major_gcs=12"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53584,
            "unit": "instr/req",
            "extra": "requests=40740 minor_gcs=440 major_gcs=32"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.1,
            "unit": "words/req",
            "extra": "requests=40740 minor_gcs=440 major_gcs=32"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 54.4,
            "unit": "words/req",
            "extra": "requests=40740 minor_gcs=440 major_gcs=32"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22146,
            "unit": "instr/req",
            "extra": "requests=131698 minor_gcs=296 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=131698 minor_gcs=296 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.71,
            "unit": "words/req",
            "extra": "requests=131698 minor_gcs=296 major_gcs=13"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95657,
            "unit": "instr/req",
            "extra": "requests=30407 minor_gcs=325 major_gcs=32"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2663.6,
            "unit": "words/req",
            "extra": "requests=30407 minor_gcs=325 major_gcs=32"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.11,
            "unit": "words/req",
            "extra": "requests=30407 minor_gcs=325 major_gcs=32"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 333793,
            "unit": "instr/req",
            "extra": "requests=8289 minor_gcs=300 major_gcs=150"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2548.9,
            "unit": "words/req",
            "extra": "requests=8289 minor_gcs=300 major_gcs=150"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.26,
            "unit": "words/req",
            "extra": "requests=8289 minor_gcs=300 major_gcs=150"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 22353,
            "unit": "instr/req",
            "extra": "requests=97230 minor_gcs=267 major_gcs=24"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 685.7,
            "unit": "words/req",
            "extra": "requests=97230 minor_gcs=267 major_gcs=24"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 21.6,
            "unit": "words/req",
            "extra": "requests=97230 minor_gcs=267 major_gcs=24"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 34101,
            "unit": "instr/req",
            "extra": "requests=62644 minor_gcs=497 major_gcs=35"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2009.4,
            "unit": "words/req",
            "extra": "requests=62644 minor_gcs=497 major_gcs=35"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 40.47,
            "unit": "words/req",
            "extra": "requests=62644 minor_gcs=497 major_gcs=35"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 30738,
            "unit": "instr/req",
            "extra": "requests=84959 minor_gcs=293 major_gcs=27"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 865.2,
            "unit": "words/req",
            "extra": "requests=84959 minor_gcs=293 major_gcs=27"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 27.29,
            "unit": "words/req",
            "extra": "requests=84959 minor_gcs=293 major_gcs=27"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 68017,
            "unit": "instr/req",
            "extra": "requests=36307 minor_gcs=233 major_gcs=21"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1606.6,
            "unit": "words/req",
            "extra": "requests=36307 minor_gcs=233 major_gcs=21"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 47.92,
            "unit": "words/req",
            "extra": "requests=36307 minor_gcs=233 major_gcs=21"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 287677,
            "unit": "instr/req",
            "extra": "requests=9085 minor_gcs=341 major_gcs=171"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1191.2,
            "unit": "words/req",
            "extra": "requests=9085 minor_gcs=341 major_gcs=171"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 84.71,
            "unit": "words/req",
            "extra": "requests=9085 minor_gcs=341 major_gcs=171"
          }
        ]
      },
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
          "id": "9fbc5df90676f5070cccedf0b4add0ae2a69033a",
          "message": "Merge pull request #80 from davesnx/t-bug-encoder-guards\n\nEncoder: drain returns on an open encoder; write functions check off and len",
          "timestamp": "2026-12-03T09:52:57+01:00",
          "tree_id": "b5e3495dd535a15cfa2158f08ffd3c8c9e818dc9",
          "url": "https://github.com/davesnx/ache/commit/9fbc5df90676f5070cccedf0b4add0ae2a69033a"
        },
        "date": 1796288749319,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13919,
            "unit": "instr/req",
            "extra": "requests=87450 minor_gcs=230 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 657.5,
            "unit": "words/req",
            "extra": "requests=87450 minor_gcs=230 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 19.36,
            "unit": "words/req",
            "extra": "requests=87450 minor_gcs=230 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36474,
            "unit": "instr/req",
            "extra": "requests=36699 minor_gcs=293 major_gcs=78"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1550.4,
            "unit": "words/req",
            "extra": "requests=36699 minor_gcs=293 major_gcs=78"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 139.07,
            "unit": "words/req",
            "extra": "requests=36699 minor_gcs=293 major_gcs=78"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22105,
            "unit": "instr/req",
            "extra": "requests=68120 minor_gcs=228 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 834.6,
            "unit": "words/req",
            "extra": "requests=68120 minor_gcs=228 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 24.79,
            "unit": "words/req",
            "extra": "requests=68120 minor_gcs=228 major_gcs=22"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 90255,
            "unit": "instr/req",
            "extra": "requests=16305 minor_gcs=330 major_gcs=45"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 4936.9,
            "unit": "words/req",
            "extra": "requests=16305 minor_gcs=330 major_gcs=45"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 218.85,
            "unit": "words/req",
            "extra": "requests=16305 minor_gcs=330 major_gcs=45"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 345728,
            "unit": "instr/req",
            "extra": "requests=4135 minor_gcs=216 major_gcs=85"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7016.9,
            "unit": "words/req",
            "extra": "requests=4135 minor_gcs=216 major_gcs=85"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 394.06,
            "unit": "words/req",
            "extra": "requests=4135 minor_gcs=216 major_gcs=85"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14046,
            "unit": "instr/req",
            "extra": "requests=95277 minor_gcs=147 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=95277 minor_gcs=147 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 5.96,
            "unit": "words/req",
            "extra": "requests=95277 minor_gcs=147 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53594,
            "unit": "instr/req",
            "extra": "requests=20943 minor_gcs=226 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730,
            "unit": "words/req",
            "extra": "requests=20943 minor_gcs=226 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 54.38,
            "unit": "words/req",
            "extra": "requests=20943 minor_gcs=226 major_gcs=17"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22157,
            "unit": "instr/req",
            "extra": "requests=74341 minor_gcs=167 major_gcs=7"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=74341 minor_gcs=167 major_gcs=7"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.75,
            "unit": "words/req",
            "extra": "requests=74341 minor_gcs=167 major_gcs=7"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95763,
            "unit": "instr/req",
            "extra": "requests=15251 minor_gcs=163 major_gcs=16"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2665.1,
            "unit": "words/req",
            "extra": "requests=15251 minor_gcs=163 major_gcs=16"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.32,
            "unit": "words/req",
            "extra": "requests=15251 minor_gcs=163 major_gcs=16"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 334479,
            "unit": "instr/req",
            "extra": "requests=4094 minor_gcs=149 major_gcs=74"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2549.8,
            "unit": "words/req",
            "extra": "requests=4094 minor_gcs=149 major_gcs=74"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.89,
            "unit": "words/req",
            "extra": "requests=4094 minor_gcs=149 major_gcs=74"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21900,
            "unit": "instr/req",
            "extra": "requests=54454 minor_gcs=146 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 673.3,
            "unit": "words/req",
            "extra": "requests=54454 minor_gcs=146 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.45,
            "unit": "words/req",
            "extra": "requests=54454 minor_gcs=146 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 34120,
            "unit": "instr/req",
            "extra": "requests=32504 minor_gcs=258 major_gcs=18"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2009.4,
            "unit": "words/req",
            "extra": "requests=32504 minor_gcs=258 major_gcs=18"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 40.43,
            "unit": "words/req",
            "extra": "requests=32504 minor_gcs=258 major_gcs=18"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 30192,
            "unit": "instr/req",
            "extra": "requests=45374 minor_gcs=154 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 850.4,
            "unit": "words/req",
            "extra": "requests=45374 minor_gcs=154 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.59,
            "unit": "words/req",
            "extra": "requests=45374 minor_gcs=154 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67894,
            "unit": "instr/req",
            "extra": "requests=19318 minor_gcs=123 major_gcs=11"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1598.1,
            "unit": "words/req",
            "extra": "requests=19318 minor_gcs=123 major_gcs=11"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 44.75,
            "unit": "words/req",
            "extra": "requests=19318 minor_gcs=123 major_gcs=11"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 289104,
            "unit": "instr/req",
            "extra": "requests=5045 minor_gcs=200 major_gcs=100"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1197.3,
            "unit": "words/req",
            "extra": "requests=5045 minor_gcs=200 major_gcs=100"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 89.22,
            "unit": "words/req",
            "extra": "requests=5045 minor_gcs=200 major_gcs=100"
          }
        ]
      },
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
          "id": "378cd60882272a871a9bf86bede8f365c1995814",
          "message": "Merge pull request #88 from davesnx/t-bug-miou-tls-drain\n\nache-miou-tls: writev and shutdown wait for records that another task is writing",
          "timestamp": "2026-12-03T09:53:08+01:00",
          "tree_id": "c7af09fc94993910431a054f3ea4e7bd40f85983",
          "url": "https://github.com/davesnx/ache/commit/378cd60882272a871a9bf86bede8f365c1995814"
        },
        "date": 1796288709272,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13858,
            "unit": "instr/req",
            "extra": "requests=90849 minor_gcs=238 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 656.9,
            "unit": "words/req",
            "extra": "requests=90849 minor_gcs=238 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 19.2,
            "unit": "words/req",
            "extra": "requests=90849 minor_gcs=238 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36630,
            "unit": "instr/req",
            "extra": "requests=37689 minor_gcs=303 major_gcs=80"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1550.7,
            "unit": "words/req",
            "extra": "requests=37689 minor_gcs=303 major_gcs=80"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 138.99,
            "unit": "words/req",
            "extra": "requests=37689 minor_gcs=303 major_gcs=80"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22067,
            "unit": "instr/req",
            "extra": "requests=70078 minor_gcs=233 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 834,
            "unit": "words/req",
            "extra": "requests=70078 minor_gcs=233 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 24.54,
            "unit": "words/req",
            "extra": "requests=70078 minor_gcs=233 major_gcs=22"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 89688,
            "unit": "instr/req",
            "extra": "requests=16456 minor_gcs=332 major_gcs=45"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 4925.1,
            "unit": "words/req",
            "extra": "requests=16456 minor_gcs=332 major_gcs=45"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 215.15,
            "unit": "words/req",
            "extra": "requests=16456 minor_gcs=332 major_gcs=45"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 345577,
            "unit": "instr/req",
            "extra": "requests=4189 minor_gcs=215 major_gcs=85"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7032.7,
            "unit": "words/req",
            "extra": "requests=4189 minor_gcs=215 major_gcs=85"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 391.99,
            "unit": "words/req",
            "extra": "requests=4189 minor_gcs=215 major_gcs=85"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14042,
            "unit": "instr/req",
            "extra": "requests=100032 minor_gcs=155 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=100032 minor_gcs=155 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 5.91,
            "unit": "words/req",
            "extra": "requests=100032 minor_gcs=155 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 52951,
            "unit": "instr/req",
            "extra": "requests=21638 minor_gcs=233 major_gcs=15"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.1,
            "unit": "words/req",
            "extra": "requests=21638 minor_gcs=233 major_gcs=15"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 46.06,
            "unit": "words/req",
            "extra": "requests=21638 minor_gcs=233 major_gcs=15"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22135,
            "unit": "instr/req",
            "extra": "requests=75712 minor_gcs=170 major_gcs=7"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=75712 minor_gcs=170 major_gcs=7"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.66,
            "unit": "words/req",
            "extra": "requests=75712 minor_gcs=170 major_gcs=7"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95655,
            "unit": "instr/req",
            "extra": "requests=15590 minor_gcs=167 major_gcs=16"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2664.9,
            "unit": "words/req",
            "extra": "requests=15590 minor_gcs=167 major_gcs=16"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.6,
            "unit": "words/req",
            "extra": "requests=15590 minor_gcs=167 major_gcs=16"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 334677,
            "unit": "instr/req",
            "extra": "requests=4169 minor_gcs=152 major_gcs=76"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2550.7,
            "unit": "words/req",
            "extra": "requests=4169 minor_gcs=152 major_gcs=76"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 92.14,
            "unit": "words/req",
            "extra": "requests=4169 minor_gcs=152 major_gcs=76"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21862,
            "unit": "instr/req",
            "extra": "requests=54660 minor_gcs=146 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 672.5,
            "unit": "words/req",
            "extra": "requests=54660 minor_gcs=146 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.1,
            "unit": "words/req",
            "extra": "requests=54660 minor_gcs=146 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 34157,
            "unit": "instr/req",
            "extra": "requests=33069 minor_gcs=263 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2009.4,
            "unit": "words/req",
            "extra": "requests=33069 minor_gcs=263 major_gcs=19"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 40.56,
            "unit": "words/req",
            "extra": "requests=33069 minor_gcs=263 major_gcs=19"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 30128,
            "unit": "instr/req",
            "extra": "requests=46545 minor_gcs=158 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 849.5,
            "unit": "words/req",
            "extra": "requests=46545 minor_gcs=158 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.32,
            "unit": "words/req",
            "extra": "requests=46545 minor_gcs=158 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67659,
            "unit": "instr/req",
            "extra": "requests=19453 minor_gcs=124 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1596.3,
            "unit": "words/req",
            "extra": "requests=19453 minor_gcs=124 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.68,
            "unit": "words/req",
            "extra": "requests=19453 minor_gcs=124 major_gcs=10"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 289093,
            "unit": "instr/req",
            "extra": "requests=5093 minor_gcs=202 major_gcs=101"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1197.2,
            "unit": "words/req",
            "extra": "requests=5093 minor_gcs=202 major_gcs=101"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 89.61,
            "unit": "words/req",
            "extra": "requests=5093 minor_gcs=202 major_gcs=101"
          }
        ]
      },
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
          "id": "5cc631d4758928c7c75ee7b923ba3ef1876f790b",
          "message": "Merge pull request #94 from davesnx/t-tls-ec-b\n\nTLS: new connections 62 % cheaper (running transcript hash, SHA-NI, elliptic curves as ache code with faster P-256 and X25519)",
          "timestamp": "2026-12-03T09:53:41+01:00",
          "tree_id": "808ae3ceb3e6c4190066657f2eaef4e14ad4fed3",
          "url": "https://github.com/davesnx/ache/commit/5cc631d4758928c7c75ee7b923ba3ef1876f790b"
        },
        "date": 1796288760691,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 14630,
            "unit": "instr/req",
            "extra": "requests=125509 minor_gcs=342 major_gcs=36"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 675.6,
            "unit": "words/req",
            "extra": "requests=125509 minor_gcs=342 major_gcs=36"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 22.6,
            "unit": "words/req",
            "extra": "requests=125509 minor_gcs=342 major_gcs=36"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36188,
            "unit": "instr/req",
            "extra": "requests=57487 minor_gcs=456 major_gcs=122"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1545.5,
            "unit": "words/req",
            "extra": "requests=57487 minor_gcs=456 major_gcs=122"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 136.11,
            "unit": "words/req",
            "extra": "requests=57487 minor_gcs=456 major_gcs=122"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22888,
            "unit": "instr/req",
            "extra": "requests=98340 minor_gcs=338 major_gcs=36"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 852.9,
            "unit": "words/req",
            "extra": "requests=98340 minor_gcs=338 major_gcs=36"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 28.66,
            "unit": "words/req",
            "extra": "requests=98340 minor_gcs=338 major_gcs=36"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 93053,
            "unit": "instr/req",
            "extra": "requests=24394 minor_gcs=495 major_gcs=71"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 4931.9,
            "unit": "words/req",
            "extra": "requests=24394 minor_gcs=495 major_gcs=71"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 232.34,
            "unit": "words/req",
            "extra": "requests=24394 minor_gcs=495 major_gcs=71"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 344943,
            "unit": "instr/req",
            "extra": "requests=6664 minor_gcs=341 major_gcs=135"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7073.7,
            "unit": "words/req",
            "extra": "requests=6664 minor_gcs=341 major_gcs=135"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 365.55,
            "unit": "words/req",
            "extra": "requests=6664 minor_gcs=341 major_gcs=135"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14050,
            "unit": "instr/req",
            "extra": "requests=145696 minor_gcs=226 major_gcs=10"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=145696 minor_gcs=226 major_gcs=10"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 5.78,
            "unit": "words/req",
            "extra": "requests=145696 minor_gcs=226 major_gcs=10"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53570,
            "unit": "instr/req",
            "extra": "requests=25717 minor_gcs=278 major_gcs=20"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.1,
            "unit": "words/req",
            "extra": "requests=25717 minor_gcs=278 major_gcs=20"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 54.53,
            "unit": "words/req",
            "extra": "requests=25717 minor_gcs=278 major_gcs=20"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22133,
            "unit": "instr/req",
            "extra": "requests=111232 minor_gcs=249 major_gcs=11"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=111232 minor_gcs=249 major_gcs=11"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.48,
            "unit": "words/req",
            "extra": "requests=111232 minor_gcs=249 major_gcs=11"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95630,
            "unit": "instr/req",
            "extra": "requests=23715 minor_gcs=253 major_gcs=24"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2664.4,
            "unit": "words/req",
            "extra": "requests=23715 minor_gcs=253 major_gcs=24"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.39,
            "unit": "words/req",
            "extra": "requests=23715 minor_gcs=253 major_gcs=24"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 334476,
            "unit": "instr/req",
            "extra": "requests=6833 minor_gcs=248 major_gcs=124"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2549.2,
            "unit": "words/req",
            "extra": "requests=6833 minor_gcs=248 major_gcs=124"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.36,
            "unit": "words/req",
            "extra": "requests=6833 minor_gcs=248 major_gcs=124"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 22134,
            "unit": "instr/req",
            "extra": "requests=87455 minor_gcs=237 major_gcs=21"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 678.8,
            "unit": "words/req",
            "extra": "requests=87455 minor_gcs=237 major_gcs=21"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 20.45,
            "unit": "words/req",
            "extra": "requests=87455 minor_gcs=237 major_gcs=21"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 34141,
            "unit": "instr/req",
            "extra": "requests=44864 minor_gcs=356 major_gcs=25"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2009.5,
            "unit": "words/req",
            "extra": "requests=44864 minor_gcs=356 major_gcs=25"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 40.42,
            "unit": "words/req",
            "extra": "requests=44864 minor_gcs=356 major_gcs=25"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 30430,
            "unit": "instr/req",
            "extra": "requests=70818 minor_gcs=242 major_gcs=22"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 855.6,
            "unit": "words/req",
            "extra": "requests=70818 minor_gcs=242 major_gcs=22"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 25.75,
            "unit": "words/req",
            "extra": "requests=70818 minor_gcs=242 major_gcs=22"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67356,
            "unit": "instr/req",
            "extra": "requests=31827 minor_gcs=202 major_gcs=17"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1596.5,
            "unit": "words/req",
            "extra": "requests=31827 minor_gcs=202 major_gcs=17"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 45.81,
            "unit": "words/req",
            "extra": "requests=31827 minor_gcs=202 major_gcs=17"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 288035,
            "unit": "instr/req",
            "extra": "requests=7790 minor_gcs=295 major_gcs=147"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1192.3,
            "unit": "words/req",
            "extra": "requests=7790 minor_gcs=295 major_gcs=147"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 85.92,
            "unit": "words/req",
            "extra": "requests=7790 minor_gcs=295 major_gcs=147"
          }
        ]
      },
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
          "id": "9618f4b95c96cbf784e24aa76fd8300a28fbe593",
          "message": "Merge pull request #90 from davesnx/t-bug-tls-resumption-b4\n\nache-tls: after a HelloRetryRequest the client sends pre_shared_key last with a fresh binder",
          "timestamp": "2026-12-03T09:54:46+01:00",
          "tree_id": "7e793cf77f09c18e623b93cd65177fda42fbd9d0",
          "url": "https://github.com/davesnx/ache/commit/9618f4b95c96cbf784e24aa76fd8300a28fbe593"
        },
        "date": 1796288777027,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13879,
            "unit": "instr/req",
            "extra": "requests=88647 minor_gcs=233 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 656.8,
            "unit": "words/req",
            "extra": "requests=88647 minor_gcs=233 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 19.25,
            "unit": "words/req",
            "extra": "requests=88647 minor_gcs=233 major_gcs=22"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36517,
            "unit": "instr/req",
            "extra": "requests=36682 minor_gcs=294 major_gcs=77"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1551.6,
            "unit": "words/req",
            "extra": "requests=36682 minor_gcs=294 major_gcs=77"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 138.86,
            "unit": "words/req",
            "extra": "requests=36682 minor_gcs=294 major_gcs=77"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22073,
            "unit": "instr/req",
            "extra": "requests=68750 minor_gcs=230 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 834.1,
            "unit": "words/req",
            "extra": "requests=68750 minor_gcs=230 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 24.67,
            "unit": "words/req",
            "extra": "requests=68750 minor_gcs=230 major_gcs=22"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 89643,
            "unit": "instr/req",
            "extra": "requests=16511 minor_gcs=333 major_gcs=45"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 4924.5,
            "unit": "words/req",
            "extra": "requests=16511 minor_gcs=333 major_gcs=45"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 214.75,
            "unit": "words/req",
            "extra": "requests=16511 minor_gcs=333 major_gcs=45"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 345274,
            "unit": "instr/req",
            "extra": "requests=4145 minor_gcs=209 major_gcs=84"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7025.2,
            "unit": "words/req",
            "extra": "requests=4145 minor_gcs=209 major_gcs=84"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 392.73,
            "unit": "words/req",
            "extra": "requests=4145 minor_gcs=209 major_gcs=84"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14048,
            "unit": "instr/req",
            "extra": "requests=94144 minor_gcs=146 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=94144 minor_gcs=146 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 5.97,
            "unit": "words/req",
            "extra": "requests=94144 minor_gcs=146 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53170,
            "unit": "instr/req",
            "extra": "requests=20811 minor_gcs=224 major_gcs=15"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.1,
            "unit": "words/req",
            "extra": "requests=20811 minor_gcs=224 major_gcs=15"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 48.95,
            "unit": "words/req",
            "extra": "requests=20811 minor_gcs=224 major_gcs=15"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22169,
            "unit": "instr/req",
            "extra": "requests=70368 minor_gcs=158 major_gcs=7"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=70368 minor_gcs=158 major_gcs=7"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.78,
            "unit": "words/req",
            "extra": "requests=70368 minor_gcs=158 major_gcs=7"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95733,
            "unit": "instr/req",
            "extra": "requests=14930 minor_gcs=160 major_gcs=15"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2664.7,
            "unit": "words/req",
            "extra": "requests=14930 minor_gcs=160 major_gcs=15"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.97,
            "unit": "words/req",
            "extra": "requests=14930 minor_gcs=160 major_gcs=15"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 334680,
            "unit": "instr/req",
            "extra": "requests=4140 minor_gcs=151 major_gcs=75"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2551,
            "unit": "words/req",
            "extra": "requests=4140 minor_gcs=151 major_gcs=75"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.87,
            "unit": "words/req",
            "extra": "requests=4140 minor_gcs=151 major_gcs=75"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21892,
            "unit": "instr/req",
            "extra": "requests=53863 minor_gcs=145 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 672.4,
            "unit": "words/req",
            "extra": "requests=53863 minor_gcs=145 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.26,
            "unit": "words/req",
            "extra": "requests=53863 minor_gcs=145 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 34141,
            "unit": "instr/req",
            "extra": "requests=32516 minor_gcs=258 major_gcs=18"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2009.4,
            "unit": "words/req",
            "extra": "requests=32516 minor_gcs=258 major_gcs=18"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 40.5,
            "unit": "words/req",
            "extra": "requests=32516 minor_gcs=258 major_gcs=18"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 30129,
            "unit": "instr/req",
            "extra": "requests=46362 minor_gcs=157 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 849.5,
            "unit": "words/req",
            "extra": "requests=46362 minor_gcs=157 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.31,
            "unit": "words/req",
            "extra": "requests=46362 minor_gcs=157 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67383,
            "unit": "instr/req",
            "extra": "requests=19625 minor_gcs=125 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1593.4,
            "unit": "words/req",
            "extra": "requests=19625 minor_gcs=125 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.47,
            "unit": "words/req",
            "extra": "requests=19625 minor_gcs=125 major_gcs=10"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 289423,
            "unit": "instr/req",
            "extra": "requests=5068 minor_gcs=201 major_gcs=100"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1197.7,
            "unit": "words/req",
            "extra": "requests=5068 minor_gcs=201 major_gcs=100"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 89.77,
            "unit": "words/req",
            "extra": "requests=5068 minor_gcs=201 major_gcs=100"
          }
        ]
      },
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
          "id": "36938ad2664a8c01aadecab25d02cfe777743c13",
          "message": "Merge pull request #76 from davesnx/t-bug-tls-handshake-size\n\nache-tls: reject a handshake message that declares more than 256 KiB",
          "timestamp": "2026-12-03T09:55:21+01:00",
          "tree_id": "0b339cf0fe8a732f6a88b2cdb643775f57a4e99a",
          "url": "https://github.com/davesnx/ache/commit/36938ad2664a8c01aadecab25d02cfe777743c13"
        },
        "date": 1796288797263,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13890,
            "unit": "instr/req",
            "extra": "requests=85421 minor_gcs=225 major_gcs=21"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 657.1,
            "unit": "words/req",
            "extra": "requests=85421 minor_gcs=225 major_gcs=21"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 19.33,
            "unit": "words/req",
            "extra": "requests=85421 minor_gcs=225 major_gcs=21"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36500,
            "unit": "instr/req",
            "extra": "requests=35397 minor_gcs=283 major_gcs=76"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1550.8,
            "unit": "words/req",
            "extra": "requests=35397 minor_gcs=283 major_gcs=76"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 139.17,
            "unit": "words/req",
            "extra": "requests=35397 minor_gcs=283 major_gcs=76"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22066,
            "unit": "instr/req",
            "extra": "requests=66976 minor_gcs=223 major_gcs=21"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 834.1,
            "unit": "words/req",
            "extra": "requests=66976 minor_gcs=223 major_gcs=21"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 24.54,
            "unit": "words/req",
            "extra": "requests=66976 minor_gcs=223 major_gcs=21"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 90212,
            "unit": "instr/req",
            "extra": "requests=15708 minor_gcs=317 major_gcs=43"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 4944.3,
            "unit": "words/req",
            "extra": "requests=15708 minor_gcs=317 major_gcs=43"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 217.85,
            "unit": "words/req",
            "extra": "requests=15708 minor_gcs=317 major_gcs=43"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 344538,
            "unit": "instr/req",
            "extra": "requests=4025 minor_gcs=205 major_gcs=82"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7016.9,
            "unit": "words/req",
            "extra": "requests=4025 minor_gcs=205 major_gcs=82"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 380.9,
            "unit": "words/req",
            "extra": "requests=4025 minor_gcs=205 major_gcs=82"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14078,
            "unit": "instr/req",
            "extra": "requests=90496 minor_gcs=141 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=90496 minor_gcs=141 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 6.02,
            "unit": "words/req",
            "extra": "requests=90496 minor_gcs=141 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53634,
            "unit": "instr/req",
            "extra": "requests=20702 minor_gcs=224 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.1,
            "unit": "words/req",
            "extra": "requests=20702 minor_gcs=224 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 54.51,
            "unit": "words/req",
            "extra": "requests=20702 minor_gcs=224 major_gcs=17"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22181,
            "unit": "instr/req",
            "extra": "requests=68864 minor_gcs=155 major_gcs=7"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=68864 minor_gcs=155 major_gcs=7"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.8,
            "unit": "words/req",
            "extra": "requests=68864 minor_gcs=155 major_gcs=7"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95554,
            "unit": "instr/req",
            "extra": "requests=13798 minor_gcs=147 major_gcs=14"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2663.3,
            "unit": "words/req",
            "extra": "requests=13798 minor_gcs=147 major_gcs=14"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.43,
            "unit": "words/req",
            "extra": "requests=13798 minor_gcs=147 major_gcs=14"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 335393,
            "unit": "instr/req",
            "extra": "requests=3864 minor_gcs=142 major_gcs=71"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2549.2,
            "unit": "words/req",
            "extra": "requests=3864 minor_gcs=142 major_gcs=71"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.84,
            "unit": "words/req",
            "extra": "requests=3864 minor_gcs=142 major_gcs=71"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21871,
            "unit": "instr/req",
            "extra": "requests=50425 minor_gcs=135 major_gcs=11"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 672.6,
            "unit": "words/req",
            "extra": "requests=50425 minor_gcs=135 major_gcs=11"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.22,
            "unit": "words/req",
            "extra": "requests=50425 minor_gcs=135 major_gcs=11"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 34153,
            "unit": "instr/req",
            "extra": "requests=31641 minor_gcs=252 major_gcs=18"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2009.5,
            "unit": "words/req",
            "extra": "requests=31641 minor_gcs=252 major_gcs=18"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 40.6,
            "unit": "words/req",
            "extra": "requests=31641 minor_gcs=252 major_gcs=18"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 30215,
            "unit": "instr/req",
            "extra": "requests=43405 minor_gcs=148 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 850.5,
            "unit": "words/req",
            "extra": "requests=43405 minor_gcs=148 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.76,
            "unit": "words/req",
            "extra": "requests=43405 minor_gcs=148 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67913,
            "unit": "instr/req",
            "extra": "requests=18449 minor_gcs=118 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1598,
            "unit": "words/req",
            "extra": "requests=18449 minor_gcs=118 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 44.49,
            "unit": "words/req",
            "extra": "requests=18449 minor_gcs=118 major_gcs=10"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 289248,
            "unit": "instr/req",
            "extra": "requests=4915 minor_gcs=196 major_gcs=98"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1197.7,
            "unit": "words/req",
            "extra": "requests=4915 minor_gcs=196 major_gcs=98"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 89.83,
            "unit": "words/req",
            "extra": "requests=4915 minor_gcs=196 major_gcs=98"
          }
        ]
      },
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
          "id": "3845068581aa4050db51c5d72bac2719a43700a6",
          "message": "Merge pull request #86 from davesnx/t-bug-tls-resumption-b7\n\nache-tls: Config.client rejects a cached ticket from a session before TLS 1.3",
          "timestamp": "2026-12-03T09:56:02+01:00",
          "tree_id": "8133eaeb8008c0628d50e4e4c0c3e17e632265b0",
          "url": "https://github.com/davesnx/ache/commit/3845068581aa4050db51c5d72bac2719a43700a6"
        },
        "date": 1796288932385,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13929,
            "unit": "instr/req",
            "extra": "requests=109078 minor_gcs=288 major_gcs=27"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 657.9,
            "unit": "words/req",
            "extra": "requests=109078 minor_gcs=288 major_gcs=27"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 19.55,
            "unit": "words/req",
            "extra": "requests=109078 minor_gcs=288 major_gcs=27"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36318,
            "unit": "instr/req",
            "extra": "requests=44160 minor_gcs=350 major_gcs=92"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1546.6,
            "unit": "words/req",
            "extra": "requests=44160 minor_gcs=350 major_gcs=92"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 136.33,
            "unit": "words/req",
            "extra": "requests=44160 minor_gcs=350 major_gcs=92"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22072,
            "unit": "instr/req",
            "extra": "requests=84368 minor_gcs=282 major_gcs=27"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 834.1,
            "unit": "words/req",
            "extra": "requests=84368 minor_gcs=282 major_gcs=27"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 24.67,
            "unit": "words/req",
            "extra": "requests=84368 minor_gcs=282 major_gcs=27"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 87939,
            "unit": "instr/req",
            "extra": "requests=20891 minor_gcs=414 major_gcs=52"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 4868.7,
            "unit": "words/req",
            "extra": "requests=20891 minor_gcs=414 major_gcs=52"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 196.77,
            "unit": "words/req",
            "extra": "requests=20891 minor_gcs=414 major_gcs=52"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 347580,
            "unit": "instr/req",
            "extra": "requests=5038 minor_gcs=265 major_gcs=101"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7041.3,
            "unit": "words/req",
            "extra": "requests=5038 minor_gcs=265 major_gcs=101"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 407.9,
            "unit": "words/req",
            "extra": "requests=5038 minor_gcs=265 major_gcs=101"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14065,
            "unit": "instr/req",
            "extra": "requests=112960 minor_gcs=175 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=112960 minor_gcs=175 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 5.97,
            "unit": "words/req",
            "extra": "requests=112960 minor_gcs=175 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53176,
            "unit": "instr/req",
            "extra": "requests=21749 minor_gcs=234 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730,
            "unit": "words/req",
            "extra": "requests=21749 minor_gcs=234 major_gcs=16"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 48.92,
            "unit": "words/req",
            "extra": "requests=21749 minor_gcs=234 major_gcs=16"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22163,
            "unit": "instr/req",
            "extra": "requests=91296 minor_gcs=205 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=91296 minor_gcs=205 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.75,
            "unit": "words/req",
            "extra": "requests=91296 minor_gcs=205 major_gcs=9"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95726,
            "unit": "instr/req",
            "extra": "requests=17830 minor_gcs=191 major_gcs=19"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2665.6,
            "unit": "words/req",
            "extra": "requests=17830 minor_gcs=191 major_gcs=19"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.84,
            "unit": "words/req",
            "extra": "requests=17830 minor_gcs=191 major_gcs=19"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 334554,
            "unit": "instr/req",
            "extra": "requests=5327 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2549.7,
            "unit": "words/req",
            "extra": "requests=5327 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.53,
            "unit": "words/req",
            "extra": "requests=5327 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21914,
            "unit": "instr/req",
            "extra": "requests=63773 minor_gcs=171 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 672.5,
            "unit": "words/req",
            "extra": "requests=63773 minor_gcs=171 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.19,
            "unit": "words/req",
            "extra": "requests=63773 minor_gcs=171 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 34196,
            "unit": "instr/req",
            "extra": "requests=36206 minor_gcs=288 major_gcs=21"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2009.4,
            "unit": "words/req",
            "extra": "requests=36206 minor_gcs=288 major_gcs=21"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 40.58,
            "unit": "words/req",
            "extra": "requests=36206 minor_gcs=288 major_gcs=21"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 30160,
            "unit": "instr/req",
            "extra": "requests=53505 minor_gcs=181 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 849.6,
            "unit": "words/req",
            "extra": "requests=53505 minor_gcs=181 major_gcs=16"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.28,
            "unit": "words/req",
            "extra": "requests=53505 minor_gcs=181 major_gcs=16"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67400,
            "unit": "instr/req",
            "extra": "requests=24170 minor_gcs=153 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1594.8,
            "unit": "words/req",
            "extra": "requests=24170 minor_gcs=153 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.92,
            "unit": "words/req",
            "extra": "requests=24170 minor_gcs=153 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 288699,
            "unit": "instr/req",
            "extra": "requests=6074 minor_gcs=236 major_gcs=118"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1194.8,
            "unit": "words/req",
            "extra": "requests=6074 minor_gcs=236 major_gcs=118"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 87.84,
            "unit": "words/req",
            "extra": "requests=6074 minor_gcs=236 major_gcs=118"
          }
        ]
      },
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
          "id": "366e286eb0a7ad668c3d1c1cb4e6382fe9299aa9",
          "message": "Merge pull request #87 from davesnx/t-bug-tls-resumption-b6\n\nache-tls: TLS 1.2 server does not resume a session for another server name",
          "timestamp": "2026-12-03T09:56:34+01:00",
          "tree_id": "2994f82d7fb849f21da1312cf70257fd238fe44f",
          "url": "https://github.com/davesnx/ache/commit/366e286eb0a7ad668c3d1c1cb4e6382fe9299aa9"
        },
        "date": 1796289020075,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13903,
            "unit": "instr/req",
            "extra": "requests=115807 minor_gcs=305 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 657.2,
            "unit": "words/req",
            "extra": "requests=115807 minor_gcs=305 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 19.31,
            "unit": "words/req",
            "extra": "requests=115807 minor_gcs=305 major_gcs=29"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36587,
            "unit": "instr/req",
            "extra": "requests=43804 minor_gcs=352 major_gcs=93"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1550.3,
            "unit": "words/req",
            "extra": "requests=43804 minor_gcs=352 major_gcs=93"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 138.84,
            "unit": "words/req",
            "extra": "requests=43804 minor_gcs=352 major_gcs=93"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22086,
            "unit": "instr/req",
            "extra": "requests=90190 minor_gcs=302 major_gcs=29"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 834.2,
            "unit": "words/req",
            "extra": "requests=90190 minor_gcs=302 major_gcs=29"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 24.76,
            "unit": "words/req",
            "extra": "requests=90190 minor_gcs=302 major_gcs=29"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 87445,
            "unit": "instr/req",
            "extra": "requests=20891 minor_gcs=412 major_gcs=52"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 4850.7,
            "unit": "words/req",
            "extra": "requests=20891 minor_gcs=412 major_gcs=52"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 195.78,
            "unit": "words/req",
            "extra": "requests=20891 minor_gcs=412 major_gcs=52"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 341425,
            "unit": "instr/req",
            "extra": "requests=5088 minor_gcs=234 major_gcs=102"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7001.5,
            "unit": "words/req",
            "extra": "requests=5088 minor_gcs=234 major_gcs=102"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 349.3,
            "unit": "words/req",
            "extra": "requests=5088 minor_gcs=234 major_gcs=102"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14066,
            "unit": "instr/req",
            "extra": "requests=111848 minor_gcs=173 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=111848 minor_gcs=173 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 5.98,
            "unit": "words/req",
            "extra": "requests=111848 minor_gcs=173 major_gcs=7"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53582,
            "unit": "instr/req",
            "extra": "requests=25484 minor_gcs=275 major_gcs=20"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.2,
            "unit": "words/req",
            "extra": "requests=25484 minor_gcs=275 major_gcs=20"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 54.36,
            "unit": "words/req",
            "extra": "requests=25484 minor_gcs=275 major_gcs=20"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22153,
            "unit": "instr/req",
            "extra": "requests=92992 minor_gcs=208 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=92992 minor_gcs=208 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.74,
            "unit": "words/req",
            "extra": "requests=92992 minor_gcs=208 major_gcs=9"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95578,
            "unit": "instr/req",
            "extra": "requests=17961 minor_gcs=191 major_gcs=18"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2664.1,
            "unit": "words/req",
            "extra": "requests=17961 minor_gcs=191 major_gcs=18"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.18,
            "unit": "words/req",
            "extra": "requests=17961 minor_gcs=191 major_gcs=18"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 334297,
            "unit": "instr/req",
            "extra": "requests=5330 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2548.6,
            "unit": "words/req",
            "extra": "requests=5330 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.57,
            "unit": "words/req",
            "extra": "requests=5330 minor_gcs=194 major_gcs=97"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21903,
            "unit": "instr/req",
            "extra": "requests=68147 minor_gcs=183 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 672.5,
            "unit": "words/req",
            "extra": "requests=68147 minor_gcs=183 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.21,
            "unit": "words/req",
            "extra": "requests=68147 minor_gcs=183 major_gcs=16"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 34108,
            "unit": "instr/req",
            "extra": "requests=43696 minor_gcs=347 major_gcs=24"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2009.5,
            "unit": "words/req",
            "extra": "requests=43696 minor_gcs=347 major_gcs=24"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 40.48,
            "unit": "words/req",
            "extra": "requests=43696 minor_gcs=347 major_gcs=24"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 30148,
            "unit": "instr/req",
            "extra": "requests=59107 minor_gcs=201 major_gcs=17"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 849.6,
            "unit": "words/req",
            "extra": "requests=59107 minor_gcs=201 major_gcs=17"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.42,
            "unit": "words/req",
            "extra": "requests=59107 minor_gcs=201 major_gcs=17"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67480,
            "unit": "instr/req",
            "extra": "requests=24591 minor_gcs=156 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1594.5,
            "unit": "words/req",
            "extra": "requests=24591 minor_gcs=156 major_gcs=12"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.32,
            "unit": "words/req",
            "extra": "requests=24591 minor_gcs=156 major_gcs=12"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 288405,
            "unit": "instr/req",
            "extra": "requests=5855 minor_gcs=227 major_gcs=114"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1195.1,
            "unit": "words/req",
            "extra": "requests=5855 minor_gcs=227 major_gcs=114"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 87.96,
            "unit": "words/req",
            "extra": "requests=5855 minor_gcs=227 major_gcs=114"
          }
        ]
      },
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
          "id": "8d034cd032058b7ad84a72d04466ac36184de388",
          "message": "Merge pull request #75 from davesnx/t-bug-client-pipeline-exn\n\nClient_connection: an exception from a pipelined request's error_handler reaches the caller",
          "timestamp": "2026-12-03T09:56:54+01:00",
          "tree_id": "511251382fd611e16de3d503315c9abca5a54d4f",
          "url": "https://github.com/davesnx/ache/commit/8d034cd032058b7ad84a72d04466ac36184de388"
        },
        "date": 1796289056271,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13884,
            "unit": "instr/req",
            "extra": "requests=112661 minor_gcs=296 major_gcs=28"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 656.8,
            "unit": "words/req",
            "extra": "requests=112661 minor_gcs=296 major_gcs=28"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 19.25,
            "unit": "words/req",
            "extra": "requests=112661 minor_gcs=296 major_gcs=28"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36618,
            "unit": "instr/req",
            "extra": "requests=43113 minor_gcs=346 major_gcs=91"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1550.8,
            "unit": "words/req",
            "extra": "requests=43113 minor_gcs=346 major_gcs=91"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 138.71,
            "unit": "words/req",
            "extra": "requests=43113 minor_gcs=346 major_gcs=91"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22061,
            "unit": "instr/req",
            "extra": "requests=91197 minor_gcs=305 major_gcs=29"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 833.9,
            "unit": "words/req",
            "extra": "requests=91197 minor_gcs=305 major_gcs=29"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 24.63,
            "unit": "words/req",
            "extra": "requests=91197 minor_gcs=305 major_gcs=29"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 87513,
            "unit": "instr/req",
            "extra": "requests=20681 minor_gcs=408 major_gcs=52"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 4851.8,
            "unit": "words/req",
            "extra": "requests=20681 minor_gcs=408 major_gcs=52"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 195.98,
            "unit": "words/req",
            "extra": "requests=20681 minor_gcs=408 major_gcs=52"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 342215,
            "unit": "instr/req",
            "extra": "requests=5033 minor_gcs=239 major_gcs=102"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 6984.2,
            "unit": "words/req",
            "extra": "requests=5033 minor_gcs=239 major_gcs=102"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 360.89,
            "unit": "words/req",
            "extra": "requests=5033 minor_gcs=239 major_gcs=102"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14075,
            "unit": "instr/req",
            "extra": "requests=113775 minor_gcs=177 major_gcs=8"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=113775 minor_gcs=177 major_gcs=8"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 6.01,
            "unit": "words/req",
            "extra": "requests=113775 minor_gcs=177 major_gcs=8"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 52859,
            "unit": "instr/req",
            "extra": "requests=25992 minor_gcs=279 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.1,
            "unit": "words/req",
            "extra": "requests=25992 minor_gcs=279 major_gcs=17"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 46.01,
            "unit": "words/req",
            "extra": "requests=25992 minor_gcs=279 major_gcs=17"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22155,
            "unit": "instr/req",
            "extra": "requests=91808 minor_gcs=206 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=91808 minor_gcs=206 major_gcs=9"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.75,
            "unit": "words/req",
            "extra": "requests=91808 minor_gcs=206 major_gcs=9"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95610,
            "unit": "instr/req",
            "extra": "requests=18384 minor_gcs=196 major_gcs=19"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2664.1,
            "unit": "words/req",
            "extra": "requests=18384 minor_gcs=196 major_gcs=19"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 90.98,
            "unit": "words/req",
            "extra": "requests=18384 minor_gcs=196 major_gcs=19"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 334077,
            "unit": "instr/req",
            "extra": "requests=5296 minor_gcs=192 major_gcs=96"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2550.5,
            "unit": "words/req",
            "extra": "requests=5296 minor_gcs=192 major_gcs=96"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.14,
            "unit": "words/req",
            "extra": "requests=5296 minor_gcs=192 major_gcs=96"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21878,
            "unit": "instr/req",
            "extra": "requests=68335 minor_gcs=183 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 672.4,
            "unit": "words/req",
            "extra": "requests=68335 minor_gcs=183 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.14,
            "unit": "words/req",
            "extra": "requests=68335 minor_gcs=183 major_gcs=15"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 34126,
            "unit": "instr/req",
            "extra": "requests=43730 minor_gcs=348 major_gcs=25"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2009.5,
            "unit": "words/req",
            "extra": "requests=43730 minor_gcs=348 major_gcs=25"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 40.49,
            "unit": "words/req",
            "extra": "requests=43730 minor_gcs=348 major_gcs=25"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 30127,
            "unit": "instr/req",
            "extra": "requests=59067 minor_gcs=200 major_gcs=17"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 849.4,
            "unit": "words/req",
            "extra": "requests=59067 minor_gcs=200 major_gcs=17"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.25,
            "unit": "words/req",
            "extra": "requests=59067 minor_gcs=200 major_gcs=17"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67345,
            "unit": "instr/req",
            "extra": "requests=25212 minor_gcs=159 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1592.3,
            "unit": "words/req",
            "extra": "requests=25212 minor_gcs=159 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 42.89,
            "unit": "words/req",
            "extra": "requests=25212 minor_gcs=159 major_gcs=13"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 288825,
            "unit": "instr/req",
            "extra": "requests=5970 minor_gcs=233 major_gcs=117"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1195.1,
            "unit": "words/req",
            "extra": "requests=5970 minor_gcs=233 major_gcs=117"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 88.12,
            "unit": "words/req",
            "extra": "requests=5970 minor_gcs=233 major_gcs=117"
          }
        ]
      },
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
          "id": "8708031607ae8f43a64f33e9f1a65c4a8d8fb43b",
          "message": "Merge pull request #89 from davesnx/t-bug-tls-resumption-b3\n\nache-tls: TLS 1.3 server looks up a PSK ticket once and aborts on a bad binder",
          "timestamp": "2026-12-03T09:57:21+01:00",
          "tree_id": "b0e11b5e0edeb23985b6113e76c0a356cbd66ade",
          "url": "https://github.com/davesnx/ache/commit/8708031607ae8f43a64f33e9f1a65c4a8d8fb43b"
        },
        "date": 1796289211027,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13867,
            "unit": "instr/req",
            "extra": "requests=87773 minor_gcs=230 major_gcs=21"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 656.8,
            "unit": "words/req",
            "extra": "requests=87773 minor_gcs=230 major_gcs=21"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 19.2,
            "unit": "words/req",
            "extra": "requests=87773 minor_gcs=230 major_gcs=21"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36553,
            "unit": "instr/req",
            "extra": "requests=36379 minor_gcs=290 major_gcs=77"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1550.3,
            "unit": "words/req",
            "extra": "requests=36379 minor_gcs=290 major_gcs=77"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 139.18,
            "unit": "words/req",
            "extra": "requests=36379 minor_gcs=290 major_gcs=77"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22065,
            "unit": "instr/req",
            "extra": "requests=68921 minor_gcs=231 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 833.9,
            "unit": "words/req",
            "extra": "requests=68921 minor_gcs=231 major_gcs=22"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 24.68,
            "unit": "words/req",
            "extra": "requests=68921 minor_gcs=231 major_gcs=22"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 90232,
            "unit": "instr/req",
            "extra": "requests=16305 minor_gcs=330 major_gcs=45"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 4937.1,
            "unit": "words/req",
            "extra": "requests=16305 minor_gcs=330 major_gcs=45"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 218.48,
            "unit": "words/req",
            "extra": "requests=16305 minor_gcs=330 major_gcs=45"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 345469,
            "unit": "instr/req",
            "extra": "requests=4150 minor_gcs=213 major_gcs=85"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7036.4,
            "unit": "words/req",
            "extra": "requests=4150 minor_gcs=213 major_gcs=85"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 391,
            "unit": "words/req",
            "extra": "requests=4150 minor_gcs=213 major_gcs=85"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14048,
            "unit": "instr/req",
            "extra": "requests=97280 minor_gcs=151 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=97280 minor_gcs=151 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 5.96,
            "unit": "words/req",
            "extra": "requests=97280 minor_gcs=151 major_gcs=6"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53176,
            "unit": "instr/req",
            "extra": "requests=20969 minor_gcs=226 major_gcs=15"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.1,
            "unit": "words/req",
            "extra": "requests=20969 minor_gcs=226 major_gcs=15"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 49.03,
            "unit": "words/req",
            "extra": "requests=20969 minor_gcs=226 major_gcs=15"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22138,
            "unit": "instr/req",
            "extra": "requests=74976 minor_gcs=168 major_gcs=7"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=74976 minor_gcs=168 major_gcs=7"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.67,
            "unit": "words/req",
            "extra": "requests=74976 minor_gcs=168 major_gcs=7"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95636,
            "unit": "instr/req",
            "extra": "requests=14854 minor_gcs=158 major_gcs=15"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2664.2,
            "unit": "words/req",
            "extra": "requests=14854 minor_gcs=158 major_gcs=15"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.34,
            "unit": "words/req",
            "extra": "requests=14854 minor_gcs=158 major_gcs=15"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 334853,
            "unit": "instr/req",
            "extra": "requests=4148 minor_gcs=152 major_gcs=76"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2550.3,
            "unit": "words/req",
            "extra": "requests=4148 minor_gcs=152 major_gcs=76"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.99,
            "unit": "words/req",
            "extra": "requests=4148 minor_gcs=152 major_gcs=76"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21881,
            "unit": "instr/req",
            "extra": "requests=53795 minor_gcs=144 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 672.5,
            "unit": "words/req",
            "extra": "requests=53795 minor_gcs=144 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.18,
            "unit": "words/req",
            "extra": "requests=53795 minor_gcs=144 major_gcs=12"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 34117,
            "unit": "instr/req",
            "extra": "requests=32369 minor_gcs=257 major_gcs=18"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2009.4,
            "unit": "words/req",
            "extra": "requests=32369 minor_gcs=257 major_gcs=18"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 40.57,
            "unit": "words/req",
            "extra": "requests=32369 minor_gcs=257 major_gcs=18"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 30137,
            "unit": "instr/req",
            "extra": "requests=45665 minor_gcs=154 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 849.5,
            "unit": "words/req",
            "extra": "requests=45665 minor_gcs=154 major_gcs=13"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 24.13,
            "unit": "words/req",
            "extra": "requests=45665 minor_gcs=154 major_gcs=13"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67716,
            "unit": "instr/req",
            "extra": "requests=19247 minor_gcs=122 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1597.7,
            "unit": "words/req",
            "extra": "requests=19247 minor_gcs=122 major_gcs=10"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 43.97,
            "unit": "words/req",
            "extra": "requests=19247 minor_gcs=122 major_gcs=10"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 289052,
            "unit": "instr/req",
            "extra": "requests=5050 minor_gcs=201 major_gcs=101"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1197.4,
            "unit": "words/req",
            "extra": "requests=5050 minor_gcs=201 major_gcs=101"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 89.07,
            "unit": "words/req",
            "extra": "requests=5050 minor_gcs=201 major_gcs=101"
          }
        ]
      },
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
          "id": "b2274d5e24255ee8f4875d8b912e2dafff2292db",
          "message": "Merge pull request #92 from davesnx/t-bug-ghash-generic-unaligned\n\nTls_crypto C: generic GHASH and the CTR/GCM counters do not access memory through misaligned pointers",
          "timestamp": "2026-12-03T09:58:06+01:00",
          "tree_id": "c39a48c81ee9ab477406fabbcbf25ed561376ae0",
          "url": "https://github.com/davesnx/ache/commit/b2274d5e24255ee8f4875d8b912e2dafff2292db"
        },
        "date": 1796289207319,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13921,
            "unit": "instr/req",
            "extra": "requests=150705 minor_gcs=397 major_gcs=38"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 657.7,
            "unit": "words/req",
            "extra": "requests=150705 minor_gcs=397 major_gcs=38"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 19.43,
            "unit": "words/req",
            "extra": "requests=150705 minor_gcs=397 major_gcs=38"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36418,
            "unit": "instr/req",
            "extra": "requests=61529 minor_gcs=493 major_gcs=131"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1548.4,
            "unit": "words/req",
            "extra": "requests=61529 minor_gcs=493 major_gcs=131"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 137.47,
            "unit": "words/req",
            "extra": "requests=61529 minor_gcs=493 major_gcs=131"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22074,
            "unit": "instr/req",
            "extra": "requests=117143 minor_gcs=391 major_gcs=37"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 834.5,
            "unit": "words/req",
            "extra": "requests=117143 minor_gcs=391 major_gcs=37"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 24.7,
            "unit": "words/req",
            "extra": "requests=117143 minor_gcs=391 major_gcs=37"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 93907,
            "unit": "instr/req",
            "extra": "requests=27215 minor_gcs=554 major_gcs=83"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 4931.9,
            "unit": "words/req",
            "extra": "requests=27215 minor_gcs=554 major_gcs=83"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 240.96,
            "unit": "words/req",
            "extra": "requests=27215 minor_gcs=554 major_gcs=83"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 340716,
            "unit": "instr/req",
            "extra": "requests=6430 minor_gcs=310 major_gcs=131"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 6960.4,
            "unit": "words/req",
            "extra": "requests=6430 minor_gcs=310 major_gcs=131"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 353.91,
            "unit": "words/req",
            "extra": "requests=6430 minor_gcs=310 major_gcs=131"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14088,
            "unit": "instr/req",
            "extra": "requests=152396 minor_gcs=238 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=152396 minor_gcs=238 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 6,
            "unit": "words/req",
            "extra": "requests=152396 minor_gcs=238 major_gcs=11"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53599,
            "unit": "instr/req",
            "extra": "requests=36096 minor_gcs=390 major_gcs=28"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.1,
            "unit": "words/req",
            "extra": "requests=36096 minor_gcs=390 major_gcs=28"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 54.43,
            "unit": "words/req",
            "extra": "requests=36096 minor_gcs=390 major_gcs=28"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22163,
            "unit": "instr/req",
            "extra": "requests=124542 minor_gcs=281 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=124542 minor_gcs=281 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.78,
            "unit": "words/req",
            "extra": "requests=124542 minor_gcs=281 major_gcs=13"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95771,
            "unit": "instr/req",
            "extra": "requests=26645 minor_gcs=285 major_gcs=28"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2665,
            "unit": "words/req",
            "extra": "requests=26645 minor_gcs=285 major_gcs=28"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.64,
            "unit": "words/req",
            "extra": "requests=26645 minor_gcs=285 major_gcs=28"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 333900,
            "unit": "instr/req",
            "extra": "requests=7407 minor_gcs=268 major_gcs=134"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2549.7,
            "unit": "words/req",
            "extra": "requests=7407 minor_gcs=268 major_gcs=134"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.12,
            "unit": "words/req",
            "extra": "requests=7407 minor_gcs=268 major_gcs=134"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21948,
            "unit": "instr/req",
            "extra": "requests=98167 minor_gcs=263 major_gcs=22"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 674.2,
            "unit": "words/req",
            "extra": "requests=98167 minor_gcs=263 major_gcs=22"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.72,
            "unit": "words/req",
            "extra": "requests=98167 minor_gcs=263 major_gcs=22"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 34107,
            "unit": "instr/req",
            "extra": "requests=59704 minor_gcs=474 major_gcs=33"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2009.4,
            "unit": "words/req",
            "extra": "requests=59704 minor_gcs=474 major_gcs=33"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 40.51,
            "unit": "words/req",
            "extra": "requests=59704 minor_gcs=474 major_gcs=33"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 30294,
            "unit": "instr/req",
            "extra": "requests=81493 minor_gcs=277 major_gcs=24"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 852.1,
            "unit": "words/req",
            "extra": "requests=81493 minor_gcs=277 major_gcs=24"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 25.25,
            "unit": "words/req",
            "extra": "requests=81493 minor_gcs=277 major_gcs=24"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67551,
            "unit": "instr/req",
            "extra": "requests=33576 minor_gcs=215 major_gcs=19"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1601,
            "unit": "words/req",
            "extra": "requests=33576 minor_gcs=215 major_gcs=19"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 47.68,
            "unit": "words/req",
            "extra": "requests=33576 minor_gcs=215 major_gcs=19"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 287968,
            "unit": "instr/req",
            "extra": "requests=8056 minor_gcs=305 major_gcs=152"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1192.1,
            "unit": "words/req",
            "extra": "requests=8056 minor_gcs=305 major_gcs=152"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 85.69,
            "unit": "words/req",
            "extra": "requests=8056 minor_gcs=305 major_gcs=152"
          }
        ]
      },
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
          "id": "7b26ec547dbeb58864636f1e779d93204fbb160e",
          "message": "Merge pull request #83 from davesnx/t-bug-lwt-error-handler-exn\n\nache-lwt: an exception from error_handler reaches Server.run's on_error",
          "timestamp": "2026-12-03T09:59:05+01:00",
          "tree_id": "cfe86eadd59cd8ddb460ee299d6c14cc8cde54a3",
          "url": "https://github.com/davesnx/ache/commit/7b26ec547dbeb58864636f1e779d93204fbb160e"
        },
        "date": 1796289220503,
        "tool": "customSmallerIsBetter",
        "benches": [
          {
            "name": "lwt /fixed/5 keep-alive - instructions",
            "value": 13915,
            "unit": "instr/req",
            "extra": "requests=163936 minor_gcs=431 major_gcs=40"
          },
          {
            "name": "lwt /fixed/5 keep-alive - minor words",
            "value": 657.2,
            "unit": "words/req",
            "extra": "requests=163936 minor_gcs=431 major_gcs=40"
          },
          {
            "name": "lwt /fixed/5 keep-alive - promoted words",
            "value": 19.33,
            "unit": "words/req",
            "extra": "requests=163936 minor_gcs=431 major_gcs=40"
          },
          {
            "name": "lwt /fixed/5 close - instructions",
            "value": 36784,
            "unit": "instr/req",
            "extra": "requests=63716 minor_gcs=502 major_gcs=139"
          },
          {
            "name": "lwt /fixed/5 close - minor words",
            "value": 1613.7,
            "unit": "words/req",
            "extra": "requests=63716 minor_gcs=502 major_gcs=139"
          },
          {
            "name": "lwt /fixed/5 close - promoted words",
            "value": 143.28,
            "unit": "words/req",
            "extra": "requests=63716 minor_gcs=502 major_gcs=139"
          },
          {
            "name": "lwt browser head keep-alive - instructions",
            "value": 22100,
            "unit": "instr/req",
            "extra": "requests=122686 minor_gcs=410 major_gcs=39"
          },
          {
            "name": "lwt browser head keep-alive - minor words",
            "value": 834.4,
            "unit": "words/req",
            "extra": "requests=122686 minor_gcs=410 major_gcs=39"
          },
          {
            "name": "lwt browser head keep-alive - promoted words",
            "value": 24.67,
            "unit": "words/req",
            "extra": "requests=122686 minor_gcs=410 major_gcs=39"
          },
          {
            "name": "lwt POST 64 KiB /sink - instructions",
            "value": 92618,
            "unit": "instr/req",
            "extra": "requests=29600 minor_gcs=597 major_gcs=85"
          },
          {
            "name": "lwt POST 64 KiB /sink - minor words",
            "value": 4910.5,
            "unit": "words/req",
            "extra": "requests=29600 minor_gcs=597 major_gcs=85"
          },
          {
            "name": "lwt POST 64 KiB /sink - promoted words",
            "value": 231.45,
            "unit": "words/req",
            "extra": "requests=29600 minor_gcs=597 major_gcs=85"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - instructions",
            "value": 343205,
            "unit": "instr/req",
            "extra": "requests=6908 minor_gcs=298 major_gcs=138"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - minor words",
            "value": 7039.7,
            "unit": "words/req",
            "extra": "requests=6908 minor_gcs=298 major_gcs=138"
          },
          {
            "name": "lwt WebSocket 64 KiB echo - promoted words",
            "value": 345.41,
            "unit": "words/req",
            "extra": "requests=6908 minor_gcs=298 major_gcs=138"
          },
          {
            "name": "eio /fixed/5 keep-alive - instructions",
            "value": 14085,
            "unit": "instr/req",
            "extra": "requests=177408 minor_gcs=276 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 keep-alive - minor words",
            "value": 398.7,
            "unit": "words/req",
            "extra": "requests=177408 minor_gcs=276 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 keep-alive - promoted words",
            "value": 6.01,
            "unit": "words/req",
            "extra": "requests=177408 minor_gcs=276 major_gcs=13"
          },
          {
            "name": "eio /fixed/5 close - instructions",
            "value": 53522,
            "unit": "instr/req",
            "extra": "requests=39083 minor_gcs=422 major_gcs=30"
          },
          {
            "name": "eio /fixed/5 close - minor words",
            "value": 2730.1,
            "unit": "words/req",
            "extra": "requests=39083 minor_gcs=422 major_gcs=30"
          },
          {
            "name": "eio /fixed/5 close - promoted words",
            "value": 53.76,
            "unit": "words/req",
            "extra": "requests=39083 minor_gcs=422 major_gcs=30"
          },
          {
            "name": "eio browser head keep-alive - instructions",
            "value": 22157,
            "unit": "instr/req",
            "extra": "requests=136160 minor_gcs=306 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - minor words",
            "value": 575.7,
            "unit": "words/req",
            "extra": "requests=136160 minor_gcs=306 major_gcs=13"
          },
          {
            "name": "eio browser head keep-alive - promoted words",
            "value": 8.71,
            "unit": "words/req",
            "extra": "requests=136160 minor_gcs=306 major_gcs=13"
          },
          {
            "name": "eio POST 64 KiB /sink - instructions",
            "value": 95676,
            "unit": "instr/req",
            "extra": "requests=29670 minor_gcs=317 major_gcs=31"
          },
          {
            "name": "eio POST 64 KiB /sink - minor words",
            "value": 2665.1,
            "unit": "words/req",
            "extra": "requests=29670 minor_gcs=317 major_gcs=31"
          },
          {
            "name": "eio POST 64 KiB /sink - promoted words",
            "value": 91.57,
            "unit": "words/req",
            "extra": "requests=29670 minor_gcs=317 major_gcs=31"
          },
          {
            "name": "eio WebSocket 64 KiB echo - instructions",
            "value": 333791,
            "unit": "instr/req",
            "extra": "requests=7696 minor_gcs=278 major_gcs=139"
          },
          {
            "name": "eio WebSocket 64 KiB echo - minor words",
            "value": 2550.2,
            "unit": "words/req",
            "extra": "requests=7696 minor_gcs=278 major_gcs=139"
          },
          {
            "name": "eio WebSocket 64 KiB echo - promoted words",
            "value": 91.01,
            "unit": "words/req",
            "extra": "requests=7696 minor_gcs=278 major_gcs=139"
          },
          {
            "name": "miou /fixed/5 keep-alive - instructions",
            "value": 21940,
            "unit": "instr/req",
            "extra": "requests=97753 minor_gcs=262 major_gcs=22"
          },
          {
            "name": "miou /fixed/5 keep-alive - minor words",
            "value": 673.7,
            "unit": "words/req",
            "extra": "requests=97753 minor_gcs=262 major_gcs=22"
          },
          {
            "name": "miou /fixed/5 keep-alive - promoted words",
            "value": 19.57,
            "unit": "words/req",
            "extra": "requests=97753 minor_gcs=262 major_gcs=22"
          },
          {
            "name": "miou /fixed/5 close - instructions",
            "value": 34120,
            "unit": "instr/req",
            "extra": "requests=61947 minor_gcs=492 major_gcs=35"
          },
          {
            "name": "miou /fixed/5 close - minor words",
            "value": 2009.4,
            "unit": "words/req",
            "extra": "requests=61947 minor_gcs=492 major_gcs=35"
          },
          {
            "name": "miou /fixed/5 close - promoted words",
            "value": 40.49,
            "unit": "words/req",
            "extra": "requests=61947 minor_gcs=492 major_gcs=35"
          },
          {
            "name": "miou browser head keep-alive - instructions",
            "value": 30411,
            "unit": "instr/req",
            "extra": "requests=81683 minor_gcs=278 major_gcs=25"
          },
          {
            "name": "miou browser head keep-alive - minor words",
            "value": 854.3,
            "unit": "words/req",
            "extra": "requests=81683 minor_gcs=278 major_gcs=25"
          },
          {
            "name": "miou browser head keep-alive - promoted words",
            "value": 25.84,
            "unit": "words/req",
            "extra": "requests=81683 minor_gcs=278 major_gcs=25"
          },
          {
            "name": "miou POST 64 KiB /sink - instructions",
            "value": 67553,
            "unit": "instr/req",
            "extra": "requests=34035 minor_gcs=217 major_gcs=19"
          },
          {
            "name": "miou POST 64 KiB /sink - minor words",
            "value": 1601.1,
            "unit": "words/req",
            "extra": "requests=34035 minor_gcs=217 major_gcs=19"
          },
          {
            "name": "miou POST 64 KiB /sink - promoted words",
            "value": 47.53,
            "unit": "words/req",
            "extra": "requests=34035 minor_gcs=217 major_gcs=19"
          },
          {
            "name": "miou WebSocket 64 KiB echo - instructions",
            "value": 287795,
            "unit": "instr/req",
            "extra": "requests=8173 minor_gcs=307 major_gcs=153"
          },
          {
            "name": "miou WebSocket 64 KiB echo - minor words",
            "value": 1191.7,
            "unit": "words/req",
            "extra": "requests=8173 minor_gcs=307 major_gcs=153"
          },
          {
            "name": "miou WebSocket 64 KiB echo - promoted words",
            "value": 85.04,
            "unit": "words/req",
            "extra": "requests=8173 minor_gcs=307 major_gcs=153"
          }
        ]
      }
    ]
  }
}