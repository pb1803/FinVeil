// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";
import {Pausable} from "@openzeppelin/contracts/utils/Pausable.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {VeilKeyRegistry} from "./VeilKeyRegistry.sol";
interface IHash2 {function poseidon(uint256[2] memory) external view returns(uint256);}
interface IVerify5 {function verifyProof(uint256[2] calldata,uint256[2][2] calldata,uint256[2] calldata,uint256[5] calldata) external view returns(bool);}
interface IVerify11 {function verifyProof(uint256[2] calldata,uint256[2][2] calldata,uint256[2] calldata,uint256[11] calldata) external view returns(bool);}
interface IVerify13 {function verifyProof(uint256[2] calldata,uint256[2][2] calldata,uint256[2] calldata,uint256[13] calldata) external view returns(bool);}
/// @notice Experimental multi-asset commitment ledger. Asset ids are public; 0 is native currency.
contract FinVeilVault is AccessControl,Pausable,ReentrancyGuard {
 using SafeERC20 for IERC20;
 uint256 public constant FIELD=21888242871839275222246405745257275088548364400416034343698204186575808495617;
 uint256 public constant DEPTH=20; uint256 public constant CAPACITY=1<<DEPTH;
 bytes32 public constant ISSUER_ROLE=keccak256("ISSUER_ROLE");
 IHash2 public immutable hasher; IVerify5 public immutable depositVerifier; IVerify11 public immutable spendVerifier; IVerify13 public immutable policyVerifier; VeilKeyRegistry public immutable grants;
 uint256 public immutable domain; uint256 public root; uint256 public allowRoot; uint256 public count; uint256 public reservedSlots;
 uint256 public spentHistoryRoot; uint256 public spentCount;
 mapping(uint256=>bool) public issuerRoots;
 uint256[20] private zeros; uint256[20] private frontier;
 mapping(uint256=>bool) public commitments; mapping(uint256=>bool) public spent; mapping(uint256=>bool) public reserved;
 mapping(uint256=>bool) public depositEnabled; mapping(uint256=>uint256) public liabilities;
 mapping(address=>uint256) public auditorKey; mapping(address=>mapping(uint256=>bool)) public consumedChallenge;
 mapping(bytes32=>bool) public usedApprovalCommitment;
 struct Deal {uint256 releaseLeaf;uint256 refundLeaf;bytes32 buyerHash;bytes32 oracleHash;uint64 deadline;bool buyerOK;bool oracleOK;bool closed;}
 mapping(uint256=>Deal) public deals;
 error Invalid(); error InvalidProof(); error TransferFailed();
 event NoteInserted(uint256 indexed leaf,uint256 indexed index,uint256 root);
 event ShieldedAnnouncement(uint256 indexed leaf,bytes envelope);
 event AllowRootChanged(uint256 indexed root); event IssuerRootStatus(uint256 indexed root,bool active); event NoteSpent(uint256 indexed nullifier);
 event AssetConfigured(uint256 indexed assetId,bool enabled);
 event EscrowOpened(uint256 indexed id,uint256 releaseLeaf,uint256 refundLeaf,uint64 deadline);
 event EscrowClosed(uint256 indexed id,bool released); event PolicyConsumed(address indexed auditor,uint256 indexed challenge,uint256 policyHash);
 event AuditorRegistered(address indexed auditor,uint256 key);
 constructor(address h,address d,address s,address p,address g,address admin){
  if(h.code.length==0||d.code.length==0||s.code.length==0||p.code.length==0||g.code.length==0||admin==address(0))revert Invalid();
  hasher=IHash2(h);depositVerifier=IVerify5(d);spendVerifier=IVerify11(s);policyVerifier=IVerify13(p);grants=VeilKeyRegistry(g);
  domain=uint256(keccak256(abi.encode(block.chainid,address(this))))%FIELD;
  _grantRole(DEFAULT_ADMIN_ROLE,admin);_grantRole(ISSUER_ROLE,admin);depositEnabled[0]=true;
  uint256 z;for(uint256 i;i<DEPTH;i++){zeros[i]=z;z=hasher.poseidon([z,z]);}root=z;
 }
 function setPaused(bool v) external onlyRole(DEFAULT_ADMIN_ROLE){if(v)_pause();else _unpause();}
 function setAllowRoot(uint256 r) external onlyRole(ISSUER_ROLE){if(r>=FIELD)revert Invalid();if(allowRoot!=0){issuerRoots[allowRoot]=false;emit IssuerRootStatus(allowRoot,false);}allowRoot=r;if(r!=0){issuerRoots[r]=true;emit IssuerRootStatus(r,true);}emit AllowRootChanged(r);}
 function addIssuerRoot(uint256 r) external onlyRole(ISSUER_ROLE){if(r==0||r>=FIELD)revert Invalid();issuerRoots[r]=true;emit IssuerRootStatus(r,true);}
 function revokeIssuerRoot(uint256 r) external onlyRole(ISSUER_ROLE){issuerRoots[r]=false;if(allowRoot==r)allowRoot=0;emit IssuerRootStatus(r,false);}
 /// @notice Only reviewed, non-rebasing, conventional ERC-20s should be admitted. Disabling deposits never disables withdrawals.
 function setAsset(address token,bool enabled) external onlyRole(DEFAULT_ADMIN_ROLE){if(token==address(0)||token.code.length==0)revert Invalid();uint256 id=uint256(uint160(token));depositEnabled[id]=enabled;emit AssetConfigured(id,enabled);}
 function registerAuditorKey(uint256 key) external {if(key==0||key>=FIELD)revert Invalid();uint256 k=hasher.poseidon([uint256(uint160(msg.sender)),key]);auditorKey[msg.sender]=k;emit AuditorRegistered(msg.sender,k);}
 function _fresh(uint256 leaf) private view returns(bool){return leaf>0&&leaf<FIELD&&!commitments[leaf]&&!reserved[leaf];}
 function _insert(uint256 leaf) private {if(!_fresh(leaf)||count+reservedSlots>=CAPACITY)revert Invalid();commitments[leaf]=true;uint256 x=leaf;uint256 idx=count;for(uint256 i;i<DEPTH;i++){if(idx%2==0){frontier[i]=x;x=hasher.poseidon([x,zeros[i]]);}else{x=hasher.poseidon([frontier[i],x]);}idx/=2;}root=x;emit NoteInserted(leaf,count++,root);}
 function deposit(uint256[2] calldata a,uint256[2][2] calldata b,uint256[2] calldata c,uint256[5] calldata s) external payable nonReentrant whenNotPaused {
  uint256 value=s[0];uint256 asset=s[4];if(value==0||value>=2**96||!issuerRoots[s[2]]||s[2]==0||s[3]!=domain||asset>type(uint160).max||!depositEnabled[asset]||!_fresh(s[1]))revert Invalid();
  if(!depositVerifier.verifyProof(a,b,c,s))revert InvalidProof();
  if(asset==0){if(msg.value!=value)revert Invalid();}else{if(msg.value!=0)revert Invalid();IERC20 token=IERC20(address(uint160(asset)));uint256 beforeBalance=token.balanceOf(address(this));token.safeTransferFrom(msg.sender,address(this),value);if(token.balanceOf(address(this))!=beforeBalance+value)revert Invalid();}
  liabilities[asset]+=value;_insert(s[1]);
 }
 function envelopeContext(bytes calldata envelope) public pure returns(uint256){return envelope.length==0?0:uint256(keccak256(envelope))%FIELD;}
 function escrowContext(bytes32 buyerHash,bytes32 oracleHash,uint64 deadline,bytes calldata envelope) public view returns(uint256){return uint256(keccak256(abi.encode(domain,buyerHash,oracleHash,deadline,keccak256(envelope))))%FIELD;}
 function approvalCommitment(uint8 role,bytes32 secret) public view returns(bytes32){return keccak256(abi.encode(domain,role,secret));}
 function _spend(uint256[2] calldata a,uint256[2][2] calldata b,uint256[2] calldata c,uint256[11] calldata s) private {
  if(s[1]!=root||s[2]==0||spent[s[2]]||s[9]!=domain||s[10]>type(uint160).max||!spendVerifier.verifyProof(a,b,c,s))revert InvalidProof();
  spent[s[2]]=true;spentHistoryRoot=hasher.poseidon([spentHistoryRoot,s[2]]);spentCount++;emit NoteSpent(s[2]);
 }
 function transferNote(uint256[2] calldata a,uint256[2][2] calldata b,uint256[2] calldata c,uint256[11] calldata s,bytes calldata envelope) external nonReentrant whenNotPaused {
  if(s[7]!=0||s[8]!=envelopeContext(envelope)||envelope.length>4096||(envelope.length!=0&&s[3]==0)||s[6]>type(uint160).max||(s[5]==0?s[6]!=0:s[6]==0))revert Invalid();
  _spend(a,b,c,s);if(s[3]!=0)_insert(s[3]);if(s[4]!=0)_insert(s[4]);if(envelope.length!=0)emit ShieldedAnnouncement(s[3],envelope);
  if(s[5]!=0){uint256 asset=s[10];uint256 value=s[5];address to=address(uint160(s[6]));liabilities[asset]-=value;if(asset==0){(bool ok,)=payable(to).call{value:value}("");if(!ok)revert TransferFailed();}else{IERC20 token=IERC20(address(uint160(asset)));uint256 fromBefore=token.balanceOf(address(this));uint256 toBefore=token.balanceOf(to);token.safeTransfer(to,value);if(token.balanceOf(address(this))+value!=fromBefore||token.balanceOf(to)!=toBefore+value)revert Invalid();}}
 }
 /// @notice Approval preimages are single-use bearer capabilities; anyone may relay them.
 function openEscrow(uint256[2] calldata a,uint256[2][2] calldata b,uint256[2] calldata c,uint256[11] calldata s,bytes32 buyerHash,bytes32 oracleHash,uint64 deadline,bytes calldata envelope) external whenNotPaused {
  if(buyerHash==0||oracleHash==0||buyerHash==oracleHash||usedApprovalCommitment[buyerHash]||usedApprovalCommitment[oracleHash]||deadline<=block.timestamp||envelope.length>4096||s[7]!=1||s[5]!=0||s[6]!=0||s[8]!=escrowContext(buyerHash,oracleHash,deadline,envelope)||s[3]==s[4]||!_fresh(s[3])||!_fresh(s[4])||count+reservedSlots>=CAPACITY)revert Invalid();
  _spend(a,b,c,s);reserved[s[3]]=true;reserved[s[4]]=true;reservedSlots++;usedApprovalCommitment[buyerHash]=true;usedApprovalCommitment[oracleHash]=true;deals[s[2]]=Deal(s[3],s[4],buyerHash,oracleHash,deadline,false,false,false);emit EscrowOpened(s[2],s[3],s[4],deadline);if(envelope.length!=0)emit ShieldedAnnouncement(s[3],envelope);
 }
 function approveEscrow(uint256 id,uint8 role,bytes32 secret) external {Deal storage d=deals[id];if(d.buyerHash==0||d.closed||block.timestamp>=d.deadline)revert Invalid();bytes32 k=approvalCommitment(role,secret);if(role==0&&k==d.buyerHash&&!d.buyerOK)d.buyerOK=true;else if(role==1&&k==d.oracleHash&&!d.oracleOK)d.oracleOK=true;else revert Invalid();}
 function settleEscrow(uint256 id) external {Deal storage d=deals[id];if(d.buyerHash==0||d.closed)revert Invalid();bool release=d.buyerOK&&d.oracleOK;if(!release&&block.timestamp<d.deadline)revert Invalid();d.closed=true;reserved[d.releaseLeaf]=false;reserved[d.refundLeaf]=false;reservedSlots--;_insert(release?d.releaseLeaf:d.refundLeaf);emit EscrowClosed(id,release);}
 // Public signals: policyHash, grantBinding, predicate, threshold, root, auditorKey, scope, expiry, nonce, nullifier, domain, assetId, grantId.
 function checkPolicy(address auditor,uint256[2] calldata a,uint256[2][2] calldata b,uint256[2] calldata c,uint256[13] calldata s,uint256 scope,uint256 threshold,uint256 challenge,uint256 assetId,bytes32 grantId) public view returns(bool){
  return !paused()&&s[2]==1&&s[3]==threshold&&s[4]==root&&s[5]!=0&&s[5]==auditorKey[auditor]&&s[6]==scope&&s[7]>block.timestamp&&s[8]!=0&&s[8]==challenge&&!consumedChallenge[auditor][s[8]]&&s[9]!=0&&!spent[s[9]]&&s[10]==domain&&s[11]==assetId&&s[12]==uint256(grantId)&&grants.policyActive(grantId,auditor,s[5],scope,s[7],challenge,assetId)&&policyVerifier.verifyProof(a,b,c,s);
 }
 function consumePolicy(uint256[2] calldata a,uint256[2][2] calldata b,uint256[2] calldata c,uint256[13] calldata s,uint256 scope,uint256 threshold,uint256 challenge,uint256 assetId,bytes32 grantId) external whenNotPaused {
  if(!checkPolicy(msg.sender,a,b,c,s,scope,threshold,challenge,assetId,grantId))revert InvalidProof();
  consumedChallenge[msg.sender][s[8]]=true;emit PolicyConsumed(msg.sender,s[8],s[0]);
 }
}
