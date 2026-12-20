// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/fixed/FixedTreasury.sol";

// Handler: a hacker randomly tries every privileged action
contract TreasuryHandler is Test {
    FixedTreasury public treasury;
    address public hacker = makeAddr("hacker");

    constructor(FixedTreasury _treasury) {
        treasury = _treasury;
    }

    function attackSetFee(uint256 fee) public {
        vm.prank(hacker);
        try treasury.setFee(fee) {} catch {}
    }

    function attackWithdraw() public {
        vm.prank(hacker);
        try treasury.withdrawAll() {} catch {}
    }

    function attackGrantRole(uint8 which) public {
        bytes32 role = which % 2 == 0
            ? treasury.DEFAULT_ADMIN_ROLE()
            : treasury.FEE_MANAGER_ROLE();
        vm.prank(hacker);
        try treasury.grantRole(role, hacker) {} catch {}
    }
}

contract AccessControlInvariantTest is Test {
    FixedTreasury treasury;
    TreasuryHandler handler;
    address admin = makeAddr("admin");

    function setUp() public {
        vm.deal(admin, 10 ether);
        vm.startPrank(admin);
        treasury = new FixedTreasury();
        treasury.deposit{value: 5 ether}();
        vm.stopPrank();

        handler = new TreasuryHandler(treasury);
        targetContract(address(handler));
    }

    // The fee never changes without the fee manager
    function invariant_FeeNeverChanges() public view {
        assertEq(treasury.feePercent(), 1);
    }

    // The hacker never obtains any role
    function invariant_HackerHasNoRole() public view {
        assertFalse(treasury.hasRole(treasury.DEFAULT_ADMIN_ROLE(), handler.hacker()));
        assertFalse(treasury.hasRole(treasury.FEE_MANAGER_ROLE(), handler.hacker()));
    }

    // The funds are never drained
    function invariant_FundsAreSafe() public view {
        assertEq(address(treasury).balance, 5 ether);
    }
}