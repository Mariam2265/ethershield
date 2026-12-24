// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./AnvilBase.s.sol";
import "../src/vulnerable/VulnerableVault.sol";
import "../src/vulnerable/Attacker.sol";
import "../src/fixed/FixedVault.sol";

contract DeployReentrancy is AnvilBase {
    function run() external onlyLocalAnvil {
        // Account 0 = honest user, account 1 = attacker
        vm.startBroadcast(key(0));
        VulnerableVault vulnerable = new VulnerableVault();
        FixedVault fixedVault = new FixedVault();
        vulnerable.deposit{value: 5 ether}();
        fixedVault.deposit{value: 5 ether}();
        vm.stopBroadcast();

        vm.startBroadcast(key(1));
        Attacker attackVulnerable = new Attacker(address(vulnerable));
        Attacker attackFixed = new Attacker(address(fixedVault));
        vm.stopBroadcast();

        console.log("VulnerableVault        :", address(vulnerable));
        console.log("Attacker -> vulnerable :", address(attackVulnerable));
        console.log("FixedVault             :", address(fixedVault));
        console.log("Attacker -> fixed      :", address(attackFixed));
    }
}
