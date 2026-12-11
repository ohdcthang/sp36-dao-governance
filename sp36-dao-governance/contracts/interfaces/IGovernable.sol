// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// @title Interface for contracts that SP36 governs
/// @notice Other WP8 sub-projects implement this (or inherit Governable.sol)
///         so a passed proposal can change their policy.
interface IGovernable {
    event GovernanceChanged(address indexed oldGovernance, address indexed newGovernance);

    function governance() external view returns (address);

    function breaker() external view returns (address);

    /// Scope this contract checks with IBreaker.isPaused (besides GLOBAL).
    function pauseScope() external view returns (bytes32);
}
