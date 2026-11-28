pragma circom 2.1.6;
include "Common.circom";
template Spend(depth) {
 signal input root; signal input nullifier; signal input out0; signal input out1;
 signal input withdrawn; signal input recipient; signal input mode; signal input context; signal input domain; signal input assetId;
 signal input amount; signal input secret; signal input blind;
 signal input siblings[depth]; signal input directions[depth];
 signal input values[2]; signal input keys[2]; signal input blinds[2];
 signal output tag;
 mode*(mode-1)===0;
 component n=OwnedNote(); n.amount<==amount; n.assetId<==assetId; n.secret<==secret; n.blind<==blind; n.domain<==domain; n.nullifier===nullifier;
 component path=Path(depth); path.leaf<==n.leaf;
 for(var i=0;i<depth;i++){path.siblings[i]<==siblings[i];path.directions[i]<==directions[i];} path.root===root;
 component nonzero=IsZero(); nonzero.in<==amount; nonzero.out===0;
 component w=Num2Bits(96); w.in<==withdrawn;
 component addressBits=Num2Bits(160); addressBits.in<==recipient;
 component outputNote[2]; component zero[2]; signal outputLeaves[2];
 for(var j=0;j<2;j++){
  outputNote[j]=Commitment(); outputNote[j].amount<==values[j]; outputNote[j].assetId<==assetId;outputNote[j].ownerKey<==keys[j];outputNote[j].blind<==blinds[j];
  zero[j]=IsZero();zero[j].in<==values[j]; outputLeaves[j]<==outputNote[j].leaf*(1-zero[j].out);
 }
 outputLeaves[0]===out0; outputLeaves[1]===out1;
 (1-mode)*(amount-values[0]-values[1]-withdrawn)===0;
 mode*(amount-values[0])===0; mode*(amount-values[1])===0; mode*withdrawn===0; mode*recipient===0;
 component binding=Poseidon(4); binding.inputs[0]<==secret; binding.inputs[1]<==context; binding.inputs[2]<==recipient; binding.inputs[3]<==mode; tag<==binding.out;
}
component main {public [root,nullifier,out0,out1,withdrawn,recipient,mode,context,domain,assetId]}=Spend(20);
