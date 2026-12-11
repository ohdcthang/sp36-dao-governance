// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {Governable} from "../Governable.sol";

/// @title Small governed policy contract used for tests and the W3 demo
/// @notice Stands in for a real WP8 policy until we wire SP36 to one
///         (candidate: the alert threshold in AlertConsensus from labs/week06).
contract PolicyParams is Governable {
    event PolicyUpdated(bytes32 indexed key, uint256 oldValue, uint256 newValue);
    event AgentActionAccepted(address indexed agent, bytes32 indexed key, uint256 value);

    error OverLimit(bytes32 key, uint256 value, uint256 limit);

    mapping(bytes32 => uint256) public values;

    constructor(address governance_, address breaker_, bytes32 scope_)
        Governable(governance_, breaker_, scope_)
    {}

    function setValue(bytes32 key, uint256 newValue) external onlyGovernance {
        emit PolicyUpdated(key, values[key], newValue);
        values[key] = newValue;
    }

    /// What an agent calls. Blocked while paused, and capped by the current
    /// policy value, so a passed vote visibly changes what agents may do.
    function agentAction(bytes32 key, uint256 amount) external whenNotPaused {
        uint256 limit = values[key];
        if (amount > limit) revert OverLimit(key, amount, limit);
        emit AgentActionAccepted(msg.sender, key, amount);
    }
}
