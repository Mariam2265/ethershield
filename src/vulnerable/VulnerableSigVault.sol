// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract VulnerableSigVault {
    address public signer;

    constructor(address _signer) {
        signer = _signer;
    }

    function deposit() external payable {}

    function withdrawWithSig(address payable to, uint256 amount, bytes calldata sig) external {
        // Le message signé contient seulement (to, amount)
        bytes32 hash = keccak256(abi.encodePacked(to, amount));
        bytes32 ethHash = keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", hash));

        require(_recover(ethHash, sig) == signer, "Bad signature");

        // BUG : rien n'empêche de réutiliser la même signature
        (bool ok,) = to.call{value: amount}("");
        require(ok, "Transfer failed");
    }

    function totalFunds() external view returns (uint256) {
        return address(this).balance;
    }

    function _recover(bytes32 h, bytes memory sig) internal pure returns (address) {
        require(sig.length == 65, "Bad sig length");
        bytes32 r;
        bytes32 s;
        uint8 v;
        assembly {
            r := mload(add(sig, 32))
            s := mload(add(sig, 64))
            v := byte(0, mload(add(sig, 96)))
        }
        if (v < 27) v += 27;
        return ecrecover(h, v, r, s);
    }
}
