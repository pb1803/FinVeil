// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;
/// @notice Active, exact-context grants. Revocation does not erase previously received plaintext.
contract VeilKeyRegistry {
 uint256 constant FIELD=21888242871839275222246405745257275088548364400416034343698204186575808495617;
 struct Grant{address owner;address auditor;address approver;uint64 expiry;uint256 scope;uint256 key;uint256 challenge;uint256 assetId;bool approved;bool revoked;}
 mapping(bytes32=>Grant) public grants;
 event Granted(bytes32 indexed id,address indexed owner,address indexed auditor,uint256 scope,uint64 expiry);
 event Approved(bytes32 indexed id);event Revoked(bytes32 indexed id);
 error Invalid();
 function grant(bytes32 id,address auditor,address approver,uint64 expiry,uint256 scope,uint256 key,uint256 challenge,uint256 assetId) external {
  if(uint256(id)==0||uint256(id)>=FIELD||grants[id].owner!=address(0)||auditor==address(0)||approver==address(0)||approver==msg.sender||approver==auditor||auditor==msg.sender||expiry<=block.timestamp||scope==0||scope>=FIELD||key==0||key>=FIELD||challenge==0||challenge>=FIELD||assetId>type(uint160).max)revert Invalid();
  grants[id]=Grant(msg.sender,auditor,approver,expiry,scope,key,challenge,assetId,false,false);emit Granted(id,msg.sender,auditor,scope,expiry);
 }
 function approve(bytes32 id) external {Grant storage g=grants[id];if(g.approver!=msg.sender||g.revoked||g.approved||g.expiry<=block.timestamp)revert Invalid();g.approved=true;emit Approved(id);}
 function revoke(bytes32 id) external {Grant storage g=grants[id];if(g.owner!=msg.sender)revert Invalid();g.revoked=true;emit Revoked(id);}
 function active(bytes32 id,address auditor,uint256 scope) public view returns(bool){Grant storage g=grants[id];return g.owner!=address(0)&&g.auditor==auditor&&g.scope==scope&&g.approved&&!g.revoked&&g.expiry>block.timestamp;}
 function policyActive(bytes32 id,address auditor,uint256 key,uint256 scope,uint256 expiry,uint256 challenge,uint256 assetId) external view returns(bool){Grant storage g=grants[id];return active(id,auditor,scope)&&g.key==key&&g.expiry==expiry&&g.challenge==challenge&&g.assetId==assetId;}
}
