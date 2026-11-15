# Autoresearch Dashboard: ache-parser-2026-11-15

**Batches:** 1 | **Runs:** 5 (incl. baseline) | **Kept:** 2 | **Runner-ups:** 2 | **Discarded:** 0 | **Failed:** 0
**Baseline:** core_geomean_ratio: 0.6543 (#1)
**Best:** core_geomean_ratio: 0.5875 (#5, -10.2 %); final run on dbc635d 0.5961
**Confidence:** 5.6x (best improvement 0.0668 / MAD 0.0119)
**Stop:** target reached (worst_ratio 0.91 < 1.00, losing_scenarios 0) | 4/30 experiments | 0/3 plateau batches

| # | batch | hypothesis | candidate ref | core_geomean_ratio | status |
|---|---|---|---|---|---|
| 1 | 0 | baseline | baseline | 0.6543 | keep |
| 2 | 1 | chunk-hex-no-printf | sha256:5b32049d | 0.6434 (-1.7 % vs baseline; -1.0 % vs same-window best 0.6502) | runner_up |
| 3 | 1 | host-one-pass | sha256:c49fd822 | 0.6335 (-3.2 %; -1.9 % vs 0.6457) | runner_up |
| 4 | 1 | parser-unsafe-get | sha256:d583f4ec | 0.6216 (-5.0 %; -4.2 % vs 0.6490) | keep (1e055d9) |
| 5 | 1 | combo c1 + c2 on #4 | sha256:5b32049d+c49fd822 | 0.5875 (-10.2 %; -5.5 % vs 0.6215) | keep (dbc635d) |
