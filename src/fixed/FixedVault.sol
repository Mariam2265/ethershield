// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract FixedVault is ReentrancyGuard {
    mapping(address => uint256) public balances;

    function deposit() external payable {
        balances[msg.sender] += msg.value;
    }

    function withdraw() external nonReentrant {
        uint256 amount = balances[msg.sender];
        require(amount > 0, "No balance");

        balances[msg.sender] = 0;                       // 1. update state FIRST
        (bool ok, ) = msg.sender.call{value: amount}(""); // 2. then send money
        require(ok, "Transfer failed");
    }

    function totalFunds() external view returns (uint256) {
        return address(this).balance;
    }
}