// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/vulnerable/VulnerableSigVault.sol";
import "../src/fixed/FixedSigVault.sol";

// Démo automatique sur Anvil. Les clés ci-dessous sont les clés PUBLIQUES de test d'Anvil.
contract SignatureReplayScript is Script {
    uint256 constant SIGNER_KEY = 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80;
    uint256 constant DEPLOYER_KEY = 0x59c6995e998f97a5a0044966f0945389dc9e86dae88c7a8412f4603b6b78690d;
    uint256 constant ATTACKER_KEY = 0x5de4111afa1a4b94908f83103eb1f1706367c2e68ca870fc3fb9a804cdab365a;

    function run() external {
        require(block.chainid == 31337, "Anvil uniquement");
        address signer = vm.addr(SIGNER_KEY);
        address payable attacker = payable(vm.addr(ATTACKER_KEY));

        vm.startBroadcast(DEPLOYER_KEY);
        VulnerableSigVault vulnerable = new VulnerableSigVault(signer);
        FixedSigVault vault = new FixedSigVault(signer);
        vulnerable.deposit{value: 5 ether}();
        vault.deposit{value: 5 ether}();
        vm.stopBroadcast();

        // 1. Attaque : une seule signature, 5 retraits
        bytes32 hash = keccak256(abi.encodePacked(attacker, uint256(1 ether)));
        bytes32 ethHash = keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", hash));
        bytes memory sig = _sign(ethHash);

        vm.startBroadcast(ATTACKER_KEY);
        for (uint256 i = 0; i < 5; i++) {
            vulnerable.withdrawWithSig(attacker, 1 ether, sig);
        }
        vm.stopBroadcast();
        console.log("VULNERABLE - fonds restants (wei):", vulnerable.totalFunds());

        // 2. Correction : un retrait légitime passe
        uint256 deadline = block.timestamp + 1 hours;
        bytes memory goodSig = _sign(_digest(address(vault), attacker, 0, deadline));

        vm.startBroadcast(ATTACKER_KEY);
        vault.withdrawWithSig(attacker, 1 ether, deadline, goodSig);
        vm.stopBroadcast();

        // 3. Le replay échoue (simulé, aucune transaction envoyée)
        try vault.withdrawWithSig(attacker, 1 ether, deadline, goodSig) {
            revert("Le replay a reussi !");
        } catch Error(string memory reason) {
            console.log("FIXED - replay bloque :", reason);
        }
        console.log("FIXED - fonds restants (wei):", vault.totalFunds());
    }

    function _sign(bytes32 digest) internal pure returns (bytes memory) {
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(SIGNER_KEY, digest);
        return abi.encodePacked(r, s, v);
    }

    function _digest(address vault, address to, uint256 nonce, uint256 deadline) internal view returns (bytes32) {
        bytes32 domain = keccak256(
            abi.encode(
                keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),
                keccak256("FixedSigVault"),
                keccak256("1"),
                block.chainid,
                vault
            )
        );
        bytes32 structHash = keccak256(
            abi.encode(
                keccak256("Withdraw(address to,uint256 amount,uint256 nonce,uint256 deadline)"),
                to,
                uint256(1 ether),
                nonce,
                deadline
            )
        );
        return keccak256(abi.encodePacked("\x19\x01", domain, structHash));
    }
}
