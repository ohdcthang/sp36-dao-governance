// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {IGovernable} from "./interfaces/IGovernable.sol";
import {IBreaker} from "./interfaces/IBreaker.sol";

/// @title Base contract for WP8 contracts that SP36 governs
/// @notice Inherit, then put `onlyGovernance` on policy setters and
///         `whenNotPaused` on anything an agent can call.
abstract contract Governable is IGovernable {
    error NotGovernance(address caller);
    error Paused(bytes32 scope);
    error ZeroAddress();

    address public override governance;
    address public immutable override breaker;
    bytes32 public immutable override pauseScope;

    constructor(address governance_, address breaker_, bytes32 pauseScope_) {
        if (governance_ == address(0) || breaker_ == address(0)) revert ZeroAddress();
        governance = governance_;
        breaker = breaker_;
        pauseScope = pauseScope_;
    }

    modifier onlyGovernance() {
        if (msg.sender != governance) revert NotGovernance(msg.sender);
        _;
    }

    modifier whenNotPaused() {
        if (IBreaker(breaker).isPaused(bytes32(0))) revert Paused(bytes32(0));
        if (IBreaker(breaker).isPaused(pauseScope)) revert Paused(pauseScope);
        _;
    }

    /// Moving to a new governance contract is itself a governance action (T3).
    function setGovernance(address newGovernance) external onlyGovernance {
        if (newGovernance == address(0)) revert ZeroAddress();
        emit GovernanceChanged(governance, newGovernance);
        governance = newGovernance;
    }
}
