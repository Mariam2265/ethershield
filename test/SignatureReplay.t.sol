// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/vulnerable/VulnerableSigVault.sol";
import "../src/fixed/FixedSigVault.sol";

contract SignatureReplayTest is Test {
    address signer;
    uint256 signerKey;
    address attacker = makeAddr("attacker");

    VulnerableSigVault vulnerable;
    FixedSigVault vault;

    function setUp() public {
        (signer, signerKey) = makeAddrAndKey("signer");
        vulnerable = new VulnerableSigVault(signer);
        vault = new FixedSigVault(signer);
        vm.deal(address(this), 20 ether);
        vulnerable.deposit{value: 5 ether}();
        vault.deposit{value: 5 ether}();
    }

    function _signVulnerable(address to, uint256 amount) internal view returns (bytes memory) {
        bytes32 hash = keccak256(abi.encodePacked(to, amount));
        bytes32 ethHash = keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", hash));
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(signerKey, ethHash);
        return abi.encodePacked(r, s, v);
    }

    function _signFixed(FixedSigVault target, address to, uint256 amount, uint256 deadline)
        internal
        view
        returns (bytes memory)
    {
        bytes32 domain = keccak256(
            abi.encode(
                keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),
                keccak256("FixedSigVault"),
                keccak256("1"),
                block.chainid,
                address(target)
            )
        );
        bytes32 structHash = keccak256(
            abi.encode(
                keccak256("Withdraw(address to,uint256 amount,uint256 nonce,uint256 deadline)"),
                to,
                amount,
                target.nonces(to),
                deadline
            )
        );
        bytes32 digest = keccak256(abi.encodePacked("\x19\x01", domain, structHash));
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(signerKey, digest);
        return abi.encodePacked(r, s, v);
    }

    // L'attaque FONCTIONNE sur le vault vulnérable
    function test_ReplayDrainsVulnerableVault() public {
        bytes memory sig = _signVulnerable(attacker, 1 ether);
        for (uint256 i = 0; i < 5; i++) {
            vulnerable.withdrawWithSig(payable(attacker), 1 ether, sig);
        }
        assertEq(vulnerable.totalFunds(), 0);
        assertEq(attacker.balance, 5 ether);
    }

    // La même attaque est BLOQUÉE sur le vault corrigé
    function test_FixedBlocksReplay() public {
        uint256 deadline = block.timestamp + 1 hours;
        bytes memory sig = _signFixed(vault, attacker, 1 ether, deadline);
        vault.withdrawWithSig(payable(attacker), 1 ether, deadline, sig);

        vm.expectRevert(bytes("Bad signature"));
        vault.withdrawWithSig(payable(attacker), 1 ether, deadline, sig);

        assertEq(vault.totalFunds(), 4 ether);
        assertEq(vault.nonces(attacker), 1);
    }

    function test_FixedRejectsExpiredSignature() public {
        uint256 deadline = block.timestamp + 1 hours;
        bytes memory sig = _signFixed(vault, attacker, 1 ether, deadline);
        vm.warp(deadline + 1);

        vm.expectRevert(bytes("Signature expired"));
        vault.withdrawWithSig(payable(attacker), 1 ether, deadline, sig);
    }

    function test_FixedRejectsOtherContract() public {
        FixedSigVault other = new FixedSigVault(signer);
        other.deposit{value: 5 ether}();
        uint256 deadline = block.timestamp + 1 hours;
        bytes memory sig = _signFixed(vault, attacker, 1 ether, deadline);

        vm.expectRevert(bytes("Bad signature"));
        other.withdrawWithSig(payable(attacker), 1 ether, deadline, sig);
    }

    function test_FixedRejectsOtherChain() public {
        uint256 deadline = block.timestamp + 1 hours;
        bytes memory sig = _signFixed(vault, attacker, 1 ether, deadline);
        vm.chainId(999);

        vm.expectRevert(bytes("Bad signature"));
        vault.withdrawWithSig(payable(attacker), 1 ether, deadline, sig);
    }

    // Fuzzing : on ne peut pas changer le montant signé
    function testFuzz_FixedRejectsTamperedAmount(uint256 amount) public {
        vm.assume(amount != 1 ether);
        uint256 deadline = block.timestamp + 1 hours;
        bytes memory sig = _signFixed(vault, attacker, 1 ether, deadline);

        vm.expectRevert(bytes("Bad signature"));
        vault.withdrawWithSig(payable(attacker), amount, deadline, sig);
    }
}
