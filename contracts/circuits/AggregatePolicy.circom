pragma circom 2.1.6;
include "Common.circom";
// Fixed three-note embodiment with an authenticated complete spent history of at most 32 entries.
// The verifier fails closed beyond the history bound. No selected nullifier is public.
template AggregatePolicy(depth,limit) {
 signal input predicateType; signal input thresholdAmount; signal input ledgerMerkleRoot;
 signal input auditorPubKey; signal input scopeId; signal input expiryTimestamp; signal input challengeNonce;
 signal input spentHistoryRoot; signal input spentCount; signal input domain; signal input assetId; signal input grantId;
 signal input amounts[3]; signal input secrets[3]; signal input blinds[3];
 signal input siblings[3][depth]; signal input directions[3][depth]; signal input spentHistory[limit];
 signal output policyHash; signal output grantBinding;
 predicateType===2;
 component countBits=Num2Bits(6);countBits.in<==spentCount;
 component countLimit=LessEqThan(6);countLimit.in[0]<==spentCount;countLimit.in[1]<==limit;countLimit.out===1;
 component note[3];component path[3];component positive[3];
 for(var j=0;j<3;j++){
  note[j]=OwnedNote();note[j].amount<==amounts[j];note[j].assetId<==assetId;note[j].secret<==secrets[j];note[j].blind<==blinds[j];note[j].domain<==domain;
  positive[j]=IsZero();positive[j].in<==amounts[j];positive[j].out===0;
  path[j]=Path(depth);path[j].leaf<==note[j].leaf;
  for(var k=0;k<depth;k++){path[j].siblings[k]<==siblings[j][k];path[j].directions[k]<==directions[j][k];}
  path[j].root===ledgerMerkleRoot;
 }
 component distinct[3];distinct[0]=IsEqual();distinct[0].in[0]<==note[0].nullifier;distinct[0].in[1]<==note[1].nullifier;distinct[0].out===0;
 distinct[1]=IsEqual();distinct[1].in[0]<==note[0].nullifier;distinct[1].in[1]<==note[2].nullifier;distinct[1].out===0;
 distinct[2]=IsEqual();distinct[2].in[0]<==note[1].nullifier;distinct[2].in[1]<==note[2].nullifier;distinct[2].out===0;
 signal chain[limit+1];chain[0]<==0;
 component included[limit];component historyHash[limit];component nonzero[limit];component matches[limit][3];
 for(var i=0;i<limit;i++){
  included[i]=LessThan(6);included[i].in[0]<==i;included[i].in[1]<==spentCount;
  (1-included[i].out)*spentHistory[i]===0;
  nonzero[i]=IsZero();nonzero[i].in<==spentHistory[i];included[i].out*nonzero[i].out===0;
  historyHash[i]=Poseidon(2);historyHash[i].inputs[0]<==chain[i];historyHash[i].inputs[1]<==spentHistory[i];
  chain[i+1]<==chain[i]+included[i].out*(historyHash[i].out-chain[i]);
  for(var j=0;j<3;j++){matches[i][j]=IsEqual();matches[i][j].in[0]<==spentHistory[i];matches[i][j].in[1]<==note[j].nullifier;included[i].out*matches[i][j].out===0;}
 }
 chain[limit]===spentHistoryRoot;
 signal total;total<==amounts[0]+amounts[1]+amounts[2];
 component t=Num2Bits(98);t.in<==thresholdAmount;
 component z=IsZero();z.in<==thresholdAmount;z.out===0;
 component cmp=LessEqThan(98);cmp.in[0]<==thresholdAmount;cmp.in[1]<==total;cmp.out===1;
 component exp=Num2Bits(64);exp.in<==expiryTimestamp;
 component h=Poseidon(7);h.inputs[0]<==predicateType;h.inputs[1]<==thresholdAmount;h.inputs[2]<==ledgerMerkleRoot;h.inputs[3]<==auditorPubKey;h.inputs[4]<==scopeId;h.inputs[5]<==expiryTimestamp;h.inputs[6]<==challengeNonce;policyHash<==h.out;
 component ctx=Poseidon(4);ctx.inputs[0]<==auditorPubKey;ctx.inputs[1]<==scopeId;ctx.inputs[2]<==expiryTimestamp;ctx.inputs[3]<==challengeNonce;
 component bind=Poseidon(3);bind.inputs[0]<==ctx.out;bind.inputs[1]<==grantId;bind.inputs[2]<==assetId;grantBinding<==bind.out;
}
component main {public [predicateType,thresholdAmount,ledgerMerkleRoot,auditorPubKey,scopeId,expiryTimestamp,challengeNonce,spentHistoryRoot,spentCount,domain,assetId,grantId]}=AggregatePolicy(20,32);
