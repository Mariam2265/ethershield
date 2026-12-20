// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract FixedWallet {
    address public owner;

    constructor() {
        owner = msg.sender;
    }

    function deposit() external payable {}

    // FIX: authenticates with msg.sender (the direct caller)
    function transferTo(address payable to, uint256 amount) external {
        require(msg.sender == owner, "Not owner");
        (bool ok, ) = to.call{value: amount}("");
        require(ok, "Transfer failed");
    }

    function totalFunds() external view returns (uint256) {
        return address(this).balance;
    }
}