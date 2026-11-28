// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;
/// @notice Scoped ciphertext authorization; does not enforce erasure of a disclosed key.
contract VeilKeyRegistry {
 struct Grant{address owner;address auditor;address approver;uint64 expiry;uint256 scope;bool approved;bool revoked;}
 mapping(bytes32=>Grant) public grants;
 event Granted(bytes32 indexed id,address indexed owner,address indexed auditor,uint256 scope,uint64 expiry);
 event Approved(bytes32 indexed id);event Revoked(bytes32 indexed id);
 error Invalid();
 function grant(bytes32 id,address auditor,address approver,uint64 expiry,uint256 scope) external {
  if(id==0||grants[id].owner!=address(0)||auditor==address(0)||approver==address(0)||approver==msg.sender||approver==auditor||auditor==msg.sender||expiry<=block.timestamp||scope==0)revert Invalid();
  grants[id]=Grant(msg.sender,auditor,approver,expiry,scope,false,false);emit Granted(id,msg.sender,auditor,scope,expiry);
 }
 function approve(bytes32 id) external {Grant storage g=grants[id];if(g.approver!=msg.sender||g.revoked||g.approved||g.expiry<=block.timestamp)revert Invalid();g.approved=true;emit Approved(id);}
 function revoke(bytes32 id) external {Grant storage g=grants[id];if(g.owner!=msg.sender)revert Invalid();g.revoked=true;emit Revoked(id);}
 function active(bytes32 id,address auditor,uint256 scope) external view returns(bool){Grant storage g=grants[id];return g.owner!=address(0)&&g.auditor==auditor&&g.scope==scope&&g.approved&&!g.revoked&&g.expiry>block.timestamp;}
}
