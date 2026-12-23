// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "forge-std/console.sol";

// Shared helpers for all local deployment scripts
abstract contract AnvilBase is Script {
    // Anvil's public default test mnemonic (fake funds only, never use on a real network)
    string internal constant MNEMONIC = "test test test test test test test test test test test junk";

    // Safety: refuse to run anywhere except a local Anvil node
    modifier onlyLocalAnvil() {
        require(block.chainid == 31337, "Local Anvil only (chainid 31337)");
        _;
    }

    // Private key of Anvil account number `index`
    function key(uint32 index) internal view returns (uint256) {
        return vm.deriveKey(MNEMONIC, index);
    }
}
