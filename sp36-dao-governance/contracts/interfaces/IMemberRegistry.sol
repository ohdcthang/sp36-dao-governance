// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// @title What SP36 needs from the identity / permission registry
/// @notice SP36 consumes this, it does not own it. The real implementation is
///         expected from the identity sub-project; until it is merged we test
///         against contracts/mocks/MockMemberRegistry.sol.
///         Assumption: one account = one human. If the registry cannot promise
///         that, the "no single human" rule falls back to minOrgs only.
interface IMemberRegistry {
    function isMember(bytes32 committee, address account) external view returns (bool);

    /// Unix time the account joined the committee (0 if not a member).
    /// Used so someone added after a proposal opens cannot vote on it.
    function memberSince(bytes32 committee, address account) external view returns (uint64);

    function memberCount(bytes32 committee) external view returns (uint256);

    function orgOf(address account) external view returns (bytes32);

    /// Organisation that owns a governed contract or agent (for T3 consent).
    function ownerOrgOf(address target) external view returns (bytes32);

    /// Whether `account` may sign consent on behalf of `org`.
    function isOrgSigner(bytes32 org, address account) external view returns (bool);
}
