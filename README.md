# FinVeil v2.5 — Local presentation

**One command:** With Node.js 22 installed (WSL recommended on Windows), stop any other processes using 8545, 8787 or 5173, then run `npm run demo:ready`. It installs dependencies on a fresh clone, generates development-only proof artifacts if missing, compiles, deploys and seeds the loopback Hardhat chain, and starts the indexer and Vite. Keep the terminal open. First-run ZK setup takes longer than later launches.

Open http://127.0.0.1:5173/?simple=1. Choose automatic signing for disposable local accounts, or connect MetaMask account #0 on chain 31337 (RPC http://127.0.0.1:8545). Never use real funds. The simplified app provides shielded wallet, private demo recipient transfer, selected-note eligibility proof, Veil Key revocation and escrow. Click **Run complete real blockchain demo** for the genuine sequence. Advanced tools remain available. Note inventory is session-local; use encrypted backup before refreshing. Hardhat chain state is ephemeral. The recipient, auditor and approver are local demonstration roles, not independent production operators.

[Hosted interactive simulation](https://finveil-privacy-demo.onrender.com/) is independent of the local blockchain; its local app link opens the real interface on the same computer. Do not expose the unlocked Hardhat RPC to the internet. This is an unaudited research prototype.

---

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

## Wallet recovery
The Wallet backup page maintains a session-only note inventory. Deposits, change, imported recipient notes and possible escrow refunds are retained in memory. Check each note against the live ledger before spending. Export password-encrypted backups using PBKDF2-SHA256 (600,000 iterations, fresh salt) and AES-256-GCM (fresh IV). The encrypted file stays local and can be restored only with the passphrase on the same deployment. It does not back up the connected external wallet's seed phrase. Back up before navigating away or closing the browser; there is no automatic disk persistence of plaintext secrets. Browser and backup tests must pass in CI before use.

## Extended research features
Proof Studio supports exactly three same-asset notes via AggregatePolicy, with hidden selected nullifiers and authenticated complete spent history up to 32 spends. Beyond that bound it rejects aggregate verification without stopping the vault. No multi-asset conversion or credit score is asserted. Certificates are wallet-signed proof packages with live-state checks, QR links and audit reports; a signature authenticates the package signer, not a regulated issuer or legal identity. Role views expose auditor grants and issuer-root administration. QR receiving uses public meta-addresses and file-based QR scanning. Guided mode shows real telemetry, requires connected funded wallet and deployed chain; no automatic public credentials or two-minute guarantee.

Quick local launch after npm install: npm run demo:local. This is a foreground local-only launcher; stop it with Ctrl+C. A connected disposable wallet is still required for real deposits. Guided mode can create three local test notes on explicit approval.
