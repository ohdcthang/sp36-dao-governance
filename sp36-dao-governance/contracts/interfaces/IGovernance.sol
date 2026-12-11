// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// @title SP36 governance interface (frozen at M1, v0.1.0)
/// @notice One proposal = one call on one target contract. Batches are out of
///         scope for now; if a WP8 partner needs them we raise a change request.
interface IGovernance {
    enum Tier {
        T1, // small parameter tweaks
        T2, // policy / playbook changes
        T3  // agent permissions, governance params, upgrades, key rotation
    }

    enum ProposalState {
        Pending,    // created, voting not open yet
        Active,     // voting open
        Defeated,   // quorum or threshold not reached
        Succeeded,  // passed, waiting to be queued (and owner consent for T3)
        Queued,     // in timelock
        Executed,
        Cancelled,  // cancelled by proposer or vetoed via breaker override
        Expired     // queued but not executed inside the grace period
    }

    /// Basis points: 10000 = 100%. Times are in seconds.
    struct TierConfig {
        uint16 quorumBps;       // share of committee that must vote (for+against+abstain)
        uint16 thresholdBps;    // share of for / (for+against) needed to pass
        uint32 votingDelay;     // seconds between propose and voting start
        uint32 votingPeriod;    // seconds voting stays open
        uint32 timelockDelay;   // seconds between queue and earliest execute
        uint32 gracePeriod;     // seconds after eta before the proposal expires
        bool needsOwnerConsent; // true for T3
    }

    event ProposalCreated(
        uint256 indexed proposalId,
        address indexed proposer,
        Tier tier,
        address target,
        bytes callData,
        bytes32 ownerOrg,
        uint64 voteStart,
        uint64 voteEnd,
        string description
    );
    /// weight = 1 + number of delegations the voter holds for this proposal (T1/T2 only).
    event VoteCast(uint256 indexed proposalId, address indexed voter, uint8 support, uint32 weight, string reason);
    event DelegateChanged(address indexed delegator, address indexed fromDelegate, address indexed toDelegate);
    event OwnerConsentGiven(uint256 indexed proposalId, bytes32 indexed org, address signer);
    event ProposalQueued(uint256 indexed proposalId, uint64 eta);
    event ProposalExecuted(uint256 indexed proposalId, bytes returnData);
    event ProposalCancelled(uint256 indexed proposalId, address by);

    function propose(address target, bytes calldata callData, Tier tier, string calldata description)
        external
        returns (uint256 proposalId);

    /// support: 0 = against, 1 = for, 2 = abstain
    function castVote(uint256 proposalId, uint8 support, string calldata reason) external;

    /// Delegate your vote on T1/T2 proposals. address(0) revokes. If you vote
    /// yourself, your own vote wins and the delegate loses your weight.
    /// T3 cannot be delegated.
    function delegate(address to) external;

    function giveOwnerConsent(uint256 proposalId) external;

    function queue(uint256 proposalId) external;

    function execute(uint256 proposalId) external returns (bytes memory);

    function cancel(uint256 proposalId) external;

    function state(uint256 proposalId) external view returns (ProposalState);

    function tierConfig(Tier tier) external view returns (TierConfig memory);
}
