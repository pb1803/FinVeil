import {mkdir,readFile,writeFile,rename,unlink} from 'node:fs/promises';
import {join} from 'node:path';import {createHash,randomUUID} from 'node:crypto';
export class SnapshotStore {
 constructor(directory,namespace){this.directory=directory;this.namespace=namespace;}
 path(key){return join(this.directory,createHash('sha256').update(JSON.stringify([this.namespace,key])).digest('hex')+'.json');}
 async get(key,blockHash){try{const entry=JSON.parse(await readFile(this.path(key),'utf8'));return entry.blockHash===blockHash?entry.value:null;}catch(e){if(e.code==='ENOENT'||e instanceof SyntaxError)return null;throw e;}}
 async put(key,blockHash,value){await mkdir(this.directory,{recursive:true,mode:0o700});const file=this.path(key),tmp=file+'.'+randomUUID()+'.tmp';try{await writeFile(tmp,JSON.stringify({blockHash,value}),{mode:0o600});await rename(tmp,file);}finally{await unlink(tmp).catch(e=>{if(e.code!=='ENOENT')throw e;});}return value;}
 async readThrough(key,blockHash,fetch){const existing=await this.get(key,blockHash);return existing===null?this.put(key,blockHash,await fetch()):existing;}
}
