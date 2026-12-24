// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract FixedPuzzle {
    address public immutable owner;
    bytes32 public immutable answerHash;
    bool public commitsClosed;
    bool public solved;
    mapping(address => bytes32) public commitments;

    constructor(bytes32 _answerHash) payable {
        owner = msg.sender;
        answerHash = _answerHash;
    }

    // Phase 1 : on envoie seulement une empreinte
    function commit(bytes32 commitment) external {
        require(!commitsClosed, "Commit phase closed");
        commitments[msg.sender] = commitment;
    }

    function closeCommits() external {
        require(msg.sender == owner, "Not owner");
        commitsClosed = true;
    }

    // Phase 2 : on revele, seulement apres la fermeture des commits
    function reveal(string calldata answer, bytes32 salt) external {
        require(commitsClosed, "Commit phase still open");
        require(!solved, "Already solved");
        require(commitments[msg.sender] == getCommitment(msg.sender, answer, salt), "No matching commit");
        require(keccak256(bytes(answer)) == answerHash, "Wrong answer");
        solved = true;
        (bool ok,) = msg.sender.call{value: address(this).balance}("");
        require(ok, "Transfer failed");
    }

    function getCommitment(address who, string calldata answer, bytes32 salt) public pure returns (bytes32) {
        return keccak256(abi.encode(who, answer, salt));
    }

    function totalFunds() external view returns (uint256) {
        return address(this).balance;
    }
}
