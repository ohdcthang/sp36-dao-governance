// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// @title SP36 multi-party breakers (frozen at M1, v0.1.0)
/// @notice Every breaker action needs M distinct signers from at least
///         `minOrgs` different organisations. The requester counts as the
///         first signer, so a request alone can never trip anything.
interface IBreaker {
    enum BreakerAction {
        Pause,     // stop a scope (one agent, one contract, or GLOBAL)
        Unpause,   // lift a pause
        Override,  // veto a queued governance proposal before it executes
        RotateKey  // replace a committee / breaker signer key
    }

    struct BreakerRule {
        uint8 threshold; // M signers needed
        uint8 minOrgs;   // signers must come from at least this many orgs
        uint32 ttl;      // request expires after this many seconds
    }

    event BreakerRequested(
        uint256 indexed requestId,
        BreakerAction action,
        bytes32 indexed scope,
        bytes payload,
        address requester
    );
    event BreakerSigned(uint256 indexed requestId, address indexed signer, uint8 signatures);
    event BreakerTripped(uint256 indexed requestId, BreakerAction action, bytes32 indexed scope);
    event KeyRotated(address indexed oldKey, address indexed newKey);

    /// scope == bytes32(0) means GLOBAL. Otherwise keccak256 of an agent id or
    /// contract address, following the framework identifier rules.
    function isPaused(bytes32 scope) external view returns (bool);

    function request(BreakerAction action, bytes32 scope, bytes calldata payload)
        external
        returns (uint256 requestId);

    function sign(uint256 requestId) external;

    function rule(BreakerAction action) external view returns (BreakerRule memory);
}
