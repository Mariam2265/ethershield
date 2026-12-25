// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract VulnerableAuction {
    address public highestBidder;
    uint256 public highestBid;

    function bid() external payable {
        require(msg.value > highestBid, "Bid too low");
        if (highestBidder != address(0)) {
            // BUG : si ce remboursement echoue, plus personne ne peut encherir
            (bool ok,) = highestBidder.call{value: highestBid}("");
            require(ok, "Refund failed");
        }
        highestBidder = msg.sender;
        highestBid = msg.value;
    }
}
