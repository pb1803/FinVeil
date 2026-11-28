// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
/// @notice Native payments to one-time recipient addresses; sender and amount remain public.
contract StealthRegistry is ReentrancyGuard {
 event Announcement(address indexed stealth,bytes ephemeral,uint8 viewTag,bytes memo);
 error Invalid();error TransferFailed();
 function pay(address payable stealth,bytes calldata ephemeral,uint8 viewTag,bytes calldata memo) external payable nonReentrant {
  if(stealth==address(0)||msg.value==0||ephemeral.length!=33||memo.length>4096)revert Invalid();
  (bool ok,)=stealth.call{value:msg.value}("");if(!ok)revert TransferFailed();
  emit Announcement(stealth,ephemeral,viewTag,memo);
 }
}
