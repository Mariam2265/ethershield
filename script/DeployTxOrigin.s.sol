// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./AnvilBase.s.sol";
import "../src/vulnerable/VulnerableWallet.sol";
import "../src/vulnerable/PhishingAttack.sol";
import "../src/fixed/FixedWallet.sol";

contract DeployTxOrigin is AnvilBase {
    function run() external onlyLocalAnvil {
        // Account 0 = wallet owner (the victim), account 1 = attacker
        vm.startBroadcast(key(0));
        VulnerableWallet vulnerable = new VulnerableWallet();
        FixedWallet fixedWallet = new FixedWallet();
        vulnerable.deposit{value: 5 ether}();
        fixedWallet.deposit{value: 5 ether}();
        vm.stopBroadcast();

        vm.startBroadcast(key(1));
        PhishingAttack phishVulnerable = new PhishingAttack(address(vulnerable));
        PhishingAttack phishFixed = new PhishingAttack(address(fixedWallet));
        vm.stopBroadcast();

        console.log("VulnerableWallet       :", address(vulnerable));
        console.log("Phishing -> vulnerable :", address(phishVulnerable));
        console.log("FixedWallet            :", address(fixedWallet));
        console.log("Phishing -> fixed      :", address(phishFixed));
    }
}
