// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/fixed/FixedVault.sol";
import "../src/vulnerable/Attacker.sol";

// Handler: makes random calls to the vault and tracks what should be inside
contract VaultHandler is Test {
    FixedVault public vault;
    Attacker public attacker;
    address[] public actors;

    uint256 public ghostDeposited;
    uint256 public ghostWithdrawn;

    constructor(FixedVault _vault) {
        vault = _vault;
        attacker = new Attacker(address(_vault));
        actors.push(makeAddr("actor1"));
        actors.push(makeAddr("actor2"));
        actors.push(makeAddr("actor3"));
    }

    function deposit(uint256 actorSeed, uint256 amount) public {
        address actor = actors[actorSeed % actors.length];
        amount = bound(amount, 1, 10 ether);
        vm.deal(actor, amount);
        vm.prank(actor);
        vault.deposit{value: amount}();
        ghostDeposited += amount;
    }

    function withdraw(uint256 actorSeed) public {
        address actor = actors[actorSeed % actors.length];
        uint256 bal = vault.balances(actor);
        if (bal == 0) return;
        vm.prank(actor);
        vault.withdraw();
        ghostWithdrawn += bal;
    }

    // The attacker keeps trying the reentrancy attack. It must never steal anything.
    function tryAttack(uint256 amount) public {
        amount = bound(amount, 1 ether, 5 ether);
        vm.deal(address(this), amount);
        try attacker.attack{value: amount}() {} catch {}
    }

    function sumBalances() public view returns (uint256 total) {
        for (uint256 i = 0; i < actors.length; i++) {
            total += vault.balances(actors[i]);
        }
    }
}

contract ReentrancyInvariantTest is Test {
    FixedVault vault;
    VaultHandler handler;

    function setUp() public {
        vault = new FixedVault();
        handler = new VaultHandler(vault);
        targetContract(address(handler));
    }

    // Rule 1: vault balance = total deposited - total withdrawn
    function invariant_BalanceMatchesAccounting() public view {
        assertEq(
            address(vault).balance,
            handler.ghostDeposited() - handler.ghostWithdrawn()
        );
    }

    // Rule 2: the vault can always pay everything it owes
    function invariant_VaultIsSolvent() public view {
        assertGe(address(vault).balance, handler.sumBalances());
    }
}