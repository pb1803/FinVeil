pragma circom 2.1.6;
include "circomlib/circuits/poseidon.circom";
include "circomlib/circuits/bitify.circom";
include "circomlib/circuits/comparators.circom";
template Path(depth) {
 signal input leaf; signal input siblings[depth]; signal input directions[depth]; signal output root;
 signal nodes[depth+1]; signal l[depth]; signal r[depth]; component h[depth];
 nodes[0] <== leaf;
 for(var i=0;i<depth;i++) {
  directions[i]*(directions[i]-1) === 0;
  l[i] <== nodes[i]+directions[i]*(siblings[i]-nodes[i]);
  r[i] <== siblings[i]+directions[i]*(nodes[i]-siblings[i]);
  h[i]=Poseidon(2); h[i].inputs[0]<==l[i]; h[i].inputs[1]<==r[i]; nodes[i+1]<==h[i].out;
 }
 root <== nodes[depth];
}
template Commitment() {
 signal input amount; signal input assetId; signal input ownerKey; signal input blind; signal output leaf;
 component bits=Num2Bits(96); bits.in<==amount;
 component assetBits=Num2Bits(160); assetBits.in<==assetId;
 component h=Poseidon(4); h.inputs[0]<==amount; h.inputs[1]<==assetId; h.inputs[2]<==ownerKey; h.inputs[3]<==blind;
 leaf<==h.out;
}
template OwnedNote() {
 signal input amount; signal input assetId; signal input secret; signal input blind; signal input domain;
 signal output leaf; signal output nullifier; signal output ownerKey;
 component nz=IsZero(); nz.in<==secret; nz.out===0;
 component k=Poseidon(2); k.inputs[0]<==secret; k.inputs[1]<==domain; ownerKey<==k.out;
 component n=Commitment(); n.amount<==amount; n.assetId<==assetId; n.ownerKey<==k.out; n.blind<==blind; leaf<==n.leaf;
 component f=Poseidon(3); f.inputs[0]<==secret; f.inputs[1]<==n.leaf; f.inputs[2]<==domain; nullifier<==f.out;
}
