// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";
import {Pausable} from "@openzeppelin/contracts/utils/Pausable.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
interface IHash2 {function poseidon(uint256[2] memory) external view returns(uint256);}
interface IVerify4 {function verifyProof(uint256[2] calldata,uint256[2][2] calldata,uint256[2] calldata,uint256[4] calldata) external view returns(bool);}
interface IVerify10 {function verifyProof(uint256[2] calldata,uint256[2][2] calldata,uint256[2] calldata,uint256[10] calldata) external view returns(bool);}
/// @notice Experimental native-asset note ledger. Requires matching generated verifiers.
contract FinVeilVault is AccessControl,Pausable,ReentrancyGuard {
 uint256 public constant FIELD=21888242871839275222246405745257275088548364400416034343698204186575808495617;
 uint256 public constant CAPACITY=256;
 bytes32 public constant ISSUER_ROLE=keccak256("ISSUER_ROLE");
 IHash2 public immutable hasher; IVerify4 public immutable depositVerifier; IVerify10 public immutable spendVerifier; IVerify10 public immutable policyVerifier;
 uint256 public immutable domain; uint256 public root; uint256 public allowRoot; uint256 public count; uint256 public reservedSlots;
 uint256[8] private zeros; uint256[8] private frontier;
 mapping(uint256=>bool) public commitments; mapping(uint256=>bool) public spent; mapping(uint256=>bool) public reserved;
 mapping(address=>uint256) public auditorKey; mapping(address=>mapping(uint256=>bool)) public consumedChallenge;
 struct Deal {uint256 releaseLeaf;uint256 refundLeaf;address buyer;address oracle;uint64 deadline;bool buyerOK;bool oracleOK;bool closed;}
 mapping(uint256=>Deal) public deals;
 error Invalid(); error InvalidProof(); error TransferFailed();
 event NoteInserted(uint256 indexed leaf,uint256 indexed index,uint256 root);
 event AllowRootChanged(uint256 indexed root); event NoteSpent(uint256 indexed nullifier);
 event EscrowOpened(uint256 indexed id,uint256 releaseLeaf,uint256 refundLeaf,uint64 deadline);
 event EscrowClosed(uint256 indexed id,bool released); event PolicyConsumed(address indexed auditor,uint256 indexed challenge,uint256 policyHash);
 event AuditorRegistered(address indexed auditor,uint256 key);
 constructor(address h,address d,address s,address p,address admin){
  if(h.code.length==0||d.code.length==0||s.code.length==0||p.code.length==0||admin==address(0))revert Invalid();
  hasher=IHash2(h);depositVerifier=IVerify4(d);spendVerifier=IVerify10(s);policyVerifier=IVerify10(p);
  domain=uint256(keccak256(abi.encode(block.chainid,address(this))))%FIELD;
  _grantRole(DEFAULT_ADMIN_ROLE,admin);_grantRole(ISSUER_ROLE,admin);
  uint256 z;for(uint256 i;i<8;i++){zeros[i]=z;z=hasher.poseidon([z,z]);}root=z;
 }
 function setPaused(bool v) external onlyRole(DEFAULT_ADMIN_ROLE){if(v)_pause();else _unpause();}
 function setAllowRoot(uint256 r) external onlyRole(ISSUER_ROLE){if(r>=FIELD)revert Invalid();allowRoot=r;emit AllowRootChanged(r);}
 function registerAuditorKey(uint256 key) external {if(key==0||key>=FIELD)revert Invalid();uint256 k=hasher.poseidon([uint256(uint160(msg.sender)),key]);auditorKey[msg.sender]=k;emit AuditorRegistered(msg.sender,k);}
 function _fresh(uint256 leaf) private view returns(bool){return leaf>0&&leaf<FIELD&&!commitments[leaf]&&!reserved[leaf];}
 function _insert(uint256 leaf) private {if(!_fresh(leaf)||count+reservedSlots>=CAPACITY)revert Invalid();commitments[leaf]=true;uint256 x=leaf;uint256 idx=count;for(uint256 i;i<8;i++){if(idx%2==0){frontier[i]=x;x=hasher.poseidon([x,zeros[i]]);}else{x=hasher.poseidon([frontier[i],x]);}idx/=2;}root=x;emit NoteInserted(leaf,count++,root);}
 /// @notice Deposit proof binds actual native value and issuer membership to a commitment.
 function deposit(uint256[2] calldata a,uint256[2][2] calldata b,uint256[2] calldata c,uint256[4] calldata s) external payable whenNotPaused {
  if(msg.value==0||msg.value>=2**96||s[0]!=msg.value||s[2]!=allowRoot||allowRoot==0||s[3]!=domain||!_fresh(s[1]))revert Invalid();
  if(!depositVerifier.verifyProof(a,b,c,s))revert InvalidProof();_insert(s[1]);
 }
 function escrowContext(address buyer,address oracle,uint64 deadline) public view returns(uint256){return uint256(keccak256(abi.encode(domain,buyer,oracle,deadline)))%FIELD;}
 function _spend(uint256[2] calldata a,uint256[2][2] calldata b,uint256[2] calldata c,uint256[10] calldata s) private {
  if(s[1]!=root||s[2]==0||spent[s[2]]||s[9]!=domain||!spendVerifier.verifyProof(a,b,c,s))revert InvalidProof();
  spent[s[2]]=true;emit NoteSpent(s[2]);
 }
 function transferNote(uint256[2] calldata a,uint256[2][2] calldata b,uint256[2] calldata c,uint256[10] calldata s) external nonReentrant whenNotPaused {
  if(s[7]!=0||s[8]!=0||s[6]>type(uint160).max||(s[5]==0?s[6]!=0:s[6]==0))revert Invalid();
  _spend(a,b,c,s);if(s[3]!=0)_insert(s[3]);if(s[4]!=0)_insert(s[4]);
  if(s[5]!=0){(bool ok,)=payable(address(uint160(s[6]))).call{value:s[5]}("");if(!ok)revert TransferFailed();}
 }
 /// @notice Consume input and reserve a slot for one of two equal-value alternatives.
 function openEscrow(uint256[2] calldata a,uint256[2][2] calldata b,uint256[2] calldata c,uint256[10] calldata s,address buyer,address oracle,uint64 deadline) external whenNotPaused {
  if(buyer==address(0)||oracle==address(0)||buyer==oracle||deadline<=block.timestamp||s[7]!=1||s[5]!=0||s[6]!=0||s[8]!=escrowContext(buyer,oracle,deadline)||s[3]==s[4]||!_fresh(s[3])||!_fresh(s[4])||count+reservedSlots>=CAPACITY)revert Invalid();
  _spend(a,b,c,s);reserved[s[3]]=true;reserved[s[4]]=true;reservedSlots++;deals[s[2]]=Deal(s[3],s[4],buyer,oracle,deadline,false,false,false);emit EscrowOpened(s[2],s[3],s[4],deadline);
 }
 function approveEscrow(uint256 id) external {Deal storage d=deals[id];if(d.buyer==address(0)||d.closed||block.timestamp>=d.deadline)revert Invalid();if(msg.sender==d.buyer&&!d.buyerOK)d.buyerOK=true;else if(msg.sender==d.oracle&&!d.oracleOK)d.oracleOK=true;else revert Invalid();}
 function settleEscrow(uint256 id) external {Deal storage d=deals[id];if(d.buyer==address(0)||d.closed)revert Invalid();bool release=d.buyerOK&&d.oracleOK;if(!release&&block.timestamp<d.deadline)revert Invalid();d.closed=true;reserved[d.releaseLeaf]=false;reserved[d.refundLeaf]=false;reservedSlots--;_insert(release?d.releaseLeaf:d.refundLeaf);emit EscrowClosed(id,release);}
 function checkPolicy(address auditor,uint256[2] calldata a,uint256[2][2] calldata b,uint256[2] calldata c,uint256[10] calldata s,uint256 scope,uint256 threshold,uint256 challenge) public view returns(bool){
  return s[1]==1&&s[2]==threshold&&s[3]==root&&s[4]!=0&&s[4]==auditorKey[auditor]&&s[5]==scope&&s[6]>block.timestamp&&s[7]!=0&&s[7]==challenge&&!consumedChallenge[auditor][s[7]]&&s[8]!=0&&!spent[s[8]]&&s[9]==domain&&policyVerifier.verifyProof(a,b,c,s);
 }
 function consumePolicy(uint256[2] calldata a,uint256[2][2] calldata b,uint256[2] calldata c,uint256[10] calldata s,uint256 scope,uint256 threshold,uint256 challenge) external whenNotPaused {
  if(!checkPolicy(msg.sender,a,b,c,s,scope,threshold,challenge))revert InvalidProof();
  consumedChallenge[msg.sender][s[7]]=true;emit PolicyConsumed(msg.sender,s[7],s[0]);
 }
}
