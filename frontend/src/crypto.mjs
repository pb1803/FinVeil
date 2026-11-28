import {ethers} from 'ethers';
const N=BigInt('0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEBAAEDCE6AF48A03BBFD25E8CD0364141');
export const FIELD=21888242871839275222246405745257275088548364400416034343698204186575808495617n;
function randomScalar(limit){let n;do{n=BigInt(ethers.hexlify(globalThis.crypto.getRandomValues(new Uint8Array(32))));}while(n===0n||n>=limit);return n;}
export function randomField(){return randomScalar(FIELD).toString();}
export function newNote(amount,domain,secret=randomField(),assetId=0n){return {amount:String(amount),domain:String(domain),secret:String(secret),blind:randomField(),assetId:String(assetId)};}
const scalar=x=>ethers.toBeHex(x,32);
export function newStealthIdentity(){const spend=ethers.Wallet.createRandom(),view=ethers.Wallet.createRandom();return {spend:spend.privateKey,view:view.privateKey,meta:{spend:spend.signingKey.compressedPublicKey,view:view.signingKey.compressedPublicKey}};}
function tweak(privateKey,publicKey){const shared=new ethers.SigningKey(privateKey).computeSharedSecret(publicKey);const hash=ethers.keccak256(ethers.concat([ethers.toUtf8Bytes('FinVeil/stealth/v1'),shared]));return {n:BigInt(hash)%N,tag:Number(BigInt(hash)>>248n)};}
export function createStealthPayment(meta){const eph=ethers.Wallet.createRandom();const {n,tag}=tweak(eph.privateKey,meta.view);if(n===0n)throw Error('Retry ephemeral key');const dest=ethers.SigningKey.addPoints(meta.spend,ethers.SigningKey.computePublicKey(scalar(n)),false);return {destination:ethers.computeAddress(dest),ephemeralPublicKey:eph.signingKey.compressedPublicKey,viewTag:tag};}
export function scanStealth(identity,announcement){const {n,tag}=tweak(identity.view,announcement.ephemeralPublicKey);if(!n||tag!==Number(announcement.viewTag))return null;const k=(BigInt(identity.spend)+n)%N;if(!k)return null;const w=new ethers.Wallet(scalar(k));return w.address.toLowerCase()===announcement.destination.toLowerCase()?w.privateKey:null;}
// Sparse padded tree: O(n + depth) hashes for n occupied leaves, never materialize empty capacity.
export function merkle(leaves,hash,index,depth=20){
 if(leaves.length>2**depth||index<0||index>=leaves.length)throw Error('Note not found');
 let level=leaves.map(BigInt),j=index,zero=0n;const siblings=[],directions=[];
 for(let i=0;i<depth;i++){siblings.push(String(level[j^1]??zero));directions.push(j%2);const next=[];for(let k=0;k<level.length;k+=2)next.push(hash(level[k],level[k+1]??zero));level=next;zero=hash(zero,zero);j=Math.floor(j/2);}
 return {root:String(level[0]??zero),siblings,directions};
}
const subtle=()=>globalThis.crypto.subtle;const enc=new TextEncoder();const dec=new TextDecoder();const hex=ethers.hexlify;const bytes=ethers.getBytes;
export async function newAuditorKey(){const keys=await subtle().generateKey({name:'ECDH',namedCurve:'P-256'},true,['deriveBits']);return {publicKey:await subtle().exportKey('jwk',keys.publicKey),privateKey:await subtle().exportKey('jwk',keys.privateKey)};}
export function publicKeyField(jwk){if(jwk.kty!=='EC'||jwk.crv!=='P-256'||!jwk.x||!jwk.y)throw Error('Invalid public key');return BigInt(ethers.keccak256(ethers.toUtf8Bytes(JSON.stringify([jwk.crv,jwk.x,jwk.y]))))%FIELD;}
async function wrapKey(priv,pub,scope){const key=await subtle().importKey('jwk',priv,{name:'ECDH',namedCurve:'P-256'},false,['deriveBits']);const remote=await subtle().importKey('jwk',pub,{name:'ECDH',namedCurve:'P-256'},false,[]);const bits=await subtle().deriveBits({name:'ECDH',public:remote},key,256);const material=await subtle().importKey('raw',bits,'HKDF',false,['deriveKey']);return subtle().deriveKey({name:'HKDF',hash:'SHA-256',salt:bytes(scope),info:enc.encode('FinVeil-v2/key-wrap')},material,{name:'AES-GCM',length:256},false,['encrypt','decrypt']);}
export async function sealMetadata(text){const key=crypto.getRandomValues(new Uint8Array(32));const iv=crypto.getRandomValues(new Uint8Array(12));const k=await subtle().importKey('raw',key,'AES-GCM',false,['encrypt']);const ciphertext=hex(new Uint8Array(await subtle().encrypt({name:'AES-GCM',iv},k,enc.encode(text))));const scope=ethers.keccak256(ethers.concat([iv,ciphertext]));return {key:hex(key),iv:hex(iv),ciphertext,scope};}
export async function releaseMetadata(record,auditorPublic,grantId){const eph=await newAuditorKey();const k=await wrapKey(eph.privateKey,auditorPublic,record.scope);const iv=crypto.getRandomValues(new Uint8Array(12));const wrapped=await subtle().encrypt({name:'AES-GCM',iv,additionalData:bytes(grantId)},k,bytes(record.key));return {scope:record.scope,iv:record.iv,ciphertext:record.ciphertext,grantId,ephemeral:eph.publicKey,wrapIv:hex(iv),wrapped:hex(new Uint8Array(wrapped))};}
export async function openMetadata(bundle,privateKey){if(ethers.keccak256(ethers.concat([bundle.iv,bundle.ciphertext]))!==bundle.scope)throw Error('Scope mismatch');const key=await wrapKey(privateKey,bundle.ephemeral,bundle.scope);const raw=await subtle().decrypt({name:'AES-GCM',iv:bytes(bundle.wrapIv),additionalData:bytes(bundle.grantId)},key,bytes(bundle.wrapped));const k=await subtle().importKey('raw',raw,'AES-GCM',false,['decrypt']);return dec.decode(await subtle().decrypt({name:'AES-GCM',iv:bytes(bundle.iv)},k,bytes(bundle.ciphertext)));}

export function newShieldedIdentity(hash,domain){const secret=randomField(),view=new ethers.SigningKey(scalar(randomScalar(N)));return {secret,view:view.privateKey,meta:{ownerKey:String(hash(BigInt(secret),BigInt(domain))),view:view.compressedPublicKey,domain:String(domain)}};}
async function noteCipherKey(privateKey,publicKey,commitment,domain){
 const shared=new ethers.SigningKey(privateKey).computeSharedSecret(publicKey);
 const material=await subtle().importKey('raw',bytes(shared),'HKDF',false,['deriveKey']);
 return subtle().deriveKey({name:'HKDF',hash:'SHA-256',salt:bytes(scalar(BigInt(domain))),info:bytes(ethers.concat([enc.encode('FinVeil/shielded-note/v1'),scalar(BigInt(commitment))]))},material,{name:'AES-GCM',length:256},false,['encrypt','decrypt']);
}
export async function encryptShieldedNote(note,meta,hash){
 if(String(note.domain)!==String(meta.domain)||String(note.ownerKey)!==String(meta.ownerKey))throw Error('Wrong recipient deployment');
 const leaf=hash(BigInt(note.amount),BigInt(note.assetId),BigInt(note.ownerKey),BigInt(note.blind));
 const eph=ethers.Wallet.createRandom(),iv=crypto.getRandomValues(new Uint8Array(12)),key=await noteCipherKey(eph.privateKey,meta.view,leaf,note.domain);
 const ciphertext=await subtle().encrypt({name:'AES-GCM',iv,additionalData:bytes(scalar(leaf))},key,enc.encode(JSON.stringify(note)));
 const envelope=hex(enc.encode(JSON.stringify({ephemeral:eph.signingKey.compressedPublicKey,iv:hex(iv),ciphertext:hex(new Uint8Array(ciphertext))})));
 return {leaf:String(leaf),envelope};
}
export async function decryptShieldedNote(identity,announcement,hash,domain){
 try{
 const leaf=BigInt(announcement.leaf),env=JSON.parse(dec.decode(bytes(announcement.envelope))),key=await noteCipherKey(identity.view,env.ephemeral,leaf,domain);
 const note=JSON.parse(dec.decode(await subtle().decrypt({name:'AES-GCM',iv:bytes(env.iv),additionalData:bytes(scalar(leaf))},key,bytes(env.ciphertext))));
 const ownerKey=hash(BigInt(identity.secret),BigInt(domain)),amount=BigInt(note.amount),asset=BigInt(note.assetId),blind=BigInt(note.blind);
 if(String(note.domain)!==String(domain)||BigInt(note.ownerKey)!==ownerKey||amount<=0n||amount>=2n**96n||asset<0n||asset>=2n**160n||blind<=0n||blind>=FIELD||hash(amount,asset,ownerKey,blind)!==leaf)return null;
 return {amount:String(amount),assetId:String(asset),blind:String(blind),domain:String(domain),secret:String(identity.secret)};
 }catch{return null;}
}
