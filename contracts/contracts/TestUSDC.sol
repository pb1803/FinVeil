// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
/// @notice Test token, no fiat backing or monetary value.
contract TestUSDC is ERC20,Ownable {
 constructor(address admin) ERC20("FinVeil Test USD","tUSDC") Ownable(admin){_mint(admin,1_000_000*10**6);}
 function decimals() public pure override returns(uint8){return 6;}
 function mint(address to,uint256 amount) external onlyOwner{_mint(to,amount);}
}
