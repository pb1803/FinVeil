require("dotenv").config();
require("@nomicfoundation/hardhat-ethers");
require("@nomicfoundation/hardhat-chai-matchers");
const {subtask}=require("hardhat/config");
const {TASK_COMPILE_SOLIDITY_GET_SOLC_BUILD}=require("hardhat/builtin-tasks/task-names");
subtask(TASK_COMPILE_SOLIDITY_GET_SOLC_BUILD).setAction(async ({solcVersion},hre,runSuper)=>{
 if(solcVersion==="0.8.27")return {compilerPath:require.resolve("solc/soljson.js"),isSolcJs:true,version:solcVersion,longVersion:require("solc").version()};
 return runSuper();
});
const accounts=process.env.DEPLOYER_PRIVATE_KEY?[process.env.DEPLOYER_PRIVATE_KEY]:[];
module.exports={solidity:{version:"0.8.27",settings:{optimizer:{enabled:true,runs:200},viaIR:true}},paths:{sources:"./contracts",tests:"./test",cache:"./cache",artifacts:"./artifacts"},networks:{hardhat:{chainId:31337},localhost:{url:"http://127.0.0.1:8545",chainId:31337},amoy:{url:process.env.AMOY_RPC_URL||"http://127.0.0.1:8545",chainId:80002,accounts},sepolia:{url:process.env.SEPOLIA_RPC_URL||"http://127.0.0.1:8545",chainId:11155111,accounts}},mocha:{timeout:240000}};
