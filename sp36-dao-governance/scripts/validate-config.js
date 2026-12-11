// Usage: node scripts/validate-config.js <config.json>
// Exits non-zero if the config does not match schemas/sp36/tier-policy.schema.json.
const fs = require("fs");
const path = require("path");
const Ajv2020 = require("ajv/dist/2020");

const file = process.argv[2];
if (!file) {
  console.error("usage: node scripts/validate-config.js <config.json>");
  process.exit(2);
}

const schema = require(path.join(__dirname, "..", "schemas", "sp36", "tier-policy.schema.json"));
const cfg = JSON.parse(fs.readFileSync(file, "utf8"));
const ajv = new Ajv2020({ allErrors: true, strict: false });

if (!ajv.validate(schema, cfg)) {
  console.error(`${file} is invalid:`);
  for (const e of ajv.errors) console.error(`  ${e.instancePath || "/"} ${e.message}`);
  process.exit(1);
}

// Rules the schema cannot express on its own.
const { T1, T2, T3 } = cfg.tiers;
const problems = [];
if (T3.timelockDelay < T2.timelockDelay || T2.timelockDelay < T1.timelockDelay)
  problems.push("timelocks must not shrink as the tier goes up");
if (T3.quorumBps < T2.quorumBps) problems.push("T3 quorum lower than T2");
for (const [name, r] of Object.entries(cfg.breakers))
  if (r.minOrgs > r.threshold) problems.push(`${name}: minOrgs > threshold`);

if (problems.length) {
  console.error(`${file} is invalid:`);
  problems.forEach((p) => console.error("  " + p));
  process.exit(1);
}
console.log(`${file} OK`);
