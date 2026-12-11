const { ethers } = require("hardhat");
const config = require("../config/governance.default.json");

const id = (s) => ethers.id(s); // keccak256 of a utf8 string
const COMMITTEE = id(config.committee);
const COUNCIL = id(config.signerCommittee);
const ORG_A = id("ORG_A");
const ORG_B = id("ORG_B");
const ORG_C = id("ORG_C");
const Tier = { T1: 0, T2: 1, T3: 2 };

function tierTuple(t) {
  return [t.quorumBps, t.thresholdBps, t.votingDelay, t.votingPeriod, t.timelockDelay, t.gracePeriod, t.needsOwnerConsent];
}

function tiersFrom(cfg = config) {
  return [tierTuple(cfg.tiers.T1), tierTuple(cfg.tiers.T2), tierTuple(cfg.tiers.T3)];
}

function rulesFrom(cfg = config) {
  const b = cfg.breakers;
  return [b.Pause, b.Unpause, b.Override, b.RotateKey].map((r) => [r.threshold, r.minOrgs, r.ttl]);
}

// 5 committee members across 3 orgs, same 5 people sit on the security council.
async function deployAll() {
  const signers = await ethers.getSigners();
  const [deployer, alice, bob, carol, dave, erin, outsider] = signers;
  const members = [
    [alice, ORG_A],
    [bob, ORG_A],
    [carol, ORG_B],
    [dave, ORG_B],
    [erin, ORG_C],
  ];

  const registry = await ethers.deployContract("MockMemberRegistry");
  for (const [m, org] of members) {
    await registry.addMember(COMMITTEE, m.address, org);
    await registry.addMember(COUNCIL, m.address, org);
  }

  const breaker = await ethers.deployContract("BreakerBoard", [registry, COUNCIL, rulesFrom()]);
  const gov = await ethers.deployContract("Governance", [registry, COMMITTEE, breaker, tiersFrom()]);
  const policy = await ethers.deployContract("PolicyParams", [gov, breaker, id("agent:demo")]);

  return { deployer, alice, bob, carol, dave, erin, outsider, registry, breaker, gov, policy };
}

module.exports = { config, id, COMMITTEE, COUNCIL, ORG_A, ORG_B, ORG_C, Tier, tiersFrom, rulesFrom, deployAll };
