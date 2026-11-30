# Curve design

`PiecewiseRewardCurve` stores an ordered list of control points. Each point
pairs a timestamp with an emission rate. The curve is replaced as a whole,
which keeps reads simple and avoids partial updates.

## Interpolation

For a timestamp between two points the contract computes:

rate = left.rate + (right.rate - left.rate) * (t - left.at) / (right.at - left.at)

The division happens after the multiplication. Rates are bounded so the
intermediate product stays within `uint256`.

## Endpoints

- Before the first point the first rate is returned.
- After the last point the last rate is returned.
- A timestamp exactly on a point returns that point's rate.

## Validation

- At least two points are required.
- At most 32 points are accepted.
- Timestamps must be strictly increasing.
- Timestamps must not exceed `MAX_TIME`.
- Rates must not exceed `MAX_RATE`.

## Reading the curve

`emissionAt(uint256)` is the primary view. `emissionAtBatch(uint256[])`
evaluates several timestamps in one call. `curveLength()` and
`curvePoint(uint256)` expose the stored points for dashboards and scripts.

## Example

A curve with points `(0, 1e18)` and `(1000, 2e18)` returns `1.5e18` at
timestamp `500`. The same curve returns `1e18` before time zero and `2e18`
after time one thousand.
