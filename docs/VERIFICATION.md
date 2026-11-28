# Verification evidence
## Baseline: Run #1, commit f5094d5 (original depth-8 native ledger)
[Run logs](https://github.com/pb1803/FinVeil/actions/runs/46119451257).
- npm install: success.
- Index test: 1 passed, 0 failed.
- Crypto tests: 2 passed, 0 failed.
- Circom and Groth16 development setup: success. Deposit 10,794; Spend 8,789; Policy 7,462 constraints.
- Solidity compilation: success.
- Hardhat: 9 passed, 0 failed in 15 seconds.
- Baseline gas: native deposit 735,246–735,282; partial spend 924,173.
- TypeScript and Vite production build: success (Vite 7.17s; browser assert externalization and large bundle warnings).
- Browser installation: failed, Playwright 1.51.1 does not support Ubuntu 26.04 x64. Local deployment and browser tests were skipped.
- Overall conclusion: failure, not green.
## Remediation and new branch
Pin CI runner to ubuntu-24.04, provide browser assert dependency, lazy-load heavy proof libraries, and add real wallet-driven E2E. Depth-20 circuits and ERC20/active grant/encrypted note flows are separate upgraded code; baseline measurements do not establish their performance or correctness. Fresh CI must compile the new circuits and measure gas/constraint counts. No deployed addresses claimed until deployment receipts exist. Public hosting and testnet deployment are not verified.

## Run #4: depth-20 implementation (6d9ab5e)
[CI logs](https://github.com/pb1803/FinVeil/actions/runs/46120069764): dependency install, circuit setup, Solidity compile, frontend build, local deployment, seeding and API smoke tests succeeded. Hardhat 11 passed; crypto 3 passed; indexer 1 passed. Browser 4 passed, 1 failed at wallet assertion due to lowercase/checksum formatting. The remaining browser journey was not executed. Circuit constraints: Deposit 13,035; Spend 15,512; Policy 15,204. Measured native deposit 1,419,187–1,419,259 gas; native spend 1,742,355; ERC20 deposit 1,090,552; ERC20 spend 1,135,081; escrow open 551,500; settle 808,779; policy consumption 356,468. Temporary local deployment only. Address comparison has been corrected; new encrypted backup/inventory tests require a fresh CI run.

## Run #6 (1d26ec3)
11 Hardhat, 6 crypto/backup, 1 indexer, 4 responsive checks passed. Local deployment and API checks succeeded. Wallet E2E connected successfully after checksum fix but timed out at receive identity generation. Browser Poseidon replacement and diagnostics were added; fresh CI required for this and the new features. No later pass claimed.

## Run #9 (8de2d95) — v2.5 benchmark baseline, 2026-11-28
[Completed CI](https://github.com/pb1803/FinVeil/actions/runs/46127614934). Overall failure: wallet browser test timed out after 60 seconds waiting for public receive meta-address. Wallet connected; later browser steps were not reached. All preceding stages succeeded, including all four circuits/development ceremonies, Solidity, production build, Docker build, local deployment/API and container health checks. Hardhat 12/12, crypto 9/9, indexer 1/1, responsive 4/4, wallet E2E 0/1. Aggregate contract tests passed; no aggregate browser execution yet.

| Circuit | R1CS constraints |
|---|---:|
| Deposit | 13,035 |
| Spend | 15,512 |
| Policy | 15,204 |
| AggregatePolicy (O2) | 27,313 |

| Operation | Gas |
|---|---:|
| Native deposit | 1,419,299–1,419,335 |
| Native spend with partial withdrawal | 1,816,459 |
| ERC20 deposit | 1,090,616 |
| ERC20 spend with partial withdrawal | 1,209,100 |
| Escrow open | 628,077 |
| Escrow settle | 808,801 |
| Single policy consumption | 356,476 |
| Aggregate verification (estimate, not receipt) | 355,120 |

No individual proving timings, separate grant/revoke or full withdrawal receipt gas were logged in this run. Subsequent tests instrument these with performance.now() around successful fullProve and gasUsed from mined receipts, including a transaction to the read-only aggregate gate. Results depend on runner, ledger occupancy, calldata and witness. The previous logs did not identify root cause of the browser timeout; local same-origin dev proxy, bounded request timeouts and direct secp256k1 random key generation are corrective measures requiring fresh verification. The extended E2E explicitly checks both proof types, certificate QR/download, signed audit report and post-revocation rejection. Do not claim a green CI until that run passes.
