// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/fixed/FixedWallet.sol";
import "../src/vulnerable/PhishingAttack.sol";

// Handler: the owner keeps being phished, and random callers try to use tx.origin
contract WalletHandler is Test {
    FixedWallet public wallet;
    PhishingAttack public phishing;
    address public owner;

    constructor(FixedWallet _wallet, address _owner) {
        wallet = _wallet;
        owner = _owner;
        phishing = new PhishingAttack(address(_wallet));
    }

    // msg.sender = owner AND tx.origin = owner, but the call goes through the attacker
    function phishOwner() public {
        vm.prank(owner, owner);
        try phishing.claimAirdrop() {} catch {}
    }

    // Any other caller, with tx.origin = owner
    function randomCaller(address caller, uint256 amount) public {
        if (caller == owner) return;
        vm.prank(caller, owner);
        try wallet.transferTo(payable(caller), amount) {} catch {}
    }
}

contract TxOriginInvariantTest is Test {
    FixedWallet wallet;
    WalletHandler handler;
    address owner = makeAddr("owner");

    function setUp() public {
        vm.deal(owner, 10 ether);
        vm.startPrank(owner);
        wallet = new FixedWallet();
        wallet.deposit{value: 5 ether}();
        vm.stopPrank();

        handler = new WalletHandler(wallet, owner);
        targetContract(address(handler));
    }

    // Whatever happens, the wallet is never drained
    function invariant_FundsAlwaysSafe() public view {
        assertEq(address(wallet).balance, 5 ether);
    }
}
