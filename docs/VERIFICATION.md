# Verification
Original GitHub Actions run #1 (46119451257) reported dependency installation, index-store and crypto test steps successful; ZK setup was still running at inspection. Logs returned HTTP 404 while in progress. These results apply to the previous commit only. New depth-20, asset, policy and encryption integration tests are authored and require a fresh workflow run. Gas and circuit constraint counts must come from actual logs, never estimates. Public testnet and hosted deployment are not confirmed. See Actions.

Run #1 subsequently reported successful circuit setup, Solidity compilation, Hardhat tests and frontend build. These are the original depth-8 commit's results, not evidence for depth-20.
