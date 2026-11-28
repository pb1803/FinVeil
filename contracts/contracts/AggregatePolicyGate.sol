// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;
import {FinVeilVault} from "./FinVeilVault.sol";
interface IAggregateVerifier {function verifyProof(uint256[2] calldata,uint256[2][2] calldata,uint256[2] calldata,uint256[14] calldata) external view returns(bool);}
/// @notice Read-only, live-state verification of exactly three distinct notes, bounded history.
contract AggregatePolicyGate {
 FinVeilVault public immutable vault; IAggregateVerifier public immutable verifier;
 constructor(address v,address p){require(v.code.length>0&&p.code.length>0,"missing contracts");vault=FinVeilVault(v);verifier=IAggregateVerifier(p);}
 // policyHash, grantBinding, predicate, threshold, root, auditor key, scope, expiry, challenge, spent root, spent count, domain, asset, grant id
 function checkAggregate(address auditor,uint256[2] calldata a,uint256[2][2] calldata b,uint256[2] calldata c,uint256[14] calldata s,uint256 scope,uint256 threshold,uint256 challenge,uint256 assetId,bytes32 grantId) external view returns(bool){
  return !vault.paused()&&s[2]==2&&s[3]==threshold&&s[4]==vault.root()&&s[5]!=0&&s[5]==vault.auditorKey(auditor)&&s[6]==scope&&s[7]>block.timestamp&&s[8]!=0&&s[8]==challenge&&!vault.consumedChallenge(auditor,challenge)&&s[9]==vault.spentHistoryRoot()&&s[10]==vault.spentCount()&&s[10]<=32&&s[11]==vault.domain()&&s[12]==assetId&&s[13]==uint256(grantId)&&vault.grants().policyActive(grantId,auditor,s[5],scope,s[7],challenge,assetId)&&verifier.verifyProof(a,b,c,s);
 }
}
