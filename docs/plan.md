## Problem and approach
Provide a plan to make the Julia wrapper more idiomatic than the Python version by using multiple dispatch, small traits, and Julia-centric iteration patterns while preserving existing behavior.

## Workplan
- [x] Audit current API surface and identify Python-inspired patterns (type checks, procedural flows, manual lifetimes).
- [x] Define idiomatic goals (dispatch-based memory handling, buffer iteration, trait hooks for extensions).
- [x] Propose minimal API additions (traits, iterator helpers) and map them to existing functions/types.
- [x] Identify any compatibility risks and how to preserve current API behavior.
- [x] Draft documentation notes for the idiomatic patterns and extension points.

## Notes
- Prefer additive changes: avoid breaking existing methods like `announce_and_queue`, `grab!`, `pop!`.
- Use simple traits (e.g., `memory_kind(::T)` or `supports_requeue(::T)`) that can be extended downstream.
