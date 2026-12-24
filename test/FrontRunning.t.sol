// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/vulnerable/VulnerablePuzzle.sol";
import "../src/fixed/FixedPuzzle.sol";

contract FrontRunningTest is Test {
    address alice = makeAddr("alice");
    address bob = makeAddr("bob");
    bytes32 answerHash = keccak256("ethershield");
    bytes32 salt = bytes32(uint256(0x1234));

    // La transaction de Bob est executee avant celle d'Alice
    function test_FrontRunningStealsReward() public {
        VulnerablePuzzle puzzle = new VulnerablePuzzle{value: 5 ether}(answerHash);

        vm.prank(bob);
        puzzle.solve("ethershield");

        vm.prank(alice);
        vm.expectRevert(bytes("Already solved"));
        puzzle.solve("ethershield");

        assertEq(bob.balance, 5 ether);
        assertEq(alice.balance, 0);
    }

    function test_FixedBlocksFrontRunning() public {
        FixedPuzzle puzzle = new FixedPuzzle{value: 5 ether}(answerHash);
        bytes32 commitment = puzzle.getCommitment(alice, "ethershield", salt);
        vm.prank(alice);
        puzzle.commit(commitment);
        puzzle.closeCommits();

        // Bob voit la reponse et le sel, mais il est trop tard
        vm.prank(bob);
        vm.expectRevert(bytes("No matching commit"));
        puzzle.reveal("ethershield", salt);

        vm.prank(bob);
        vm.expectRevert(bytes("Commit phase closed"));
        puzzle.commit(commitment);

        vm.prank(alice);
        puzzle.reveal("ethershield", salt);
        assertEq(alice.balance, 5 ether);
    }

    function test_FixedRejectsEarlyReveal() public {
        FixedPuzzle puzzle = new FixedPuzzle{value: 5 ether}(answerHash);
        vm.prank(alice);
        vm.expectRevert(bytes("Commit phase still open"));
        puzzle.reveal("ethershield", salt);
    }

    function testFuzz_OnlyOwnerClosesCommits(address caller) public {
        FixedPuzzle puzzle = new FixedPuzzle{value: 5 ether}(answerHash);
        vm.assume(caller != address(this));
        vm.prank(caller);
        vm.expectRevert(bytes("Not owner"));
        puzzle.closeCommits();
    }
}
