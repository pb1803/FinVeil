// Submit exact compiler standard JSON and deployed constructor args to Etherscan V2.
require('dotenv').config();
const fs=require('node:fs');const path=require('node:path');const {ethers}=require('ethers');
const root=path.resolve(__dirname,'../..');const artifactRoot=path.join(root,'contracts/artifacts');
async function main(){
 const name=process.argv[2];if(!name)throw Error('Pass contract name: npm run verify:amoy -- FinVeilVault');
 const apiKey=process.env.ETHERSCAN_API_KEY;if(!apiKey)throw Error('Set ETHERSCAN_API_KEY locally');
 const m=JSON.parse(fs.readFileSync(path.join(root,'backend/config/contracts.json'),'utf8'));if(m.chainId!==80002)throw Error('Expected Amoy manifest');
 const target=m.contracts[name];if(!target)throw Error('Unknown manifest contract');
 const buildDir=path.join(artifactRoot,'build-info');let info,source;
 for(const file of fs.readdirSync(buildDir)){const b=JSON.parse(fs.readFileSync(path.join(buildDir,file),'utf8'));for(const [s,contracts] of Object.entries(b.output.contracts)){if(contracts[name]){if(info)throw Error('Multiple matching builds; retain exact deployment build');info=b;source=s;}}}
 if(!info)throw Error('Missing exact compiler build-info');
 const abi=info.output.contracts[source][name].abi;
 const constructor=abi.find(x=>x.type==='constructor');const types=(constructor?.inputs||[]).map(x=>x.type);
 const args=types.length?ethers.AbiCoder.defaultAbiCoder().encode(types,target.constructorArgs).slice(2):'';
 const body=new URLSearchParams({chainid:'80002',module:'contract',action:'verifysourcecode',apikey:apiKey,contractaddress:target.address,sourceCode:JSON.stringify(info.input),codeformat:'solidity-standard-json-input',contractname:source+':'+name,compilerversion:'v'+info.solcLongVersion,constructorArguments:args});
 const response=await fetch('https://api.etherscan.io/v2/api',{method:'POST',headers:{'content-type':'application/x-www-form-urlencoded'},body});if(!response.ok)throw Error('Verification request HTTP '+response.status);const data=await response.json();console.log(data);if(data.status!=='1')throw Error('Explorer did not accept verification request');
 console.log('Submission GUID: '+data.result+'; check verification status in explorer.');
}
main().catch(e=>{console.error(e.message);process.exitCode=1;});
