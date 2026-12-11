# SP36 · DAO governance (WP8, MAIN)

Proposals, on-chain voting with quorum, timelock, and multi-party breakers
(pause, override, key rotation) for the course's QBFT chain.

Design: [docs/sp36/design.md](docs/sp36/design.md)
Frozen interfaces: [schemas/sp36/interface.json](schemas/sp36/interface.json)

## Run

```
npm ci
npx hardhat test
```

No internet access to binaries.soliditylang.org? Use `npm run test:offline`
(uses the solc build from npm).

## Layout

```
contracts/
  Governance.sol          propose / vote / timelock / execute  (W1: skeleton)
  BreakerBoard.sol        M-of-N breakers                      (W1: skeleton)
  Governable.sol          base for contracts we govern
  interfaces/             frozen at v0.1.0
  examples/PolicyParams.sol  governed contract for tests and the demo
  mocks/MockMemberRegistry.sol  tests only
config/governance.default.json  tiers and breaker rules
schemas/sp36/             JSON schemas for events and config
test/                     27 tests
```

## Status

| Part | W1 |
|---|---|
| Interfaces + schemas | frozen v0.1.0 |
| propose(), state() Pending/Active | done |
| tier + breaker config checks | done |
| vote, delegate, consent, queue, execute, cancel | W2 (reverts `NotImplemented`) |
| breaker request / sign | W2 (reverts `NotImplemented`) |
