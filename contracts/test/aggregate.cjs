const {expect}=require('chai');const {ethers}=require('hardhat');const {buildPoseidon,poseidonContract}=require('circomlibjs');const {groth16}=require('snarkjs');const path=require('node:path');
const zk=path.resolve(__dirname,'../zk-build');const serialize=x=>JSON.parse(JSON.stringify(x,(_,v)=>typeof v==='bigint'?String(v):v));
describe('Aggregate private solvency',function(){
 this.timeout(240000);
 it('proves three distinct same-asset unspent notes, authenticates history, rejects duplicates, stale state and revoked grants',async()=>{
  const [owner,auditor,approver]=await ethers.getSigners(),p=await buildPoseidon(),h=(...x)=>BigInt(p.F.toString(p(x))),crypto=await import('../../frontend/src/crypto.mjs');
  const deploy=async(n,args=[])=>{const c=await ethers.deployContract(n,args);await c.waitForDeployment();return c;};
  const hash=await new ethers.ContractFactory(poseidonContract.generateABI(2),poseidonContract.createCode(2),owner).deploy();await hash.waitForDeployment();
  const dep=await deploy('DepositVerifier'),sp=await deploy('SpendVerifier'),pol=await deploy('PolicyVerifier'),reg=await deploy('VeilKeyRegistry');
  const v=await deploy('FinVeilVault',[await hash.getAddress(),await dep.getAddress(),await sp.getAddress(),await pol.getAddress(),await reg.getAddress(),owner.address]);
  const av=await deploy('AggregatePolicyVerifier'),gate=await deploy('AggregatePolicyGate',[await v.getAddress(),await av.getAddress()]);
  const domain=await v.domain(),secret=9123n,salt=7654n,key=h(secret,domain),amount=40000n,assetId=0n,blinds=[11n,22n,33n,44n];
  const leaves=blinds.map(b=>h(amount,assetId,key,b)),nullifiers=leaves.map(l=>h(secret,l,domain));
  const proof=async(name,input)=>{const started=performance.now();const r=await groth16.fullProve(serialize(input),path.join(zk,name+'_js/'+name+'.wasm'),path.join(zk,name+'.zkey'));console.log('PROVE_MS '+name+' '+Math.round(performance.now()-started));return JSON.parse('['+await groth16.exportSolidityCallData(r.proof,r.publicSignals)+']');};
  const rejectWitness=async input=>{let failed=false;try{await proof('AggregatePolicy',input)}catch{failed=true;}expect(failed).to.equal(true);};
  let root=h(key,salt),zero=0n;const siblings=[],directions=[];for(let i=0;i<20;i++){siblings.push(zero);directions.push(0);root=h(root,zero);zero=h(zero,zero);}
  await expect(v.connect(auditor).addIssuerRoot(root)).to.be.reverted;await v.addIssuerRoot(root);
  for(let i=0;i<4;i++){const a=await proof('Deposit',{amount,commitment:leaves[i],allowRoot:root,domain,assetId,secret,blind:blinds[i],attestationSalt:salt,siblings,directions});await v.deposit(...a,{value:amount});}
  await v.revokeIssuerRoot(root);expect(await v.issuerRoots(root)).to.equal(false);
  // Spend a fourth note entirely; the ledger root is unchanged and spent history is not empty.
  const withdraw=async idx=>{const t=crypto.merkle(leaves,h,idx,20),a=await proof('Spend',{root:t.root,nullifier:nullifiers[idx],out0:0,out1:0,withdrawn:amount,recipient:BigInt(owner.address),mode:0,context:0,domain,assetId,amount,secret,blind:blinds[idx],siblings:t.siblings,directions:t.directions,values:[0,0],keys:[0,0],blinds:[0,0]});const receipt=await(await v.transferNote(...a,'0x')).wait();console.log('full native withdrawal gas:',String(receipt.gasUsed));};
  await withdraw(3);expect(await v.spentCount()).to.equal(1n);expect(await v.spentHistoryRoot()).to.equal(h(0n,nullifiers[3]));
  await v.connect(auditor).registerAuditorKey(9876n);const auditorPubKey=await v.auditorKey(auditor.address),expiryTimestamp=BigInt((await ethers.provider.getBlock('latest')).timestamp+3600),grantId=ethers.toBeHex(45n,32),scopeId=77n,challengeNonce=88n,thresholdAmount=100000n;
  console.log('grant gas:',String((await(await reg.grant(grantId,auditor.address,approver.address,expiryTimestamp,scopeId,auditorPubKey,challengeNonce,assetId)).wait()).gasUsed));await reg.connect(approver).approve(grantId);
  const witness=ids=>{const paths=ids.map(i=>crypto.merkle(leaves,h,i,20));return {predicateType:2,thresholdAmount,ledgerMerkleRoot:paths[0].root,auditorPubKey,scopeId,expiryTimestamp,challengeNonce,spentHistoryRoot:h(0n,nullifiers[3]),spentCount:1,domain,assetId,grantId:BigInt(grantId),amounts:ids.map(()=>amount),secrets:ids.map(()=>secret),blinds:ids.map(i=>blinds[i]),siblings:paths.map(t=>t.siblings),directions:paths.map(t=>t.directions),spentHistory:[nullifiers[3],...Array(31).fill(0)]};};
  const input=witness([0,1,2]),a=await proof('AggregatePolicy',input),args=[auditor.address,...a,scopeId,thresholdAmount,challengeNonce,assetId,grantId];
  expect(a[3]).to.have.length(14);for(const n of nullifiers.slice(0,3))expect(a[3].map(BigInt)).not.to.include(n);
  expect(await gate.checkAggregate(...args)).to.equal(true);console.log('aggregate verify gas estimate:',String(await gate.checkAggregate.estimateGas(...args)));const receipt=await(await gate.checkAggregate.send(...args)).wait();expect(receipt.status).to.equal(1);console.log('aggregate verify transaction gas:',String(receipt.gasUsed));
  await rejectWitness(witness([0,0,2]));await rejectWitness(witness([0,1,3]));await rejectWitness({...input,thresholdAmount:120001n});await rejectWitness({...input,spentHistory:Array(32).fill(0)});
  console.log('revoke gas:',String((await(await reg.revoke(grantId)).wait()).gasUsed));expect(await gate.checkAggregate(...args)).to.equal(false);
  // Recreate a distinct grant and verify the old root is not sufficient after a spend.
  const grant2=ethers.toBeHex(46n,32);await reg.grant(grant2,auditor.address,approver.address,expiryTimestamp,scopeId,auditorPubKey,challengeNonce,assetId);await reg.connect(approver).approve(grant2);
  const a2=await proof('AggregatePolicy',{...input,grantId:BigInt(grant2)}),args2=[auditor.address,...a2,scopeId,thresholdAmount,challengeNonce,assetId,grant2];expect(await gate.checkAggregate(...args2)).to.equal(true);
  await withdraw(0);expect(await v.root()).to.equal(BigInt(input.ledgerMerkleRoot));expect(await gate.checkAggregate(...args2)).to.equal(false);
 });
});
