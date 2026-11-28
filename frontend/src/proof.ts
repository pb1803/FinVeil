import {buildPoseidon} from 'circomlibjs';
import {groth16} from 'snarkjs';
import {merkle} from './crypto.mjs';
let instance:Promise<any>|undefined;
export async function hasher(){const p=await(instance??=buildPoseidon());return (...values:bigint[])=>BigInt(p.F.toString(p(values)));}
export type Note={amount:string;secret:string;blind:string;domain:string;assetId:string};
export type RecipientNote=Omit<Note,'secret'>&{ownerKey:string};
export async function noteFields(note:Note|RecipientNote){const h=await hasher(),key='secret' in note?h(BigInt(note.secret),BigInt(note.domain)):BigInt(note.ownerKey);const commitment=h(BigInt(note.amount),BigInt(note.assetId),key,BigInt(note.blind));return {key,commitment,nullifier:'secret' in note?h(BigInt(note.secret),commitment,BigInt(note.domain)):0n};}
export async function membership(note:Note,leaves:string[]){const {commitment}=await noteFields(note);const h=await hasher();return merkle(leaves,h,leaves.findIndex(x=>BigInt(x)===commitment));}
export async function prove(circuit:'Deposit'|'Spend'|'Policy',witness:Record<string,unknown>){const input=JSON.parse(JSON.stringify(witness,(_,x)=>typeof x==='bigint'?String(x):x));const base=(import.meta.env.VITE_ARTIFACT_BASE_URL||'/zk').replace(/\/$/,'');const {proof,publicSignals}=await groth16.fullProve(input,base+'/'+circuit+'.wasm',base+'/'+circuit+'.zkey');const [a,b,c,signals]=JSON.parse('['+await groth16.exportSolidityCallData(proof,publicSignals)+']');return {a,b,c,signals};}
export async function spendWitness(note:Note,leaves:string[],outputs:[Note|RecipientNote|null,Note|RecipientNote|null],withdrawn:bigint,recipient:bigint,mode:number,context:bigint){const t=await membership(note,leaves),f=await noteFields(note);for(const x of outputs)if(x&&(x.assetId!==note.assetId||x.domain!==note.domain))throw Error('Output asset or deployment mismatch');const data=await Promise.all(outputs.map(x=>x?noteFields(x):null));return {...note,...t,nullifier:f.nullifier,out0:data[0]?.commitment??0n,out1:data[1]?.commitment??0n,withdrawn,recipient,mode,context,values:outputs.map(x=>x?.amount??'0'),keys:data.map(x=>x?.key??0n),blinds:outputs.map(x=>x?.blind??'0')};}
