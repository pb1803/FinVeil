# FinVeil v2

FinVeil is an experimental standard-EVM financial privacy research system. It uses native-asset variable-value notes, Groth16, Poseidon, Merkle membership and nullifiers, one-time stealth addresses, scoped encryption and conditional escrow. **Unaudited; never use real funds.**

## Local launch

Requires Node 22 and npm. From the root:

```sh
npm install
npm run zk:setup
npm run compile
npm test
npm run test:crypto
npm run test:index
npm run build
```

Copy .env.example to .env. In separate terminals run:
1. `npm run node`
2. `npm run deploy -- --network localhost`, then `npm run seed`
3. `npm run backend`
4. `npm run frontend`

Visit http://localhost:5173, connect a development wallet to chain 31337. Import a funded local Hardhat account into a separate disposable wallet profile. The seed credential is deliberately public and local-only. In Shielded wallet load it, deposit a small test amount, save the resulting note securely, and perform a split or withdrawal. Register an auditor public encryption key, enter the auditor wallet and independently agreed challenge in Proof studio, generate a proof, then verify in Audit portal. For escrow use two different approval wallets and securely distribute the release/refund note exports.

## Tests and evidence

`npm run test:ui` tests navigation and layout at 375, 430, 1280 and 1440 pixels after installing Chromium with `npx playwright install chromium`. GitHub Actions attempts installation, local trusted setup, compilation, real-proof tests, builds, deployment and API/UI smoke tests. Check actual CI output. Source delivery is not proof of passing tests.

## Boundaries

Native assets only; 256-note lifetime tree; latest root only; note backup/recipient delivery is manual; public deposits/withdrawals and pseudonymous approvals; single-note threshold rather than total solvency; issuer membership does not prove sanctions clearance; policy nullifier leaks linkage with later spending; encrypted metadata release uses client-enforced authorization, not decentralized cryptographic expiry. Development trusted setup only. No independent security audit or patentability opinion. See docs.
