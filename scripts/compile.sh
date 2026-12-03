#!/usr/bin/env bash
set -euo pipefail

mkdir -p build
solc --bin --abi src/PiecewiseRewardCurve.sol -o build --overwrite
printf 'compiled PiecewiseRewardCurve\n'
