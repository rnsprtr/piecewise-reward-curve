# piecewise-reward-curve

A self-contained Solidity contract that interpolates piecewise linear reward
emissions from a sorted set of time and rate points. Values before the first
point and after the last point are flat.

`emissionAt(uint256)` returns the rate at any timestamp. The owner can replace
the full curve after the contract validates ordering, point count, and numeric
bounds. Compile with `./scripts/compile.sh`; the fixture in `tests/curve_cases.txt`
records endpoint and midpoint expectations. No external imports or dependencies
are required.
