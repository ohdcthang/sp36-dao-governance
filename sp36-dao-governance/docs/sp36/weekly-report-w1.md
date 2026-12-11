# Weekly report: week 1

**Sub-project:** SP36 · DAO governance (WP8, MAIN)
**Student:** <your name>
**GitHub username:** <username>  (please add me to phunghx/BlockChain)
**Branch:** sp36-<your-name>
**Milestone:** M1

## What I did

- Read and ran the reference code in `labs/week06` (agentchain.py,
  AlertConsensus.sol, ResponsePlaybook.sol). I plan to use the alert threshold
  in AlertConsensus as the first policy SP36 governs.
- Wrote the design doc: `docs/sp36/design.md`. It covers the proposal
  lifecycle, three tiers, the breaker rules, owner-org consent for T3, and a
  first list of attacks to test.
- Froze the interfaces at v0.1.0: `IGovernance`, `IBreaker`, `IGovernable`,
  `IMemberRegistry` and three JSON schemas (governance events, breaker events,
  tier config). `schemas/sp36/interface.json` lists them in one place.
- Wrote skeleton contracts. `propose()` and the first two proposal states
  work. Deploy-time checks stop anyone from configuring a 1-person breaker or
  a T3 tier without owner consent. Everything planned for W2 reverts with
  `NotImplemented` so nobody builds on it by mistake.
- 27 tests, plus a test that fails CI if the Solidity events and the JSON
  schemas stop matching.
- CI workflow `.github/workflows/sp36-ci.yml`: install, compile, test,
  validate config.

Commits / MR: <link to MR>

## Interface status

Frozen, v0.1.0. No change requests yet.

## CI status

<green / red> — <link to CI run>

## Integration status

Not tested against other sub-projects yet. For now I test against a mock
member registry and a small example policy contract. I need to talk to:

- the identity sub-project, about `IMemberRegistry` (members, orgs, who owns
  which contract),
- SP37, about the testbed client and hard fork (I compile for `paris` to be
  safe),
- the WP8 policy sub-projects, about adding `Governable` to their setters.

## Blockers

- Not sure which sub-project owns the identity registry. Need to ask SP40.
- The handbook may already define tier 1/2/3. If so I will switch to it,
  which changes only `config/governance.default.json`, not the interface.

## Plan for week 2

- Voting with snapshot, delegation (T1/T2 only), owner consent, queue,
  execute, cancel.
- Breaker `request` / `sign` with the threshold and min-orgs check.
- Unit tests for every state transition and a first version of the breaker
  drill script.
