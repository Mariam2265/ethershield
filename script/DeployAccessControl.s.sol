// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./AnvilBase.s.sol";
import "../src/vulnerable/VulnerableTreasury.sol";
import "../src/fixed/FixedTreasury.sol";

contract DeployAccessControl is AnvilBase {
    function run() external onlyLocalAnvil {
        // Account 0 = owner / admin (the attacker is account 1, a plain wallet)
        vm.startBroadcast(key(0));
        VulnerableTreasury vulnerable = new VulnerableTreasury();
        FixedTreasury fixedTreasury = new FixedTreasury();
        vulnerable.deposit{value: 5 ether}();
        fixedTreasury.deposit{value: 5 ether}();
        vm.stopBroadcast();

        console.log("VulnerableTreasury :", address(vulnerable));
        console.log("FixedTreasury      :", address(fixedTreasury));
        console.log("Admin (account 0)  :", vm.addr(key(0)));
        console.log("Attacker (account 1):", vm.addr(key(1)));
    }
}
