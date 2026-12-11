const { expect } = require("chai");
const { ethers } = require("hardhat");
const { loadFixture, time } = require("@nomicfoundation/hardhat-toolbox/network-helpers");
const { config, id, COMMITTEE, ORG_B, Tier, tiersFrom, deployAll } = require("./helpers");

describe("Governance (W1 skeleton)", function () {
  describe("deployment", function () {
    it("stores the three tiers from config", async function () {
      const { gov } = await loadFixture(deployAll);
      const t3 = await gov.tierConfig(Tier.T3);
      expect(t3.quorumBps).to.equal(config.tiers.T3.quorumBps);
      expect(t3.timelockDelay).to.equal(config.tiers.T3.timelockDelay);
      expect(t3.needsOwnerConsent).to.equal(true);
    });

    it("rejects a threshold of 50% or less", async function () {
      const { registry, breaker } = await loadFixture(deployAll);
      const tiers = tiersFrom();
      tiers[0][1] = 5000;
      const F = await ethers.getContractFactory("Governance");
      await expect(F.deploy(registry, COMMITTEE, breaker, tiers)).to.be.revertedWithCustomError(F, "BadConfig");
    });

    it("rejects a T3 that skips owner consent", async function () {
      const { registry, breaker } = await loadFixture(deployAll);
      const tiers = tiersFrom();
      tiers[2][6] = false;
      const F = await ethers.getContractFactory("Governance");
      await expect(F.deploy(registry, COMMITTEE, breaker, tiers)).to.be.revertedWithCustomError(F, "BadConfig");
    });

    it("rejects a T3 with a shorter timelock than T2", async function () {
      const { registry, breaker } = await loadFixture(deployAll);
      const tiers = tiersFrom();
      tiers[2][4] = tiers[1][4] - 1;
      const F = await ethers.getContractFactory("Governance");
      await expect(F.deploy(registry, COMMITTEE, breaker, tiers)).to.be.revertedWithCustomError(F, "BadConfig");
    });
  });

  describe("propose", function () {
    it("only committee members can propose", async function () {
      const { gov, policy, outsider } = await loadFixture(deployAll);
      const data = policy.interface.encodeFunctionData("setValue", [id("maxSpend"), 100]);
      await expect(gov.connect(outsider).propose(policy, data, Tier.T1, "x"))
        .to.be.revertedWithCustomError(gov, "NotMember")
        .withArgs(outsider.address);
    });

    it("emits ProposalCreated and moves Pending -> Active", async function () {
      const { gov, policy, alice } = await loadFixture(deployAll);
      const data = policy.interface.encodeFunctionData("setValue", [id("maxSpend"), 100]);
      await expect(gov.connect(alice).propose(policy, data, Tier.T2, "raise maxSpend to 100"))
        .to.emit(gov, "ProposalCreated");

      expect(await gov.state(1)).to.equal(0); // Pending (T2 has a voting delay)
      await time.increase(config.tiers.T2.votingDelay + 1);
      expect(await gov.state(1)).to.equal(1); // Active
    });

    it("snapshots committee size at propose time", async function () {
      const { gov, policy, alice, registry, outsider } = await loadFixture(deployAll);
      const data = policy.interface.encodeFunctionData("setValue", [id("k"), 1]);
      await gov.connect(alice).propose(policy, data, Tier.T1, "x");
      await registry.addMember(COMMITTEE, outsider.address, id("ORG_X"));
      expect((await gov.getProposal(1)).committeeSize).to.equal(5);
    });

    it("T3 fails when the target has no owner organisation", async function () {
      const { gov, policy, alice } = await loadFixture(deployAll);
      const data = policy.interface.encodeFunctionData("setValue", [id("k"), 1]);
      await expect(gov.connect(alice).propose(policy, data, Tier.T3, "x"))
        .to.be.revertedWithCustomError(gov, "NoOwnerOrg");
    });

    it("T3 records the owner organisation of the target", async function () {
      const { gov, policy, alice, registry } = await loadFixture(deployAll);
      await registry.setOwnerOrg(policy, ORG_B);
      const data = policy.interface.encodeFunctionData("setValue", [id("k"), 1]);
      await gov.connect(alice).propose(policy, data, Tier.T3, "x");
      expect((await gov.getProposal(1)).ownerOrg).to.equal(ORG_B);
    });

    it("unknown proposal ids revert", async function () {
      const { gov } = await loadFixture(deployAll);
      await expect(gov.state(42)).to.be.revertedWithCustomError(gov, "UnknownProposal");
    });
  });
});
