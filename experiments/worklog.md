# Worklog: ache-parser-2026-11-15

Session start: 2026-11-15 22:15 UTC. Base: v1 @ 3177a07 (hand-written parser).
Branch: autoresearch/ache-parser-2026-11-15, worktree .workplace/worktrees/ar2.

## Data summary

14 in-process scenarios against httpun and httpaf (benchmarks/vs/core_bench).

### Run 1, batch 0: baseline - core_geomean_ratio=0.6543 (KEEP)
- Timestamp: 2026-11-15 22:21
- Base: 3177a07
- Result: 0.6535, 0.6601, 0.6543 (CPU 154, 174, 167); worst 1.03-1.05; losing 2:
  get_small_split_head ~1.01, get_stream_chunked_16x4k 1.02-1.05.
  get_small 0.92, get_fixed_64k 0.94.
- Next: profile split head and streamed chunked response; batch 1.

## Key Insights

## Next Ideas

See autoresearch.ideas.md.
