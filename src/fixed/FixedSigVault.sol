// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/utils/cryptography/EIP712.sol";
import "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";

contract FixedSigVault is EIP712 {
    address public immutable signer;
    mapping(address => uint256) public nonces;

    bytes32 private constant WITHDRAW_TYPEHASH =
        keccak256("Withdraw(address to,uint256 amount,uint256 nonce,uint256 deadline)");

    constructor(address _signer) EIP712("FixedSigVault", "1") {
        require(_signer != address(0), "Zero signer");
        signer = _signer;
    }

    function deposit() external payable {}

    function withdrawWithSig(address payable to, uint256 amount, uint256 deadline, bytes calldata sig) external {
        // DEFENSE 1 : expiration
        require(block.timestamp <= deadline, "Signature expired");

        // DEFENSE 2 : nonce dans le message signé
        // DEFENSE 3 : message lié au contrat et à la chaîne (EIP-712)
        bytes32 structHash = keccak256(abi.encode(WITHDRAW_TYPEHASH, to, amount, nonces[to], deadline));
        require(ECDSA.recover(_hashTypedDataV4(structHash), sig) == signer, "Bad signature");

        // On consomme le nonce AVANT de payer
        nonces[to]++;

        (bool ok,) = to.call{value: amount}("");
        require(ok, "Transfer failed");
    }

    function totalFunds() external view returns (uint256) {
        return address(this).balance;
    }
}
