import {test,expect} from '@playwright/test';
import {ethers} from 'ethers';
test('real local wallet journey: deposit, split, scan, single and aggregate proofs, certificates and revocation',async({page})=>{
 test.setTimeout(720000);
 const rpc=new ethers.JsonRpcProvider('http://127.0.0.1:8545');
 const network=await rpc.getNetwork();expect(network.chainId).toBe(31337n);
 const accounts:string[]=await rpc.send('eth_accounts',[]);expect(accounts.length).toBeGreaterThan(2);
 await page.exposeFunction('__finveilRPC',async(method:string,params:any[])=>rpc.send(method,params));
 await page.addInitScript(({accounts})=>{
  const listeners=new Map<string,Set<(...args:any[])=>void>>();
  let current=accounts[0];
  const emit=(name:string,...args:any[])=>listeners.get(name)?.forEach(fn=>fn(...args));
  const wallet={
   isMetaMask:true,isConnected:()=>true,
   get selectedAddress(){return current;},
   request:async({method,params=[]}:{method:string;params?:any[]})=>{
    if(method==='eth_requestAccounts'||method==='eth_accounts')return [current];
    if(method==='wallet_requestPermissions'||method==='wallet_getPermissions')return [{parentCapability:'eth_accounts'}];
    if(method==='wallet_switchEthereumChain'){if(params[0]?.chainId!=='0x7a69')throw Error('Only local chain');return null;}
    if(method==='wallet_revokePermissions')return null;
    return (window as any).__finveilRPC(method,params);
   },
   on:(name:string,fn:(...args:any[])=>void)=>{if(!listeners.has(name))listeners.set(name,new Set());listeners.get(name)!.add(fn);return wallet;},
   removeListener:(name:string,fn:(...args:any[])=>void)=>{listeners.get(name)?.delete(fn);return wallet;}
  };
  Object.defineProperty(window,'ethereum',{value:wallet,configurable:true});
  (window as any).__finveilSelect=(address:string)=>{current=address;emit('accountsChanged',[address]);};
 },{accounts});
 page.on('pageerror',err=>console.error('Browser page error:',err.message));
 page.on('requestfailed',r=>console.error('Request failed:',new URL(r.url()).pathname,r.failure()?.errorText));
 page.on('console',m=>{if(m.type()==='error')console.error('Browser console:',m.text());});
 await page.goto('/');
 const go=async(name:string)=>{await page.getByRole('button',{name,exact:true}).click();await expect(page.getByRole('heading',{name,exact:true})).toBeVisible();};
 const action=async(name:string)=>{await page.getByRole('button',{name,exact:true}).click();};
 const waitValue=async(name:string)=>{await expect.poll(async()=>{const alert=await page.getByRole('alert').allTextContents();const value=await page.getByLabel(name,{exact:true}).inputValue();return alert.length?'ERROR: '+alert.join(' '):value?'READY':'WAITING '+(await page.getByRole('status').allTextContents()).join(' ');},{timeout:60000}).toBe('READY');};
 const field=(name:string)=>page.getByLabel(name,{exact:true});
 const status=async(value:string)=>expect(page.getByRole('status').filter({hasText:value})).toBeVisible({timeout:180000});
 const confirm=async()=>status('Confirmed');
 const select=async(index:number)=>{await page.evaluate(addr=>(window as any).__finveilSelect(addr),accounts[index]);await expect(page.locator('.wallet')).toContainText(accounts[index].slice(0,6),{timeout:15000,ignoreCase:true});};
 await expect(page.locator('.notice')).toContainText('Deployment loaded',{timeout:30000});
 await action('Connect wallet');await expect(page.locator('.wallet')).toContainText(accounts[0].slice(0,6),{timeout:15000,ignoreCase:true});
 await go('Stealth payments');await action('Generate shielded identity');await waitValue('Public shielded receive meta-address');
 await go('Shielded wallet');await action('Load local demo credential');await status('Loaded public local demo credential');
 await field('Amount (asset units)').fill('0.01');await action('Deposit with proof');await confirm();
 await field('Amount (asset units)').fill('0.004');await action('Encrypted split transfer');await confirm();
 await go('Stealth payments');await action('Scan and import shielded notes');await status('Imported 1 unspent notes');
 await go('Shielded wallet');await field('Amount (asset units)').fill('0.003');await action('Deposit with proof');await confirm();
 await go('Veil keys');await select(1);await action('Generate auditor encryption key');await waitValue('Auditor key JSON (private key stays local)');
 await action('Register public key for connected auditor');await confirm();await select(0);
 await field('Metadata (local plaintext)').fill('Synthetic invoice metadata');await action('Encrypt metadata');await waitValue('Encrypted record + local content key');
 await field('Auditor wallet').fill(accounts[1]);await field('Independent approver wallet').fill(accounts[2]);await action('Create grant');await confirm();
 await select(2);await action('Approve grant');await confirm();await select(0);
 await go('Proof studio');await field('Threshold (note asset units)').fill('0.001');await action('Generate real proof');await status('Proof generated locally');
 await go('Audit portal');await action('Verify on-chain');await status('Valid and grant active');
 await go('Proof studio');await page.getByLabel('Proof type',{exact:true}).selectOption('aggregate');await field('Threshold (note asset units)').fill('0.01');await action('Generate real proof');await status('Proof generated locally');
 expect(JSON.parse(await field('Public proof payload JSON').inputValue()).signals).toHaveLength(14);
 await action('Issue signed certificate');await status('Signed certificate created');
 await expect(page.getByAltText('Certificate verification QR')).toBeVisible();
 const cert=JSON.parse(await field('Signed certificate JSON').inputValue());expect(cert.signature).toMatch(/^0x/);
 const downloadPromise=page.waitForEvent('download');await action('Download certificate JSON');expect((await downloadPromise).suggestedFilename()).toBe('finveil-certificate.json');
 await go('Audit portal');await action('Verify signed certificate');await status('Certificate signature and live proof verified');
 await select(1);const reportDownload=page.waitForEvent('download');await action('Sign and download audit report');expect((await reportDownload).suggestedFilename()).toBe('finveil-audit-report.json');await select(0);
 await go('Veil keys');await action('Revoke grant');await confirm();
 await go('Audit portal');await action('Verify signed certificate');await status('Certificate signed but current policy is invalid');await action('Verify on-chain');await status('Invalid, stale, expired, consumed or revoked');
});
