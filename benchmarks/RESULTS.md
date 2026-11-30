# Benchmark results

Results of the full comparison benchmark (see [README.md](README.md)) on
`main` at d594e73, after pull requests #6, #7 and #8, and a comparison with
the run on 96b488b, before them.

## Runs

| | before | after |
|---|---|---|
| commit | 96b488b (2026-11-26) | d594e73 (2026-11-30) |
| run | [45741556175](https://github.com/davesnx/ache/actions/runs/45741556175) | [46461158136](https://github.com/davesnx/ache/actions/runs/46461158136) |
| CPU | Intel Xeon 6975P-C, AWS kernel | Intel Xeon Platinum 8573C, Azure kernel |
| runs flagged for a busy SMT sibling | 896 of 1,435 | 1 of 1,435 |

Both runs: `.github/workflows/bench.yml` on a GitHub-hosted `ubuntu-latest`
runner with 4 vCPUs, OCaml 5.4.0, the full profile (5 runs of 5 s per cell
and server, 1 s warm-up), server on CPU 1, wrk on CPUs 2 and 3 with 2
threads. Package versions are in the report header. The artifact
`bench-<commit>` of each run holds `full-ci.json`, `full-ci.md` (the whole
report, with detail tables, failed runs and wire differences) and
`bench-check.txt`.

To run it again: start `bench.yml` by hand on a commit
(`gh workflow run bench.yml --ref <branch>`), or run `make bench` on a
machine with `make bench-deps` installed.

## In-process (core), d594e73

ns per message, median (min), and the ratio (ache ns / library ns); minor
words per message. Below 1.00, ache is faster.

| scenario | ache ns | httpun ns | httpaf ns | ache words | httpun words | httpaf words |
|---|---:|---:|---:|---:|---:|---:|
| get_small | 621 (620) | 881 (880) (0.71) | 828 (826) (0.75) | 115.0 | 513.0 | 462.0 |
| get_32_fields | 2,827 (2,821) | 7,281 (7,261) (0.39) | 6,987 (6,937) (0.40) | 518.0 | 4,450.0 | 3,903.0 |
| get_small_split_head | 730 (730) | 951 (951) (0.77) | 905 (904) (0.81) | 115.0 | 589.0 | 538.0 |
| get_small_pipelined_8 | 4,021 (4,013) | 6,147 (6,131) (0.65) | 6,478 (6,464) (0.62) | 822.0 | 3,971.0 | 3,626.0 |
| get_browser_head | 1,066 (1,063) | 2,940 (2,937) (0.36) | 2,867 (2,861) (0.37) | 209.0 | 1,424.0 | 1,261.0 |
| get_browser_head_pipelined_8 | 7,500 (7,474) | 22,810 (22,787) (0.33) | 22,778 (22,761) (0.33) | 1,574.0 | 11,259.0 | 10,018.0 |
| post_1k_content_length | 954 (952) | 1,568 (1,566) (0.61) | 1,510 (1,499) (0.63) | 164.0 | 834.0 | 928.0 |
| post_64k_content_length | 2,923 (2,907) | 9,083 (8,997) (0.32) | 17,359 (16,717) (0.17) | 356.0 | 3,714.0 | 3,552.0 |
| post_64k_chunked | 4,533 (4,531) | 15,801 (15,702) (0.29) | 26,136 (25,760) (0.17) | 657.0 | 7,558.0 | 7,667.0 |
| get_fixed_64k | 649 (648) | 894 (890) (0.73) | 839 (838) (0.77) | 115.0 | 513.0 | 462.0 |
| get_stream_chunked_16x4k | 5,633 (5,626) | 8,598 (8,567) (0.66) | 8,806 (8,786) (0.64) | 1,420.0 | 2,446.0 | 2,360.0 |
| client_fixed_12 | 1,061 (1,048) | 1,635 (1,633) (0.65) | 1,504 (1,499) (0.71) | 275.0 | 900.0 | 855.0 |
| client_fixed_64k | 3,072 (3,068) | 9,618 (9,577) (0.32) | 17,409 (16,810) (0.18) | 515.0 | 3,892.0 | 3,764.0 |
| client_chunked_16x4k | 4,546 (4,536) | 16,447 (16,419) (0.28) | 26,242 (25,908) (0.17) | 804.0 | 7,841.0 | 7,938.0 |

ache is faster than both baselines in every scenario. `make bench-check` in
the same run reports 12 scenarios faster and 2 above their bound:
`get_32_fields` (0.41 against 0.35) and `get_small_pipelined_8` (0.65
against 0.64). The bounds come from another CPU; CI shows this as a warning.

## Wire, d594e73

Median requests/s. The ratio in parentheses is that server's requests/s
divided by ache's on the same runtime: above 1.00, the other server is
faster. † marks a cell where the server used less than 90 % of one core.

| cell | ache-lwt | httpun-lwt | httpaf-lwt | ache-eio | httpun-eio | ache-miou | httpcats-miou |
|---|---:|---:|---:|---:|---:|---:|---:|
| base: GET /fixed/12, 64 connections | 104,488 | 96,273 (0.92) | 110,206 (1.05) | 143,037 | 55,968 (0.39) | 95,873 | 78,162 (0.82) |
| c1: 1 connections | 32,256 † | 32,098 (1.00) † | 31,926 (0.99) † | 31,457 † | 27,927 (0.89) † | 31,178 † | 29,432 (0.94) † |
| c16: 16 connections | 120,774 | 114,337 (0.95) | 127,218 (1.05) | 142,026 | 63,961 (0.45) | 101,487 | 77,748 (0.77) |
| c256: 256 connections | 82,763 | 78,293 (0.95) | 88,498 (1.07) | 118,497 | 52,327 (0.44) | 79,712 | 64,915 (0.81) |
| c1024: 1024 connections | skip | skip | skip | 100,968 | 59,557 (0.59) | 70,462 | 60,705 (0.86) |
| pipeline16: pipelining depth 16 | 716,534 | 185,319 (0.26) | FAIL | 799,263 | 361,683 (0.45) | 648,217 | 121,021 (0.19) |
| close: Connection: close on each request, GET /close/12 | 43,297 | 42,476 (0.98) | 43,251 (1.00) | 38,114 | 19,655 (0.52) † | 47,967 | 33,756 (0.70) |
| fixed-0: GET /fixed/0 | 105,440 | 99,499 (0.94) | 110,469 (1.05) | 143,588 | 56,572 (0.39) | 95,317 | 94,640 (0.99) |
| fixed-1k: GET /fixed/1024 | 100,685 | 94,009 (0.93) | 106,879 (1.06) | 139,472 | 55,478 (0.40) | 93,004 | 71,716 (0.77) |
| fixed-16k: GET /fixed/16384 | 91,107 | 83,887 (0.92) | 94,886 (1.04) | 119,156 | 52,401 (0.44) | 82,718 | 63,791 (0.77) |
| fixed-256k: GET /fixed/262144 | 21,105 | 20,936 (0.99) | 21,435 (1.02) | 22,837 | 19,807 (0.87) | 20,546 | 19,265 (0.94) |
| fixed-4m: GET /fixed/4194304 | 1,519 | 1,526 (1.00) | 1,535 (1.01) | 1,536 [5/5, 1 flagged] | 1,569 (1.02) | 1,525 | 1,531 (1.00) |
| stream-1kx16: chunked, 1 KiB x 16 | 12,171 | 11,837 (0.97) | 11,778 (0.97) | 10,180 | 8,817 (0.87) | 12,610 | 4,995 (0.40) |
| stream-16kx16: chunked, 16 KiB x 16 | 8,782 | 8,426 (0.96) | 8,248 (0.94) | 5,984 | 5,588 (0.93) | 8,372 | 4,265 (0.51) |
| stream-64kx64: chunked, 64 KiB x 64 | 1,050 | 1,023 (0.97) | 1,024 (0.98) | 727 | 728 (1.00) | 1,032 | 692 (0.67) |
| streamcl-16kx16: content-length, 16 KiB x 16 | 9,106 | 9,237 (1.01) | 8,880 (0.98) | 6,270 | 6,096 (0.97) | 8,866 | 8,472 (0.96) |
| sink-1k: POST /sink 1 KiB | 94,373 | 84,810 (0.90) | 92,577 (0.98) | 131,597 | 50,272 (0.38) | 88,726 | 82,236 (0.93) |
| sink-64k: POST /sink 64 KiB | 24,910 | 26,184 (1.05) | 16,598 (0.67) | 27,714 | 10,537 (0.38) | 34,691 | 13,634 (0.39) |
| sink-4m: POST /sink 4 MiB | 500 | 546 (1.09) | 317 (0.63) | 571 | 192 (0.34) | 909 | 250 (0.28) |
| sink-64k-chunked: POST /sink 64 KiB chunked | 23,518 | 22,416 (0.95) | 14,477 (0.62) | 25,948 | 9,007 (0.35) | 33,077 | 11,994 (0.36) |
| echo-64k: POST /echo 64 KiB | 9,413 | 17,612 (1.87) | 11,917 (1.27) | 7,621 | 4,693 (0.62) | 9,945 | 4,024 (0.40) |
| fields-8: 8 header fields | 92,966 | 77,138 (0.83) | 83,840 (0.90) | 131,810 | 44,443 (0.34) | 90,442 | 65,419 (0.72) |
| fields-32: 32 header fields | 77,208 | 51,151 (0.66) | 55,376 (0.72) | 102,714 | 30,119 (0.29) | 72,272 | 44,107 (0.61) |
| fields-96: 96 header fields | 51,621 | 28,598 (0.55) | 30,462 (0.59) | 65,481 | 21,278 (0.32) | 49,398 | 26,225 (0.53) |
| target-4k: 4 KiB request target | 40,985 | FAIL | FAIL | 46,681 | FAIL | 39,201 | 33,188 (0.85) |
| target-4k-read16k: 4 KiB request target, read buffer 16 KiB | 56,362 | 40,531 (0.72) | 40,545 (0.72) | 67,539 | 30,544 (0.45) | 51,413 | 33,197 (0.65) |
| buf-1k-base: read, response and response-body buffers 1k, base | 104,175 | 97,821 (0.94) | 109,928 (1.06) | 141,934 | 56,170 (0.40) | 97,095 | 76,653 (0.79) |
| buf-1k-fixed-256k: read, response and response-body buffers 1k, fixed-256k | 20,939 | 20,737 (0.99) | 21,286 (1.02) | 22,768 | 19,992 (0.88) | 20,495 | 19,183 (0.94) |
| buf-1k-sink-4m: read, response and response-body buffers 1k, sink-4m | 188 | 199 (1.06) | 269 (1.43) | 230 | 51 (0.22) | 337 | 272 (0.81) |
| buf-64k-base: read, response and response-body buffers 64k, base | 102,741 | 95,845 (0.93) | 106,266 (1.03) | 142,199 | 54,975 (0.39) | 96,136 | 77,867 (0.81) |
| buf-64k-fixed-256k: read, response and response-body buffers 64k, fixed-256k | 21,108 | 20,951 (0.99) | 21,208 (1.00) | 23,268 | 19,681 (0.85) | 20,879 | 19,074 (0.91) |
| buf-64k-sink-4m: read, response and response-body buffers 64k, sink-4m | 1,053 | 1,130 (1.07) | 433 (0.41) | 956 | 708 (0.74) | 1,674 | 320 (0.19) |
| buf-256k-base: read, response and response-body buffers 256k, base | 101,251 | 95,068 (0.94) | 105,989 (1.05) | 140,930 | 54,839 (0.39) | 95,567 | 77,782 (0.81) |
| buf-256k-fixed-256k: read, response and response-body buffers 256k, fixed-256k | 21,017 | 20,681 (0.98) | 21,208 (1.01) | 22,966 | 19,496 (0.85) | 20,710 | 19,030 (0.92) |
| buf-256k-sink-4m: read, response and response-body buffers 256k, sink-4m | 749 | 183 (0.24) | 494 (0.66) | 608 | 134 (0.22) | 887 | 323 (0.36) |
| gc-s4M-base: OCAMLRUNPARAM=s=4M, base | 108,053 | 101,724 (0.94) | 112,887 (1.04) | 144,911 | 100,669 (0.69) | 97,432 | 75,593 (0.78) |
| gc-s4M-fields-32: OCAMLRUNPARAM=s=4M, fields-32 | 79,884 | 54,379 (0.68) | 57,593 (0.72) | 106,582 | 53,256 (0.50) | 74,388 | 46,341 (0.62) |
| gc-s4M-sink-64k: OCAMLRUNPARAM=s=4M, sink-64k | 28,226 | 28,655 (1.02) | 24,816 (0.88) | 30,781 | 13,617 (0.44) | 35,716 | 19,929 (0.56) |
| gc-s4M-stream-16kx16: OCAMLRUNPARAM=s=4M, stream-16kx16 | 8,765 | 8,429 (0.96) | 8,219 (0.94) | 7,078 | 6,822 (0.96) | 8,819 | 4,370 (0.50) |
| eio-posix-base: EIO_BACKEND=posix, base | skip | skip | skip | 128,145 | 53,770 (0.42) | skip | skip |
| eio-posix-fixed-256k: EIO_BACKEND=posix, GET /fixed/262144 | skip | skip | skip | 22,547 | 18,763 (0.83) | skip | skip |

Failed and skipped cells: Lwt servers skip 1024 connections (the `select`
engine fails above 1024 file descriptors); httpaf-lwt answers only the
first of several requests sent in one write (pipeline16); httpaf and httpun
close the connection on a head larger than their read buffer (target-4k).

## Before and after

The two runs used different CPUs, and in the run on 96b488b most runs had a
busy SMT sibling. Requests/s across the two runs therefore mix the change in
ache with the change of machine: the baselines, whose code did not change,
moved too (geometric mean over all cells: httpun-lwt -16 %, httpun-eio
-3 %, httpcats-miou -12 %). The ratios inside one run and the minor words
are the better measure. Minor words do not depend on the CPU.

### In-process (core)

Ratio: ache ns over the ns of the faster baseline (httpun or httpaf) in the
same run.

| scenario | ache ns old | ache ns new | change | words old | words new | change | ratio vs faster baseline old -> new |
|---|---:|---:|---:|---:|---:|---:|---:|
| get_small | 597 | 621 | +4.0 % | 127 | 115 | -9.4 % | 0.83 -> 0.75 |
| get_32_fields | 2519 | 2827 | +12.2 % | 530 | 518 | -2.3 % | 0.43 -> 0.40 |
| get_small_split_head | 690 | 730 | +5.8 % | 127 | 115 | -9.4 % | 0.88 -> 0.81 |
| get_small_pipelined_8 | 3905 | 4021 | +3.0 % | 883 | 822 | -6.9 % | 0.71 -> 0.65 |
| get_browser_head | 1247 | 1066 | -14.5 % | 241 | 209 | -13.3 % | 0.50 -> 0.37 |
| get_browser_head_pipelined_8 | 8973 | 7500 | -16.4 % | 1795 | 1574 | -12.3 % | 0.46 -> 0.33 |
| post_1k_content_length | 883 | 954 | +8.1 % | 177 | 164 | -7.3 % | 0.68 -> 0.63 |
| post_64k_content_length | 5414 | 2923 | -46.0 % | 513 | 356 | -30.6 % | 0.63 -> 0.32 |
| post_64k_chunked | 6860 | 4533 | -33.9 % | 815 | 657 | -19.4 % | 0.48 -> 0.29 |
| get_fixed_64k | 623 | 649 | +4.2 % | 127 | 115 | -9.4 % | 0.85 -> 0.77 |
| get_stream_chunked_16x4k | 5571 | 5633 | +1.1 % | 1432 | 1420 | -0.8 % | 0.75 -> 0.66 |
| client_fixed_12 | 896 | 1061 | +18.4 % | 273 | 275 | +0.7 % | 0.67 -> 0.71 |
| client_fixed_64k | 5408 | 3072 | -43.2 % | 657 | 515 | -21.6 % | 0.59 -> 0.32 |
| client_chunked_16x4k | 6735 | 4546 | -32.5 % | 947 | 804 | -15.1 % | 0.45 -> 0.28 |

Minor words fell in 13 of 14 scenarios (`client_fixed_12`: 273 to 275).
The ratio against the faster baseline fell in 13 of 14 scenarios; the
largest changes are on 64 KiB bodies (0.63 to 0.32 for
`post_64k_content_length`). `client_fixed_12` went from 0.67 to 0.71. The ns
columns come from two CPUs: the baselines took 5 to 18 % more ns on the
second one, so a small rise in ache ns there is not a loss.

### Wire

ache req/s: the change of ache's median requests/s from 96b488b to d594e73.
"(noise)" marks a change smaller than the spread of that server in that cell
in either run, where the spread is (max - min) / median over the 5 runs.
Ratio: the baseline's requests/s over ache's in the same run, before ->
after; below 1.00, ache is faster.

| cell | ache-lwt req/s | httpun-lwt ratio | ache-eio req/s | httpun-eio ratio | ache-miou req/s | httpcats-miou ratio |
|---|---:|---:|---:|---:|---:|---:|
| base | +2 % (noise) | 1.22 -> 0.92 | -7 % | 0.38 -> 0.39 | +84 % | 1.64 -> 0.82 |
| c1 | -49 % (noise) | 1.24 -> 1.00 | -41 % | 0.66 -> 0.89 | -29 % (noise) | 1.04 -> 0.94 |
| c16 | -7 % (noise) | 1.09 -> 0.95 | -9 % | 0.44 -> 0.45 | +21 % | 1.08 -> 0.77 |
| c256 | +13 % | 1.35 -> 0.95 | +9 % | 0.49 -> 0.44 | +162 % | 2.37 -> 0.81 |
| c1024 | - | - -> - | +16 % | 0.60 -> 0.59 | +322 % | 3.57 -> 0.86 |
| pipeline16 | +6 % | 0.31 -> 0.26 | +4 % (noise) | 0.49 -> 0.45 | +38 % | 0.33 -> 0.19 |
| close | +70 % | 1.68 -> 0.98 | +98 % | 1.11 -> 0.52 | +160 % | 1.93 -> 0.70 |
| fixed-0 | +2 % (noise) | 1.24 -> 0.94 | -9 % | 0.38 -> 0.39 | +82 % | 2.08 -> 0.99 |
| fixed-1k | +1 % (noise) | 1.23 -> 0.93 | -7 % | 0.39 -> 0.40 | +82 % | 1.61 -> 0.77 |
| fixed-16k | +15 % | 1.19 -> 0.92 | +15 % | 0.50 -> 0.44 | +79 % | 1.50 -> 0.77 |
| fixed-256k | -18 % | 1.05 -> 0.99 | +29 % | 1.30 -> 0.87 | +12 % | 1.31 -> 0.94 |
| fixed-4m | -6 % | 1.02 -> 1.00 | +32 % | 1.42 -> 1.02 | -3 % (noise) | 1.02 -> 1.00 |
| stream-1kx16 | -0 % (noise) | 1.01 -> 0.97 | -11 % | 0.86 -> 0.87 | +12 % | 0.56 -> 0.40 |
| stream-16kx16 | +4 % (noise) | 1.15 -> 0.96 | -2 % (noise) | 0.93 -> 0.93 | +7 % | 0.67 -> 0.51 |
| stream-64kx64 | -8 % | 1.10 -> 0.97 | +16 % | 1.29 -> 1.00 | -8 % | 0.80 -> 0.67 |
| streamcl-16kx16 | +4 % (noise) | 1.22 -> 1.01 | +1 % (noise) | 0.97 -> 0.97 | +10 % | 1.25 -> 0.96 |
| sink-1k | +4 % | 1.18 -> 0.90 | +4 % | 0.42 -> 0.38 | +108 % | 2.20 -> 0.93 |
| sink-64k | +46 % | 1.77 -> 1.05 | +61 % | 0.59 -> 0.38 | +450 % | 2.31 -> 0.39 |
| sink-4m | +63 % | 1.66 -> 1.09 | +79 % | 0.56 -> 0.34 | +735 % | 2.36 -> 0.28 |
| sink-64k-chunked | +47 % | 1.56 -> 0.95 | +60 % | 0.54 -> 0.35 | +427 % | 2.04 -> 0.36 |
| echo-64k | +34 % | 2.80 -> 1.87 | +54 % | 0.95 -> 0.62 | +176 % | 1.24 -> 0.40 |
| fields-8 | +2 % (noise) | 1.04 -> 0.83 | -4 % | 0.34 -> 0.34 | +88 % | 1.53 -> 0.72 |
| fields-32 | +13 % | 0.89 -> 0.66 | +5 % | 0.32 -> 0.29 | +86 % | 1.30 -> 0.61 |
| fields-96 | +25 % | 0.82 -> 0.55 | +25 % | 0.43 -> 0.32 | +84 % | 1.13 -> 0.53 |
| target-4k | +14 % | - -> - | +11 % | - -> - | +86 % | 1.81 -> 0.85 |
| target-4k-read16k | +16 % | 0.96 -> 0.72 | +16 % | 0.55 -> 0.45 | +62 % | 1.21 -> 0.65 |
| buf-1k-base | +1 % (noise) | 1.23 -> 0.94 | -9 % | 0.38 -> 0.40 | +84 % | 1.63 -> 0.79 |
| buf-1k-fixed-256k | -19 % | 1.04 -> 0.99 | +28 % | 1.29 -> 0.88 | +11 % | 1.30 -> 0.94 |
| buf-1k-sink-4m | +64 % | 1.80 -> 1.06 | +38 % | 0.31 -> 0.22 | +1218 % | 10.88 -> 0.81 |
| buf-64k-base | -0 % (noise) | 1.20 -> 0.93 | -8 % | 0.38 -> 0.39 | +86 % | 1.65 -> 0.81 |
| buf-64k-fixed-256k | -17 % | 1.04 -> 0.99 | +38 % | 1.34 -> 0.85 | +17 % | 1.33 -> 0.91 |
| buf-64k-sink-4m | +217 % | 2.56 -> 1.07 | +358 % | 2.79 -> 0.74 | +669 % | 1.37 -> 0.19 |
| buf-256k-base | -0 % (noise) | 1.20 -> 0.94 | -7 % | 0.38 -> 0.39 | +89 % | 1.67 -> 0.81 |
| buf-256k-fixed-256k | -18 % | 1.03 -> 0.98 | +39 % | 1.35 -> 0.85 | +17 % | 1.34 -> 0.92 |
| buf-256k-sink-4m | +320 % | 1.10 -> 0.24 | +428 % | 1.17 -> 0.22 | +676 % | 2.76 -> 0.36 |
| gc-s4M-base | -3 % (noise) | 1.19 -> 0.94 | -8 % | 0.65 -> 0.69 | +63 % | 1.44 -> 0.78 |
| gc-s4M-fields-32 | -2 % (noise) | 0.77 -> 0.68 | -3 % | 0.48 -> 0.50 | +53 % | 1.06 -> 0.62 |
| gc-s4M-sink-64k | +43 % | 1.43 -> 1.02 | +36 % | 0.52 -> 0.44 | +305 % | 2.35 -> 0.56 |
| gc-s4M-stream-16kx16 | -7 % (noise) | 1.03 -> 0.96 | +7 % | 0.97 -> 0.96 | -4 % | 0.57 -> 0.50 |
| eio-posix-base | - | - -> - | +50 % | 0.65 -> 0.42 | - | - -> - |
| eio-posix-fixed-256k | - | - -> - | +28 % | 1.25 -> 0.83 | - | - -> - |

- ache-lwt: the ratio of httpun-lwt fell in all 37 cells that both servers
  pass. httpun-lwt was faster in 32 of them before and is faster in 7 now.
  The largest gains are request bodies (sink, echo) and `Connection: close`.
  On 256 KiB responses ache-lwt req/s fell 17 to 19 %, and httpun-lwt fell
  21 to 23 % in the same cells: a change of machine, not of ache.
- ache-eio: httpun-eio was faster in 10 of 40 cells before and is faster
  in 1 now (fixed-4m). ache-eio was already faster on small messages. The
  gains are on large responses (fixed-256k and fixed-4m, 1.30 and 1.42 to
  0.87 and 1.02), request bodies and `Connection: close`. In 10 cells
  with small messages, the ratio rose by 0.01 to 0.04 (base 0.38 to
  0.39, gc-s4M-base 0.65 to 0.69): there ache-eio lost a few percent
  against httpun-eio.
- ache-miou: httpcats-miou was faster in 34 of 39 cells before and is
  faster in none now. ache-miou requests/s rose by 50 % or more in 26 of 39
  cells, and by 8 to 13 times on 4 MiB uploads.
- c1 (1 connection) is client-bound (†) in both runs; its changes are noise.

## Where ache is slower

Cells of the d594e73 run where a baseline has a higher median than ache on
the same runtime. "Ranges overlap" means ache's best run is faster than the
baseline's worst run, so the order is not certain.

| cell | baseline | ratio | ranges overlap |
|---|---|---:|---|
| echo-64k | httpun-lwt | 1.87 | no |
| echo-64k | httpaf-lwt | 1.27 | no |
| buf-1k-sink-4m | httpaf-lwt | 1.43 | no |
| buf-1k-sink-4m | httpun-lwt | 1.06 | no |
| sink-4m | httpun-lwt | 1.09 | no |
| buf-64k-sink-4m | httpun-lwt | 1.07 | no |
| sink-64k | httpun-lwt | 1.05 | no |
| gc-s4M-sink-64k | httpun-lwt | 1.02 | yes |
| streamcl-16kx16 | httpun-lwt | 1.01 | yes |
| c256 | httpaf-lwt | 1.07 | no |
| fixed-1k | httpaf-lwt | 1.06 | no |
| buf-1k-base | httpaf-lwt | 1.06 | no |
| buf-64k-base | httpaf-lwt | 1.03 | no |
| base, c16, fixed-0, buf-256k-base | httpaf-lwt | 1.05 | yes |
| fixed-16k, gc-s4M-base | httpaf-lwt | 1.04 | yes |
| fixed-256k, buf-1k-fixed-256k | httpaf-lwt | 1.02 | yes |
| fixed-4m, buf-256k-fixed-256k | httpaf-lwt | 1.01 | yes |
| fixed-4m | httpun-eio | 1.02 | yes |

- All losses but one are on Lwt. httpaf-lwt leads fixed responses by 1 to
  7 %; httpun-lwt leads uploads of 64 KiB and more by 2 to 9 %, and
  httpaf-lwt leads the 4 MiB upload with 1 KiB buffers by 43 %.
- The largest loss is `POST /echo` 64 KiB on Lwt: httpun-lwt serves 1.87
  times as many requests as ache-lwt. ache-eio and ache-miou lead their
  baselines in that cell (0.62 and 0.40).
- ache-miou is not slower than httpcats-miou in any cell; fixed-4m is equal
  (1.00).
- In process, ache is faster than httpun and httpaf in all 14 scenarios.
