# Deployment checklist

## Before deployment

- Confirm the target compiler is `solc` 0.8.20 or newer.
- Record the intended start and end timestamps for the emission schedule.
- Convert every rate to the same base unit used by the reward distributor.
- Check that timestamps are strictly increasing and fit in `uint64`.
- Check that rates fit in `uint128` and stay below `MAX_RATE`.

## Constructor arguments

- `times`: sorted control-point timestamps.
- `rates`: matching emission rates.
- The deploying address becomes the curve owner.

## After deployment

- Call `curveLength()` and `curvePoint(uint256)` to verify stored points.
- Call `emissionAt(uint256)` at the first, middle, and last timestamps.
- Confirm that `emissionAtBatch(uint256[])` returns the same values.
- Publish the contract address and the exact curve used at deployment.

## Ownership

- Transfer ownership only after the new owner confirms control of the address.
- Keep an off-chain copy of the active curve for reconciliation.
