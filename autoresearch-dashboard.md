# Autoresearch Dashboard: ache-parser-2026-11-15

**Batches:** 3 | **Runs:** 13 (incl. baseline) | **Kept:** 6 | **Runner-ups:** 3 | **Discarded:** 2 | **Failed:** 0
**Baseline:** core_geomean_ratio: 0.6543 (#1)
**Best:** core_geomean_ratio: 0.5497 (#13, -16.0 %); final run on 5ce64da 0.5558
**Confidence:** 5.0x (best improvement 0.1046 / MAD 0.021)
**Stop:** user scope ("a few more iterations") after 3 batches | 12/30 experiments | 0/3 plateau batches

| # | batch | hypothesis | candidate ref | core_geomean_ratio (vs same-window best) | status |
|---|---|---|---|---|---|
| 1 | 0 | baseline | baseline | 0.6543 | keep |
| 2 | 1 | chunk-hex-no-printf | sha256:5b32049d | 0.6434 (-1.0 %) | runner_up |
| 3 | 1 | host-one-pass | sha256:c49fd822 | 0.6335 (-1.9 %) | runner_up |
| 4 | 1 | parser-unsafe-get | sha256:d583f4ec | 0.6216 (-4.2 %) | keep 1e055d9 |
| 5 | 1 | combo 2+3 on 4 | sha256:5b32049d+c49fd822 | 0.5875 (-5.5 %) | keep dbc635d |
| 6 | 2 | serialize-const-writes | sha256:5040b8b8 | 0.5875 (-1.2 %) | runner_up |
| 7 | 2 | per-request-overhead | sha256:6a8e7d46 | 0.5814 (-1.9 %) | keep 45e79a2 |
| 8 | 2 | small-body-alloc | sha256:e230222f | 0.5927 (+0.1 %) | discard |
| 9 | 2 | combo 6 on 7 | sha256:5040b8b8 | 0.5668 (-2.6 %) | keep 5f04ccb |
| 10 | 3 | skip-unchanged-modify | sha256:342dbec3 | 0.5637 (-1.3 %) | keep 43c2778 |
| 11 | 3 | content-length-and-version | sha256:2692b9f3 | 0.5665 (-1.2 %) | runner_up |
| 12 | 3 | request-header-scan | sha256:f7ca6a14 | 0.5788 (+1.1 %) | discard |
| 13 | 3 | combo 11 on 10 | sha256:2692b9f3 | 0.5497 (-2.3 %) | keep 5ce64da |
