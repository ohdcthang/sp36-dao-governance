// Guards the frozen interface: if someone renames an event in Solidity
// without updating the schema (or the other way round), CI goes red.
const { expect } = require("chai");
const { artifacts } = require("hardhat");
const Ajv2020 = require("ajv/dist/2020");

const govSchema = require("../schemas/sp36/governance-events.schema.json");
const brkSchema = require("../schemas/sp36/breaker-events.schema.json");
const cfgSchema = require("../schemas/sp36/tier-policy.schema.json");
const config = require("../config/governance.default.json");

const ajv = new Ajv2020({ allErrors: true, strict: false });
const HASH = "0x" + "ab".repeat(32);
const ADDR = "0x" + "12".repeat(20);

async function eventNames(name) {
  const { abi } = await artifacts.readArtifact(name);
  return abi.filter((x) => x.type === "event").map((x) => x.name).sort();
}

describe("Frozen schemas", function () {
  it("default config matches tier-policy schema", function () {
    const ok = ajv.validate(cfgSchema, config);
    expect(ok, JSON.stringify(ajv.errors)).to.equal(true);
  });

  it("schema rejects a 1-of-N breaker rule", function () {
    const bad = structuredClone(config);
    bad.breakers.Pause.threshold = 1;
    expect(ajv.validate(cfgSchema, bad)).to.equal(false);
  });

  it("schema rejects T3 without owner consent", function () {
    const bad = structuredClone(config);
    bad.tiers.T3.needsOwnerConsent = false;
    expect(ajv.validate(cfgSchema, bad)).to.equal(false);
  });

  it("IGovernance events == governance-events schema enum", async function () {
    expect(await eventNames("IGovernance")).to.deep.equal([...govSchema.properties.event.enum].sort());
  });

  it("IBreaker events == breaker-events schema enum", async function () {
    expect(await eventNames("IBreaker")).to.deep.equal([...brkSchema.properties.event.enum].sort());
  });

  it("a sample ProposalCreated record validates", function () {
    const rec = {
      schemaVersion: "0.1.0",
      event: "ProposalCreated",
      proposalId: "1",
      blockNumber: 10,
      txHash: HASH,
      proposer: ADDR,
      tier: "T2",
      target: ADDR,
      callData: "0x1234",
      voteStart: 100,
      voteEnd: 200,
      description: "raise maxSpend",
    };
    expect(ajv.validate(govSchema, rec), JSON.stringify(ajv.errors)).to.equal(true);
    delete rec.tier;
    expect(ajv.validate(govSchema, rec)).to.equal(false);
  });

  it("a sample BreakerTripped record validates", function () {
    const rec = {
      schemaVersion: "0.1.0",
      event: "BreakerTripped",
      blockNumber: 11,
      txHash: HASH,
      requestId: "3",
      action: "Pause",
      scope: "0x" + "00".repeat(32),
    };
    expect(ajv.validate(brkSchema, rec), JSON.stringify(ajv.errors)).to.equal(true);
  });
});
