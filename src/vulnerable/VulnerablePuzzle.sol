// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract VulnerablePuzzle {
    bytes32 public immutable answerHash;
    bool public solved;

    constructor(bytes32 _answerHash) payable {
        answerHash = _answerHash;
    }

    function solve(string calldata answer) external {
        require(!solved, "Already solved");
        require(keccak256(bytes(answer)) == answerHash, "Wrong answer");
        // BUG : la reponse est visible dans la transaction avant validation
        solved = true;
        (bool ok,) = msg.sender.call{value: address(this).balance}("");
        require(ok, "Transfer failed");
    }

    function totalFunds() external view returns (uint256) {
        return address(this).balance;
    }
}
