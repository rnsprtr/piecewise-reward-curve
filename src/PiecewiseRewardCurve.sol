// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title PiecewiseRewardCurve
/// @notice Stores a sorted reward curve and exposes linear interpolation.
/// @dev The curve is a set of time/rate points. Values before the first point
/// and after the last point are flat. Every mutation replaces the full curve.
contract PiecewiseRewardCurve {
    /// @notice A single control point on the emission curve.
    struct Point {
        uint64 at;
        uint128 rate;
    }

    /// @notice Owner allowed to replace the curve.
    address public owner;

    /// @notice Maximum number of points accepted by the contract.
    uint256 public constant MAX_POINTS = 32;

    /// @notice Largest timestamp accepted for a control point.
    uint64 public constant MAX_TIME = 10_000_000_000;

    /// @notice Largest emission rate accepted for a control point.
    uint128 public constant MAX_RATE = 1e24;

    Point[] private _points;

    /// @notice Emitted when the full curve is replaced.
    event CurveUpdated(address indexed operator, uint256 pointCount, uint64 startTime, uint64 endTime);

    /// @notice Emitted when ownership is transferred.
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    error NotOwner();
    error EmptyCurve();
    error CurveTooShort();
    error CurveTooLong();
    error LengthMismatch();
    error TimeNotAscending(uint256 index);
    error TimeTooLarge(uint256 value);
    error RateTooLarge(uint256 value);
    error PointOutOfRange(uint256 index);
    error ZeroAddress();

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner();
        _;
    }

    /// @param times Sorted timestamps for the initial curve.
    /// @param rates Emission rates paired with `times`.
    constructor(uint64[] memory times, uint128[] memory rates) {
        owner = msg.sender;
        _setCurve(times, rates);
    }

    /// @notice Replace the active curve with a new sorted set of points.
    /// @param times Sorted timestamps for the new curve.
    /// @param rates Emission rates paired with `times`.
    function setCurve(uint64[] calldata times, uint128[] calldata rates) external onlyOwner {
        _setCurve(times, rates);
    }

    /// @notice Return the interpolated emission rate at `timestamp`.
    /// @param timestamp Time to evaluate.
    /// @return rate Interpolated rate in the curve's native units.
    function emissionAt(uint256 timestamp) public view returns (uint256 rate) {
        uint256 count = _points.length;
        if (count == 0) revert EmptyCurve();

        Point memory first = _points[0];
        if (timestamp <= first.at) {
            return first.rate;
        }

        Point memory last = _points[count - 1];
        if (timestamp >= last.at) {
            return last.rate;
        }

        uint256 low = 0;
        uint256 high = count - 1;
        while (low + 1 < high) {
            uint256 mid = (low + high) / 2;
            if (_points[mid].at <= timestamp) {
                low = mid;
            } else {
                high = mid;
            }
        }

        Point memory left = _points[low];
        Point memory right = _points[high];
        uint256 elapsed = timestamp - left.at;
        uint256 span = right.at - left.at;
        uint256 leftRate = uint256(left.rate);
        uint256 rightRate = uint256(right.rate);

        if (rightRate >= leftRate) {
            return leftRate + ((rightRate - leftRate) * elapsed) / span;
        }
        return leftRate - ((leftRate - rightRate) * elapsed) / span;
    }

    /// @notice Evaluate several timestamps in one call.
    /// @param timestamps Timestamps to evaluate.
    /// @return rates Interpolated rates in the same order as `timestamps`.
    function emissionAtBatch(uint256[] calldata timestamps) external view returns (uint256[] memory rates) {
        rates = new uint256[](timestamps.length);
        for (uint256 i = 0; i < timestamps.length; i++) {
            rates[i] = emissionAt(timestamps[i]);
        }
    }

    /// @notice Number of control points in the active curve.
    function curveLength() external view returns (uint256) {
        return _points.length;
    }

    /// @notice Read a control point by index.
    /// @param index Zero-based point index.
    /// @return at Timestamp of the point.
    /// @return rate Emission rate of the point.
    function curvePoint(uint256 index) external view returns (uint64 at, uint128 rate) {
        if (index >= _points.length) revert PointOutOfRange(index);
        Point storage point = _points[index];
        return (point.at, point.rate);
    }

    /// @notice Transfer curve administration to `newOwner`.
    /// @param newOwner Address that will control the curve.
    function transferOwnership(address newOwner) external onlyOwner {
        if (newOwner == address(0)) revert ZeroAddress();
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }

    function _setCurve(uint64[] memory times, uint128[] memory rates) internal {
        uint256 length = times.length;
        if (length == 0) revert EmptyCurve();
        if (length < 2) revert CurveTooShort();
        if (length > MAX_POINTS) revert CurveTooLong();
        if (length != rates.length) revert LengthMismatch();

        delete _points;
        uint64 previous = 0;
        bool hasPrevious = false;
        for (uint256 i = 0; i < length; i++) {
            uint64 at = times[i];
            uint128 rate = rates[i];
            if (at > MAX_TIME) revert TimeTooLarge(at);
            if (rate > MAX_RATE) revert RateTooLarge(rate);
            if (hasPrevious && at <= previous) revert TimeNotAscending(i);
            _points.push(Point({at: at, rate: rate}));
            previous = at;
            hasPrevious = true;
        }

        emit CurveUpdated(msg.sender, length, times[0], times[length - 1]);
    }
}
