# FinVeil v2.4 architecture
Research-only, no real funds. Runtime verification pending.
```mermaid
flowchart TD
 Browser -->|local witness| Groth16
 Browser -->|proof, ciphertext| Vault
 Groth16 --> Vault
 Vault -->|exact policy context| GrantRegistry
 Vault -->|public events| Indexer
 Indexer -->|encrypted announcements| Recipient
 Recipient -->|ECDH + AES-GCM| Recipient
```
Notes commit to Poseidon(amount, assetId, ownerKey, blind). Native asset is 0; ERC-20 asset is uint160(token address). Deposit and spend enforce public asset consistency, 96-bit value bounds, and exact transfer accounting. Admin admits conventional non-rebasing tokens. The incremental Poseidon tree has depth 20 and capacity 1,048,576. Off-chain sparse path construction hashes occupied leaves and a zero ladder rather than expanding empty capacity. Issuer allowlist tree is also depth 20.

A recipient creates a private note secret and separate secp256k1 viewing key. Sender receives only Poseidon ownerKey and viewing public key, creates a blinding factor, encrypts amount/asset/blind/domain/ownerKey via ephemeral ECDH, HKDF and AES-GCM. Commitment is authenticated data and envelope digest is bound in spend proof. Recipient decrypts and recomputes commitment before importing, verifies membership and unspent state. Sender cannot derive recipient spending secret. Metadata remains client-side. Authenticated exchange of receive keys is still necessary.

PolicyHash = Poseidon(predicateType, thresholdAmount, ledgerMerkleRoot, auditorPubKey, scopeId, expiryTimestamp, challengeNonce). ContextHash = Poseidon(auditorPubKey, scopeId, expiryTimestamp, challengeNonce). GrantBinding = Poseidon(ContextHash, grantId, assetId). The policy verifier checks public signals against current root, unspent nullifier, deployment domain, requested asset, registered auditor, exact active approved grant, expiry, scope and challenge. Revocation makes future verification fail. Challenge consumption is auditor-wallet authenticated and one-time. Grant registry does not itself prove issuer identity or erase already decrypted data.

Escrow consumes one note and reserves one insertion slot for either release or refund. Two equal-value commitments preserve asset and amount. Approvers supply separate high-entropy role/domain-bound commitments; one-time preimages authorize the release without stored approver wallet addresses. Submission addresses remain public; relaying is not built in. Release note is encrypted to recipient and announcement is emitted on creation; scanner waits until commitment actually enters the tree. Refund note remains private to initiator and requires secure backup.

## Threat model
No production ceremony, audit, relayer, multi-note aggregate proof, persistent encrypted client wallet or confidential asset type. Deposits and withdrawals reveal amounts; public nullifiers link policy proof to future spending. Latest-root-only proofs may become stale. Issuer admission is not sanctions clearance; compromised issuers/keys, metadata leakage, timing correlation, RPC manipulation, malicious token contracts, loss of secrets and tree exhaustion remain risks. Approval capabilities are bearer secrets; preimage submissions expose transaction senders. Audit grant context does not prove an owner's legal identity. Public source may affect patent novelty.
