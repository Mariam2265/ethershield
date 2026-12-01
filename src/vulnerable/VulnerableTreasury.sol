// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract VulnerableTreasury {
    address public owner;
    uint256 public feePercent;

    constructor() {
        owner = msg.sender;
        feePercent = 1;
    }

    function deposit() external payable {}

    // BUG: no access control, anyone can take ownership
    function setOwner(address newOwner) external {
        owner = newOwner;
    }

    // BUG: no access control, anyone can change the fee
    function setFee(uint256 newFee) external {
        feePercent = newFee;
    }

    function withdrawAll() external {
        require(msg.sender == owner, "Not owner");
        (bool ok, ) = msg.sender.call{value: address(this).balance}("");
        require(ok, "Transfer failed");
    }
}
