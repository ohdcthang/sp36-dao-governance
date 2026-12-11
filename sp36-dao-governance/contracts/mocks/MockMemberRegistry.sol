// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {IMemberRegistry} from "../interfaces/IMemberRegistry.sol";

/// @notice Test double for the identity registry. No access control on
///         purpose: tests only. Do not deploy to the shared testbed.
contract MockMemberRegistry is IMemberRegistry {
    mapping(bytes32 => mapping(address => uint64)) private _since;
    mapping(bytes32 => uint256) private _count;
    mapping(address => bytes32) private _org;
    mapping(address => bytes32) private _ownerOrg;
    mapping(bytes32 => mapping(address => bool)) private _orgSigner;

    function addMember(bytes32 committee, address account, bytes32 org) external {
        if (_since[committee][account] == 0) _count[committee]++;
        _since[committee][account] = uint64(block.timestamp);
        _org[account] = org;
    }

    function removeMember(bytes32 committee, address account) external {
        if (_since[committee][account] != 0) _count[committee]--;
        _since[committee][account] = 0;
    }

    function setOwnerOrg(address target, bytes32 org) external {
        _ownerOrg[target] = org;
    }

    function setOrgSigner(bytes32 org, address account, bool allowed) external {
        _orgSigner[org][account] = allowed;
    }

    function isMember(bytes32 committee, address account) external view returns (bool) {
        return _since[committee][account] != 0;
    }

    function memberSince(bytes32 committee, address account) external view returns (uint64) {
        return _since[committee][account];
    }

    function memberCount(bytes32 committee) external view returns (uint256) {
        return _count[committee];
    }

    function orgOf(address account) external view returns (bytes32) {
        return _org[account];
    }

    function ownerOrgOf(address target) external view returns (bytes32) {
        return _ownerOrg[target];
    }

    function isOrgSigner(bytes32 org, address account) external view returns (bool) {
        return _orgSigner[org][account];
    }
}
