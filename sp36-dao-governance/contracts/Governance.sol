// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {IGovernance} from "./interfaces/IGovernance.sol";
import {IMemberRegistry} from "./interfaces/IMemberRegistry.sol";

/// @title SP36 governance (W1 skeleton)
/// @notice Done in W1: storage layout, tier config, propose(), the first two
///         states. Voting, consent, queue/execute and cancel land in W2 and
///         revert with NotImplemented until then, so nobody builds on
///         behaviour that does not exist yet.
contract Governance is IGovernance {
    error NotImplemented();
    error NotMember(address account);
    error BadTier();
    error BadConfig(Tier tier);
    error NoOwnerOrg(address target);
    error ZeroAddress();
    error UnknownProposal(uint256 proposalId);

    struct Proposal {
        address proposer;
        Tier tier;
        address target;
        bytes callData;
        bytes32 ownerOrg;        // only set for T3
        uint64 voteStart;
        uint64 voteEnd;
        uint64 eta;              // set by queue()
        uint32 committeeSize;    // snapshot at propose time, used for quorum
        uint32 forVotes;
        uint32 againstVotes;
        uint32 abstainVotes;
        bool ownerConsented;
        bool executed;
        bool cancelled;
    }

    IMemberRegistry public immutable registry;
    bytes32 public immutable committee;
    address public immutable breaker; // only the breaker board may veto (Override)

    uint256 public proposalCount;
    mapping(uint256 => Proposal) internal _proposals;
    mapping(uint256 => mapping(address => bool)) public hasVoted;
    mapping(Tier => TierConfig) internal _tiers;

    constructor(IMemberRegistry registry_, bytes32 committee_, address breaker_, TierConfig[3] memory tiers_) {
        if (address(registry_) == address(0) || breaker_ == address(0)) revert ZeroAddress();
        registry = registry_;
        committee = committee_;
        breaker = breaker_;
        for (uint8 i = 0; i < 3; i++) {
            _setTier(Tier(i), tiers_[i]);
        }
    }

    // ---------------------------------------------------------------- propose

    function propose(address target, bytes calldata callData, Tier tier, string calldata description)
        external
        returns (uint256 proposalId)
    {
        if (!registry.isMember(committee, msg.sender)) revert NotMember(msg.sender);
        if (target == address(0)) revert ZeroAddress();
        TierConfig memory cfg = _tiers[tier];

        bytes32 ownerOrg;
        if (cfg.needsOwnerConsent) {
            ownerOrg = registry.ownerOrgOf(target);
            if (ownerOrg == bytes32(0)) revert NoOwnerOrg(target);
        }

        proposalId = ++proposalCount;
        Proposal storage p = _proposals[proposalId];
        p.proposer = msg.sender;
        p.tier = tier;
        p.target = target;
        p.callData = callData;
        p.ownerOrg = ownerOrg;
        p.voteStart = uint64(block.timestamp) + cfg.votingDelay;
        p.voteEnd = p.voteStart + cfg.votingPeriod;
        p.committeeSize = uint32(registry.memberCount(committee));

        emit ProposalCreated(
            proposalId, msg.sender, tier, target, callData, ownerOrg, p.voteStart, p.voteEnd, description
        );
    }

    // ------------------------------------------------------------- W2 work

    function castVote(uint256, uint8, string calldata) external pure {
        revert NotImplemented(); // W2: member check, memberSince <= voteStart, one vote each
    }

    function delegate(address) external pure {
        revert NotImplemented(); // W2: member -> member only, no chains (A->B->C counts as A->B)
    }

    function giveOwnerConsent(uint256) external pure {
        revert NotImplemented(); // W2: registry.isOrgSigner(p.ownerOrg, msg.sender)
    }

    function queue(uint256) external pure {
        revert NotImplemented(); // W2: Succeeded (+ consent for T3) -> eta = now + timelockDelay
    }

    function execute(uint256) external pure returns (bytes memory) {
        revert NotImplemented(); // W2: now >= eta, now <= eta + grace, not vetoed, call target
    }

    function cancel(uint256) external pure {
        revert NotImplemented(); // W2: proposer before Queued; breaker (Override) while Queued
    }

    // ------------------------------------------------------------------ views

    function state(uint256 proposalId) external view returns (ProposalState) {
        Proposal storage p = _proposals[proposalId];
        if (p.proposer == address(0)) revert UnknownProposal(proposalId);
        if (block.timestamp < p.voteStart) return ProposalState.Pending;
        if (block.timestamp <= p.voteEnd) return ProposalState.Active;
        revert NotImplemented(); // W2: Defeated / Succeeded / Queued / Executed / Cancelled / Expired
    }

    function tierConfig(Tier tier) external view returns (TierConfig memory) {
        return _tiers[tier];
    }

    function getProposal(uint256 proposalId) external view returns (Proposal memory) {
        return _proposals[proposalId];
    }

    // --------------------------------------------------------------- internal

    function _setTier(Tier tier, TierConfig memory cfg) internal {
        if (
            cfg.quorumBps == 0 || cfg.quorumBps > 10000 || cfg.thresholdBps <= 5000
                || cfg.thresholdBps > 10000 || cfg.votingPeriod == 0
        ) revert BadConfig(tier);
        // T3 must always need owner consent and can never be weaker than T2.
        if (tier == Tier.T3) {
            TierConfig memory t2 = _tiers[Tier.T2];
            if (
                !cfg.needsOwnerConsent || cfg.quorumBps < t2.quorumBps || cfg.thresholdBps < t2.thresholdBps
                    || cfg.timelockDelay < t2.timelockDelay
            ) revert BadConfig(tier);
        }
        _tiers[tier] = cfg;
    }
}
