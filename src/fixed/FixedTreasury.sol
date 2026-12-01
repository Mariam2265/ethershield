// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/AccessControl.sol";

contract FixedTreasury is AccessControl {
    bytes32 public constant FEE_MANAGER_ROLE = keccak256("FEE_MANAGER_ROLE");
    uint256 public feePercent;

    constructor() {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(FEE_MANAGER_ROLE, msg.sender);
        feePercent = 1;
    }

    function deposit() external payable {}

    // Only the fee manager can change the fee, and it is capped
    function setFee(uint256 newFee) external onlyRole(FEE_MANAGER_ROLE) {
        require(newFee <= 10, "Fee too high");
        feePercent = newFee;
    }

    // Only the admin can withdraw
    function withdrawAll() external onlyRole(DEFAULT_ADMIN_ROLE) {
        (bool ok, ) = msg.sender.call{value: address(this).balance}("");
        require(ok, "Transfer failed");
    }
}
