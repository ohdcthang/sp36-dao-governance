// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {IBreaker} from "./interfaces/IBreaker.sol";
import {IMemberRegistry} from "./interfaces/IMemberRegistry.sol";

/// @title SP36 breaker board (W1 skeleton)
/// @notice Done in W1: rules, the pause view other contracts read, and the
///         config checks that make a 1-of-N breaker impossible to deploy.
///         request()/sign() land in W2.
contract BreakerBoard is IBreaker {
    error NotImplemented();
    error ZeroAddress();
    error BadRule(BreakerAction action);

    IMemberRegistry public immutable registry;
    bytes32 public immutable signerCommittee; // e.g. keccak256("SECURITY_COUNCIL")

    mapping(BreakerAction => BreakerRule) internal _rules;
    mapping(bytes32 => bool) internal _paused;

    constructor(IMemberRegistry registry_, bytes32 signerCommittee_, BreakerRule[4] memory rules_) {
        if (address(registry_) == address(0)) revert ZeroAddress();
        registry = registry_;
        signerCommittee = signerCommittee_;
        for (uint8 i = 0; i < 4; i++) {
            BreakerRule memory r = rules_[i];
            // The core rule of this sub-project: no breaker can be tripped by
            // one person, and signers must span more than one organisation.
            if (r.threshold < 2 || r.minOrgs < 2 || r.minOrgs > r.threshold || r.ttl == 0) {
                revert BadRule(BreakerAction(i));
            }
            _rules[BreakerAction(i)] = r;
        }
    }

    function isPaused(bytes32 scope) external view returns (bool) {
        return _paused[scope];
    }

    function rule(BreakerAction action) external view returns (BreakerRule memory) {
        return _rules[action];
    }

    function request(BreakerAction, bytes32, bytes calldata) external pure returns (uint256) {
        revert NotImplemented(); // W2: signer check, store request, requester = signature #1
    }

    function sign(uint256) external pure {
        revert NotImplemented(); // W2: distinct signer, count orgs, trip at threshold && minOrgs
    }
}
