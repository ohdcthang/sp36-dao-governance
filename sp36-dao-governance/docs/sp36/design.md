# SP36 DAO governance: design doc (M1)

Author: <your name> (GitHub: <username>)
Work package: WP8, MAIN spine
Status: interfaces frozen at v0.1.0, implementation is a skeleton
Last updated: end of week 1

## 1. What SP36 does

The agents on our chain follow policies (thresholds, playbooks, permissions).
SP36 decides who is allowed to change those policies and how. It also gives
people a way to stop things quickly when something goes wrong.

So there are two halves:

- **Governance**: a committee proposes a change, votes on it, the change
  waits in a timelock, then anyone can execute it. Executing means calling a
  setter on another WP8 contract.
- **Breakers**: a small security council can pause an agent or a contract,
  veto a queued proposal, or rotate a key. Every breaker needs several people
  from more than one organisation. One person alone can never trip one.

What SP36 does **not** do: it does not decide what the policies are, it does
not run agents, and it does not own the list of members. Membership comes
from the identity registry (see section 7).

## 2. Assumptions (please correct me)

I could not find answers to these in the spec, so I picked something and
wrote it down. Each one is listed again in section 11 as an open question.

1. One account = one human. The identity registry has to guarantee this.
   If it can't, the "no single human" rule falls back to "signers from at
   least 2 organisations", which is weaker but still useful.
2. Votes are one person, one vote. There is no token. Delegation can give a
   member extra weight on T1/T2 only.
3. The tier definitions below are mine. If the handbook already defines
   tiers I will switch to those.
4. The QBFT testbed may not have Shanghai enabled, so contracts compile for
   `evmVersion: paris` (no PUSH0).
5. Time is measured with `block.timestamp`. QBFT block times are steady, so
   this is good enough, and it makes the numbers in the config readable.

## 3. Actors

| Actor | What they can do |
|---|---|
| Committee member (POLICY_COMMITTEE) | propose, vote, delegate (T1/T2) |
| Owner-org signer | give consent on a T3 proposal that touches their org's contract or agent |
| Security council member (SECURITY_COUNCIL) | request and sign breaker actions |
| Anyone | queue and execute a proposal once it is allowed |
| Governed contract | trusts calls from the governance address, checks `isPaused` |
| Agent | calls governed contracts, gets blocked when paused |

In the demo setup the same 5 people sit on both committees, spread across 3
organisations (2 + 2 + 1). In a real deployment the council should be a
smaller, separate group.

## 4. Proposal lifecycle

```
            propose()
               |
               v
           [Pending] --votingDelay-->  [Active] --votingPeriod--> tally
                                                                   |
                                     quorum or threshold missed    |   passed
                                  +--------------------------------+------------+
                                  v                                             v
                             [Defeated]                                   [Succeeded]
                                                                              |
                                                     T3 only: owner consent   |
                                                                              v
                                                    queue() -------------> [Queued]
                                                                              |
                     breaker Override (3 of N, 2 orgs) ---------------------->+--> [Cancelled]
                                                                              |
                                                     now >= eta               |
                                                                              v
                                       execute() inside grace period --> [Executed]
                                       grace period passes ------------> [Expired]
```

The proposer can cancel while the proposal is Pending or Active. Once it is
Queued, only the breaker board can stop it (Override).

Rules I want to hold everywhere:

- One proposal is one call on one target. No batches in v0.1. This keeps the
  stored hash simple and makes "what exactly will run" easy to check.
- The committee size is copied into the proposal when it is created, and only
  people who were members before voting opened can vote. Adding members in the
  middle of a vote does nothing for that vote.
- Changing governance settings (tiers, committee, moving to a new governance
  contract) is always T3.

## 5. Tiers

| | T1 | T2 | T3 |
|---|---|---|---|
| Typical action | tweak a limit or cooldown | change a policy or playbook rule, add an agent | agent permissions, governance settings, upgrades |
| Quorum | 30% | 50% | 66.67% |
| Threshold (for / (for+against)) | > 50% | 60% | 66.67% |
| Voting delay | 0 | 1 min | 1 min |
| Voting period | 10 min | 30 min | 60 min |
| Timelock | 2 min | 10 min | 30 min |
| Grace period | 24 h | 24 h | 24 h |
| Owner-org consent | no | no | **yes** |
| Delegation counts | yes | yes | no |

These times are short on purpose so we can run a whole vote during a demo.
A real system would use days, not minutes. The values live in
`config/governance.default.json` and are checked against
`schemas/sp36/tier-policy.schema.json`.

The contract refuses to deploy if the threshold is 50% or less, if T3 does
not need owner consent, or if T3 is weaker than T2 on quorum, threshold or
timelock. There is a test for each of those.

## 6. Breakers

| Action | What it does | Signers | Min orgs | Request expires |
|---|---|---|---|---|
| Pause | stops one scope (agent, contract) or GLOBAL | 2 | 2 | 1 h |
| Unpause | lifts a pause | 3 | 2 | 1 h |
| Override | vetoes a queued proposal | 3 | 2 | 30 min |
| RotateKey | swaps a council or committee key | 3 | 3 | 24 h |

Pausing is cheap on purpose: stopping a misbehaving agent should be fast.
Unpausing needs more people, so that a compromised pair can't flip it back
and forth.

How it works: one council member calls `request(action, scope, payload)`.
That counts as signature 1. Others call `sign(requestId)`. When the count
reaches the threshold *and* the signers cover `minOrgs` organisations, the
action runs and `BreakerTripped` is emitted. The same address signing twice
counts once.

`BreakerBoard` will not deploy with `threshold < 2` or `minOrgs < 2`. This is
the main promise of SP36, so I made it impossible to configure wrongly
instead of only testing it at runtime.

Scopes: `bytes32(0)` is GLOBAL. Anything else is `keccak256` of an agent id or
a contract address, using the framework's id rules. A governed contract
checks both GLOBAL and its own scope.

## 7. Owner-organisation consent (T3)

When a T3 proposal is created, the contract asks the registry who owns the
target (`ownerOrgOf(target)`). If nobody owns it, the proposal is refused.
After the vote passes, a signer from that org has to call
`giveOwnerConsent`. Without it the proposal can't be queued.

The point: a committee majority should not be able to take over another
organisation's agent just by outvoting it.

## 8. Interfaces

All of these are frozen at v0.1.0. `schemas/sp36/interface.json` lists them
together.

**Exposed by SP36**

| File | Used by |
|---|---|
| `contracts/interfaces/IGovernance.sol` | front-end / scripts, SP40 integration tests |
| `contracts/interfaces/IBreaker.sol` | every governed contract (`isPaused`), agent runtime |
| `contracts/interfaces/IGovernable.sol` + `contracts/Governable.sol` | WP8 policy contracts that want to be governed |
| `schemas/sp36/governance-events.schema.json` | logging, evaluation (SP38) |
| `schemas/sp36/breaker-events.schema.json` | agent runtime, response sub-projects |
| `schemas/sp36/tier-policy.schema.json` | deploy scripts |

**Consumed by SP36**

| What | Interface | From | Until it exists |
|---|---|---|---|
| members, orgs, owners | `IMemberRegistry.sol` | identity sub-project (to confirm) | `MockMemberRegistry` (tests only) |
| contracts to govern | `IGovernable.sol` | WP8 policy sub-projects | `examples/PolicyParams.sol` |
| testbed | RPC + accounts | SP37 | Hardhat network |

A test (`test/schemas.test.js`) compares the event names in the Solidity
interfaces with the JSON schemas. If they drift apart, CI fails.

## 9. How another sub-project plugs in

```solidity
contract MyPolicy is Governable {
    uint256 public threshold;

    constructor(address gov, address breaker)
        Governable(gov, breaker, keccak256("agent:my-agent")) {}

    function setThreshold(uint256 t) external onlyGovernance { threshold = t; }

    function agentDoSomething() external whenNotPaused { /* ... */ }
}
```

That is all they need. My first real target is the alert threshold in
`AlertConsensus.sol` from `labs/week06`, because it is easy to show in a demo:
same input, different outcome after the vote.

## 10. Attacks I will test (first pass)

This section is a plan. The real analysis with measurements is due at M3.

**Bribery.** On a permissioned chain the "price" of an attack is the number of
people you need to bribe, not tokens. With 5 members, T3 needs 4 people to
take part (66.67% of 5 rounds up to 4) and two thirds of the for/against
votes to be "for". If the honest members stay home, the attacker needs 4
bribed votes. But if one honest member shows up and votes no, 3 bribed votes
are enough (3 for, 1 against = 75%), because the honest vote helps reach
quorum. I did not expect that, and it is worth measuring properly at M3.
The attacker also needs the owner org's signer. Even then the proposal sits
in the timelock for 30 minutes, and 3 council members from 2 orgs can veto it. I will
write down the number of people needed for each tier and test that a
malicious proposal that passes can still be vetoed before execution.
Commit-reveal voting would make bribes harder to verify, but I am leaving it
out of v0.1 because it doubles the number of transactions per vote.

**Rogue delegate.** Someone collects delegated votes and then votes against
what the delegators wanted. Limits in v0.1: delegation only counts on T1/T2,
it can be revoked at any time, and if a delegator votes directly their own
vote replaces the delegate's for that weight. No chains (A to B to C counts
as A to B). Test: delegate votes, delegator overrides, tally changes.

**Timelock race.** Three cases I want to cover:
1. A bad proposal becomes executable and someone calls `execute` right as
   the council is collecting veto signatures. Defence: pausing GLOBAL also
   blocks `execute`, and Pause needs only 2 signers, so the council can
   freeze first and veto after.
2. A proposal that lowers the timelock itself. Defence: it is T3, and the new
   value only applies to proposals created after it executes.
3. Two queued proposals that conflict (set X = 10 and set X = 20). I will
   record which one wins and make sure the result is deterministic.

**Others worth a test:** proposal spam (cap open proposals per member),
low-turnout attacks (quorum is counted against the snapshot, not current
size), abuse of breakers (pauses could be left on forever, so I will look at
an expiry), and a lost council key (RotateKey, 3 signers from 3 orgs).

## 11. Testing and what I will measure

W1 has 27 tests: deploy-time checks on tiers and breaker rules, `propose`,
the governed example contract, and the schema guard. Commands:

```
npm ci
npx hardhat test          # normal
npm run test:offline      # no internet, uses solc from npm
```

From W2 on I will add tests per state transition and per attack above.

Two scripted demos:

- **Breaker drill** (`scripts/drill.js`, W2/W3): one council member tries to
  pause, the tx reverts. A second member from another org signs, the agent
  scope is paused, the agent's next call reverts. Then unpause with 3 signers.
  The script prints every tx hash and time so the result can be reproduced.
- **Live vote** (W3): propose changing a policy value, vote, wait out the
  timelock, execute, and show the agent getting a different result for the
  same request before and after.

Numbers I plan to report: gas for each function, wall-clock time from propose
to execute on the testbed, whether each attack test was blocked, and drill
pass rate over repeated runs. I would rather report a few numbers that anyone
can rerun than a lot of numbers nobody can check.

## 12. Plan

| Week | Plan |
|---|---|
| W1 (M1) | this doc, frozen interfaces, skeleton contracts, CI green |
| W2 | voting, delegation, consent, queue/execute/cancel, breaker request/sign, unit tests |
| W3 (M2) | deploy on SP37 testbed, connect to one real WP8 contract, WP8 integration test |
| W4 (M3) | attack tests and drill with measurements |
| W5 (M4) | final demo, short paper, slides |

## 13. Open questions

1. Does the handbook already define tier 1/2/3? (assumption 3)
2. Which sub-project provides the identity registry, and can it guarantee one
   account per person? (assumption 1)
3. Which WP8 contracts should SP36 govern first? Is `AlertConsensus` ok?
4. Which client and hard fork does the SP37 testbed use? (assumption 4)
5. Are we allowed to use OpenZeppelin? I did not use it yet. Governor assumes
   token voting, and our case is small enough to write directly.
