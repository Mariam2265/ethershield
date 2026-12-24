// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/vulnerable/VulnerableAuction.sol";
import "../src/vulnerable/DosAttacker.sol";
import "../src/fixed/FixedAuction.sol";

contract DenialOfServiceTest is Test {
    address alice = makeAddr("alice");
    address bob = makeAddr("bob");
    DosAttacker attacker;

    function setUp() public {
        attacker = new DosAttacker();
        vm.deal(alice, 100 ether);
        vm.deal(bob, 100 ether);
    }

    function test_DosBlocksVulnerableAuction() public {
        VulnerableAuction auction = new VulnerableAuction();
        vm.prank(alice);
        auction.bid{value: 1 ether}();
        vm.prank(bob);
        attacker.attack{value: 2 ether}(address(auction));

        vm.prank(alice);
        vm.expectRevert(bytes("Refund failed"));
        auction.bid{value: 3 ether}();

        assertEq(auction.highestBidder(), address(attacker));
    }

    function test_FixedAuctionResistsDos() public {
        FixedAuction auction = new FixedAuction();
        vm.prank(alice);
        auction.bid{value: 1 ether}();
        vm.prank(bob);
        attacker.attack{value: 2 ether}(address(auction));
        vm.prank(alice);
        auction.bid{value: 3 ether}();

        assertEq(auction.highestBidder(), alice);
        assertEq(auction.pendingReturns(address(attacker)), 2 ether);

        vm.prank(alice);
        auction.withdraw();
        assertEq(alice.balance, 97 ether);
        assertEq(auction.pendingReturns(alice), 0);
    }

    function test_CannotWithdrawTwice() public {
        FixedAuction auction = new FixedAuction();
        vm.prank(alice);
        auction.bid{value: 1 ether}();
        vm.prank(bob);
        auction.bid{value: 2 ether}();

        vm.startPrank(alice);
        auction.withdraw();
        vm.expectRevert(bytes("Nothing to withdraw"));
        auction.withdraw();
        vm.stopPrank();
    }

    function testFuzz_HigherBidAlwaysAccepted(uint256 amount) public {
        amount = bound(amount, 3 ether, 100 ether);
        FixedAuction auction = new FixedAuction();
        vm.prank(bob);
        attacker.attack{value: 2 ether}(address(auction));

        vm.prank(alice);
        auction.bid{value: amount}();
        assertEq(auction.highestBidder(), alice);
    }
}
