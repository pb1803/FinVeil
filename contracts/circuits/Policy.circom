pragma circom 2.1.6;
include "Common.circom";
template Policy(depth) {
 signal input predicateType; signal input thresholdAmount; signal input ledgerMerkleRoot;
 signal input auditorPubKey; signal input scopeId; signal input expiryTimestamp; signal input challengeNonce;
 signal input nullifier; signal input domain; signal input assetId; signal input grantId;
 signal input amount; signal input secret; signal input blind; signal input siblings[depth]; signal input directions[depth];
 signal output policyHash; signal output grantBinding;
 predicateType===1;
 component n=OwnedNote(); n.amount<==amount; n.assetId<==assetId; n.secret<==secret; n.blind<==blind; n.domain<==domain; n.nullifier===nullifier;
 component path=Path(depth); path.leaf<==n.leaf;
 for(var i=0;i<depth;i++){path.siblings[i]<==siblings[i];path.directions[i]<==directions[i];} path.root===ledgerMerkleRoot;
 component t=Num2Bits(96);t.in<==thresholdAmount;
 component z=IsZero();z.in<==thresholdAmount;z.out===0;
 component compare=LessEqThan(96);compare.in[0]<==thresholdAmount;compare.in[1]<==amount;compare.out===1;
 component exp=Num2Bits(64);exp.in<==expiryTimestamp;
 component h=Poseidon(7);h.inputs[0]<==predicateType;h.inputs[1]<==thresholdAmount;h.inputs[2]<==ledgerMerkleRoot;h.inputs[3]<==auditorPubKey;h.inputs[4]<==scopeId;h.inputs[5]<==expiryTimestamp;h.inputs[6]<==challengeNonce;policyHash<==h.out;
 component ctx=Poseidon(4); ctx.inputs[0]<==auditorPubKey;ctx.inputs[1]<==scopeId;ctx.inputs[2]<==expiryTimestamp;ctx.inputs[3]<==challengeNonce;
 component binding=Poseidon(3);binding.inputs[0]<==ctx.out;binding.inputs[1]<==grantId;binding.inputs[2]<==assetId;grantBinding<==binding.out;
}
component main {public [predicateType,thresholdAmount,ledgerMerkleRoot,auditorPubKey,scopeId,expiryTimestamp,challengeNonce,nullifier,domain,assetId,grantId]}=Policy(20);
