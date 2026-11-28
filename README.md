# FinVeil v2.4
An experimental standard-EVM financial privacy research protocol: variable-value native/ERC20 notes, depth-20 incremental Poseidon ledger, real Groth16 proofs, encrypted shielded note delivery, stealth payments, context-bound compliance grants and commitment escrow. **Unaudited: never use real funds.**
 
## Run locally
Node 22 required. Run:
```sh
npm install
npm run zk:setup
npm run compile
npm test
npm run test:crypto
npm run test:index
npm run build
```
Copy .env.example to .env. In separate terminals:
1. npm run node
2. npm run deploy -- --network localhost; npm run seed
3. npm run backend
4. npm run frontend
Visit http://localhost:5173. Connect disposable local wallet to 31337. Load local seed credential (public secret), select native or TestUSDC (deployer initially has test tokens), deposit. Recipient generates a shielded identity and shares only public receive meta-address via authenticated channel. Sender creates encrypted split; recipient scans/imports matching unspent notes. Back up private identity and all notes securely. Register auditor public key, create grant with scope, asset, challenge and expiry, get independent approval; generate proof with grant ID and check in Audit portal. Revocation invalidates future checks. Escrow uses one-time role commitments, encrypted release note and privately backed-up refund note.
 
## Deployment and evidence
See docs/DEPLOYMENT.md for Amoy, Render and Vercel. GitHub Actions attempts real compilation, tests, builds, local deployment and responsive layout checks; check actual results. No verified gas/constraint counts or public addresses are claimed until logs establish them. See docs/SECURITY.md and docs/ARCHITECTURE.md for boundaries.
