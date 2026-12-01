
const fs=require('node:fs'),path=require('node:path'),{spawnSync}=require('node:child_process');
const root=path.resolve(__dirname,'..'),npm=process.env.npm_execpath;
if(process.versions.node.split('.')[0]!=='22')throw Error('Use Node.js 22 (nvm use 22)');
if(!npm)throw Error('Run npm run demo:ready');
function run(args){const r=spawnSync(process.execPath,[npm,...args],{cwd:root,stdio:'inherit'});if(r.error)throw r.error;if(r.status!==0)process.exit(r.status??1);}
if(!fs.existsSync(path.join(root,'node_modules/hardhat/package.json')))run([fs.existsSync(path.join(root,'package-lock.json'))?'ci':'install','--no-audit','--no-fund']);
require('./demo-local.cjs');
