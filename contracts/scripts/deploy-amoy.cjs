const hre=require('hardhat');
if(hre.network.name!=='amoy')throw Error('Use --network amoy');
if(!process.env.AMOY_RPC_URL||!process.env.DEPLOYER_PRIVATE_KEY)throw Error('Configure dedicated testnet credentials locally');
require('./deploy.cjs');
