# Architecture
```mermaid
flowchart TD
  Browser -->|local witnesses| Groth16
  Browser -->|wallet transaction| Vault
  Groth16 -->|public proof| Vault
  Browser -->|one-time payment| StealthRegistry
  Browser -->|grant approval| VeilKeyRegistry
  Vault --> Indexer
  StealthRegistry --> Indexer
  VeilKeyRegistry --> Indexer
  Indexer -->|public snapshots| Browser
```
Commitment = Poseidon(amount, 1, ownerKey, blind); ownerKey = Poseidon(secret, deploymentDomain); nullifier = Poseidon(secret, commitment, deploymentDomain).
Deposit proves credential membership under the current issuer root and binds msg.value to the commitment. Spend proves input membership, ownership, and 96-bit bounded conservation. Escrow consumes an input, reserves capacity and adds exactly one of two equal-value alternatives. Buyer and oracle addresses remain public. Policy binds predicate, threshold, current root, auditor key, scope, expiry and challenge; deployment and unspent nullifier are additional public inputs. Auditor identity is bound to registered key; consumption is one-time per auditor/nonce. A ciphertext scope can be used in the policy, but the grant contract does not require consuming a policy proof. Client checks grant state and auditor key before ECDH/HKDF/AES-GCM wrapping.

## Threat model
Assumes correct generated verifiers, uncompromised ceremony, truthful issuer and authenticated user/auditor keys. Public observers can correlate amounts, timing, depositor identity, and revealed nullifiers. No relayer or privacy-preserving transport. Wallet extensions, browser compromise, malicious issuer, lost notes, stale roots, capacity exhaustion, and out-of-band leakage remain risks. Snapshot cache holds public event data, keyed by canonical block hash and deployment. No server-side witness or private key storage.
