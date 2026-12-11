const { expect } = require("chai");
const { ethers } = require("hardhat");
const { loadFixture } = require("@nomicfoundation/hardhat-toolbox/network-helpers");
const { COUNCIL, rulesFrom, deployAll } = require("./helpers");

describe("BreakerBoard (W1 skeleton)", function () {
  it("loads the four rules", async function () {
    const { breaker } = await loadFixture(deployAll);
    const pause = await breaker.rule(0);
    expect(pause.threshold).to.equal(2);
    expect(pause.minOrgs).to.equal(2);
  });

  it("nothing is paused after deploy", async function () {
    const { breaker } = await loadFixture(deployAll);
    expect(await breaker.isPaused(ethers.ZeroHash)).to.equal(false);
  });

  // The main promise of SP36: one person can never trip a breaker.
  // W1 enforces it at deploy time; W2 adds the runtime drill.
  for (const [i, name] of ["Pause", "Unpause", "Override", "RotateKey"].entries()) {
    it(`refuses a 1-of-N rule for ${name}`, async function () {
      const { registry } = await loadFixture(deployAll);
      const rules = rulesFrom();
      rules[i] = [1, 1, 3600];
      const F = await ethers.getContractFactory("BreakerBoard");
      await expect(F.deploy(registry, COUNCIL, rules)).to.be.revertedWithCustomError(F, "BadRule").withArgs(i);
    });
  }

  it("refuses signers from a single organisation", async function () {
    const { registry } = await loadFixture(deployAll);
    const rules = rulesFrom();
    rules[0] = [3, 1, 3600];
    const F = await ethers.getContractFactory("BreakerBoard");
    await expect(F.deploy(registry, COUNCIL, rules)).to.be.revertedWithCustomError(F, "BadRule");
  });
});
