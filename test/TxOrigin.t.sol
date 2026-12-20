// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/vulnerable/VulnerableWallet.sol";
import "../src/vulnerable/PhishingAttack.sol";
import "../src/fixed/FixedWallet.sol";

contract TxOriginTest is Test {
    address owner = makeAddr("owner");
    address hacker = makeAddr("hacker");

    function setUp() public {
        vm.deal(owner, 10 ether);
    }

    // The wallet LOOKS protected: a direct call from the hacker is refused
    function test_DirectCallRefusedOnVulnerableWallet() public {
        vm.startPrank(owner);
        VulnerableWallet wallet = new VulnerableWallet();
        wallet.deposit{value: 5 ether}();
        vm.stopPrank();

        vm.startPrank(hacker);
        vm.expectRevert(bytes("Not owner"));
        wallet.transferTo(payable(hacker), 5 ether);
        vm.stopPrank();
    }

    // The exploit WORKS: the owner is tricked into calling the malicious contract
    function test_ExploitVulnerableWallet() public {
        vm.startPrank(owner);
        VulnerableWallet wallet = new VulnerableWallet();
        wallet.deposit{value: 5 ether}();
        vm.stopPrank();

        vm.prank(hacker);
        PhishingAttack phishing = new PhishingAttack(address(wallet));

        // startPrank(sender, origin): msg.sender = owner AND tx.origin = owner
        vm.startPrank(owner, owner);
        phishing.claimAirdrop();
        vm.stopPrank();

        assertEq(wallet.totalFunds(), 0);       // wallet drained
        assertEq(hacker.balance, 5 ether);      // hacker holds the funds
    }

    // The same phishing attack is BLOCKED on the fixed wallet
    function test_FixedWalletBlocksPhishing() public {
        vm.startPrank(owner);
        FixedWallet wallet = new FixedWallet();
        wallet.deposit{value: 5 ether}();
        vm.stopPrank();

        vm.prank(hacker);
        PhishingAttack phishing = new PhishingAttack(address(wallet));

        vm.startPrank(owner, owner);
        vm.expectRevert(bytes("Not owner"));
        phishing.claimAirdrop();
        vm.stopPrank();

        assertEq(wallet.totalFunds(), 5 ether);  // funds intact
        assertEq(hacker.balance, 0);             // hacker gets nothing
    }

    // The legitimate owner can still use the fixed wallet
    function test_OwnerCanStillTransfer() public {
        address friend = makeAddr("friend");

        vm.startPrank(owner);
        FixedWallet wallet = new FixedWallet();
        wallet.deposit{value: 5 ether}();
        wallet.transferTo(payable(friend), 2 ether);
        vm.stopPrank();

        assertEq(friend.balance, 2 ether);
        assertEq(wallet.totalFunds(), 3 ether);
    }

    // FUZZ: any other caller is refused, even when tx.origin is the owner
    function testFuzz_FixedWalletIgnoresTxOrigin(address intermediary, uint256 amount) public {
        vm.assume(intermediary != owner);
        amount = bound(amount, 1, 5 ether);

        vm.startPrank(owner);
        FixedWallet wallet = new FixedWallet();
        wallet.deposit{value: 5 ether}();
        vm.stopPrank();

        // msg.sender = any other address, tx.origin = owner
        vm.startPrank(intermediary, owner);
        vm.expectRevert(bytes("Not owner"));
        wallet.transferTo(payable(intermediary), amount);
        vm.stopPrank();

        assertEq(wallet.totalFunds(), 5 ether);
    }
}