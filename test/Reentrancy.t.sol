// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/vulnerable/VulnerableVault.sol";
import "../src/vulnerable/Attacker.sol";
import "../src/fixed/FixedVault.sol";

contract ReentrancyTest is Test {
    address honestUser = makeAddr("honestUser");
    address hacker = makeAddr("hacker");

    function setUp() public {
        vm.deal(honestUser, 10 ether);
        vm.deal(hacker, 10 ether);
    }

    // The exploit WORKS on the vulnerable vault
    function test_ExploitVulnerableVault() public {
        VulnerableVault vault = new VulnerableVault();

        vm.prank(honestUser);
        vault.deposit{value: 5 ether}();
        assertEq(vault.totalFunds(), 5 ether);

        vm.startPrank(hacker);
        Attacker attacker = new Attacker(address(vault));
        attacker.attack{value: 1 ether}();
        vm.stopPrank();

        assertEq(vault.totalFunds(), 0);        // vault drained
        assertEq(attacker.stolen(), 6 ether);   // attacker holds 6 ETH
    }

    // The same exploit is BLOCKED on the fixed vault
    function test_FixedVaultBlocksAttack() public {
        FixedVault vault = new FixedVault();

        vm.prank(honestUser);
        vault.deposit{value: 5 ether}();

        vm.startPrank(hacker);
        Attacker attacker = new Attacker(address(vault));
        vm.expectRevert(bytes("Transfer failed"));
        attacker.attack{value: 1 ether}();
        vm.stopPrank();

        assertEq(vault.totalFunds(), 5 ether);  // funds intact
        assertEq(attacker.stolen(), 0);         // attacker gets nothing
    }
}