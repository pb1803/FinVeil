pragma circom 2.1.6;
include "Common.circom";
template Deposit(depth) {
 signal input amount; signal input commitment; signal input allowRoot; signal input domain; signal input assetId;
 signal input secret; signal input blind; signal input attestationSalt;
 signal input siblings[depth]; signal input directions[depth];
 component n=OwnedNote(); n.amount<==amount; n.assetId<==assetId; n.secret<==secret; n.blind<==blind; n.domain<==domain; n.leaf===commitment;
 component nz=IsZero(); nz.in<==amount; nz.out===0;
 component credential=Poseidon(2); credential.inputs[0]<==n.ownerKey; credential.inputs[1]<==attestationSalt;
 component p=Path(depth); p.leaf<==credential.out;
 for(var i=0;i<depth;i++){p.siblings[i]<==siblings[i];p.directions[i]<==directions[i];}
 p.root===allowRoot;
}
component main {public [amount,commitment,allowRoot,domain,assetId]}=Deposit(20);
