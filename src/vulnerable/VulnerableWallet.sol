// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract VulnerableWallet {
    address public owner;

    constructor() {
        owner = msg.sender;
    }

    function deposit() external payable {}

    // BUG: authenticates with tx.origin instead of msg.sender
    function transferTo(address payable to, uint256 amount) external {
        require(tx.origin == owner, "Not owner");
        (bool ok,) = to.call{value: amount}("");
        require(ok, "Transfer failed");
    }

    function totalFunds() external view returns (uint256) {
        return address(this).balance;
    }
}
