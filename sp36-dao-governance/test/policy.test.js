const { expect } = require("chai");
const { loadFixture } = require("@nomicfoundation/hardhat-toolbox/network-helpers");
const { id, deployAll } = require("./helpers");

describe("PolicyParams + Governable", function () {
  it("only governance can change a policy value", async function () {
    const { policy, alice } = await loadFixture(deployAll);
    await expect(policy.connect(alice).setValue(id("maxSpend"), 100))
      .to.be.revertedWithCustomError(policy, "NotGovernance")
      .withArgs(alice.address);
  });

  it("agent actions are capped by the current value", async function () {
    const { policy, alice } = await loadFixture(deployAll);
    // default limit is 0, so any positive amount is refused
    await expect(policy.connect(alice).agentAction(id("maxSpend"), 1))
      .to.be.revertedWithCustomError(policy, "OverLimit");
    await expect(policy.connect(alice).agentAction(id("maxSpend"), 0)).to.emit(policy, "AgentActionAccepted");
  });

  it("points at the right governance and breaker", async function () {
    const { policy, gov, breaker } = await loadFixture(deployAll);
    expect(await policy.governance()).to.equal(await gov.getAddress());
    expect(await policy.breaker()).to.equal(await breaker.getAddress());
    expect(await policy.pauseScope()).to.equal(id("agent:demo"));
  });
});
