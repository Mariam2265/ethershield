// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/vulnerable/VulnerableTreasury.sol";
import "../src/fixed/FixedTreasury.sol";

contract AccessControlTest is Test {
    address admin = makeAddr("admin");
    address user = makeAddr("user");
    address hacker = makeAddr("hacker");

    function setUp() public {
        vm.deal(admin, 10 ether);
        vm.deal(user, 10 ether);
    }

    // The exploit WORKS on the vulnerable treasury
    function test_ExploitVulnerableTreasury() public {
        vm.prank(admin);
        VulnerableTreasury t = new VulnerableTreasury();

        vm.prank(user);
        t.deposit{value: 5 ether}();
        assertEq(address(t).balance, 5 ether);

        vm.startPrank(hacker);
        t.setFee(100);          // changes a critical parameter
        t.setOwner(hacker);     // takes ownership
        t.withdrawAll();        // drains the funds
        vm.stopPrank();

        assertEq(t.owner(), hacker);
        assertEq(t.feePercent(), 100);
        assertEq(address(t).balance, 0);
        assertEq(hacker.balance, 5 ether);
    }

    // The same actions are BLOCKED on the fixed treasury
    function test_FixedTreasuryBlocksAttacker() public {
        vm.prank(admin);
        FixedTreasury t = new FixedTreasury();

        vm.prank(user);
        t.deposit{value: 5 ether}();

        bytes32 feeRole = t.FEE_MANAGER_ROLE();

        vm.startPrank(hacker);
        vm.expectRevert();
        t.setFee(100);
        vm.expectRevert();
        t.withdrawAll();
        vm.expectRevert();
        t.grantRole(feeRole, hacker);
        vm.stopPrank();

        assertEq(t.feePercent(), 1);               // fee unchanged
        assertEq(address(t).balance, 5 ether);     // funds intact
        assertEq(hacker.balance, 0);               // attacker gets nothing
    }

    // The legitimate admin can still do their job
    function test_AdminStillWorks() public {
        vm.startPrank(admin);
        FixedTreasury t = new FixedTreasury();
        t.setFee(5);
        vm.stopPrank();
        assertEq(t.feePercent(), 5);

        vm.prank(user);
        t.deposit{value: 5 ether}();

        vm.prank(admin);
        t.withdrawAll();
        assertEq(admin.balance, 15 ether);         // 10 + 5
    }

    // FUZZ: any random address without a role cannot change the fee
    function testFuzz_OnlyFeeManagerCanSetFee(address caller, uint256 newFee) public {
        vm.assume(caller != admin);

        vm.prank(admin);
        FixedTreasury t = new FixedTreasury();

        vm.prank(caller);
        vm.expectRevert();
        t.setFee(newFee);

        assertEq(t.feePercent(), 1);
    }
}
