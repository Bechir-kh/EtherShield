// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

contract VulnerableFrontRunningBounty {
    bytes32 public immutable solutionHash;
    bool public claimed;

    constructor(bytes32 _solutionHash) {
        solutionHash = _solutionHash;
    }

    function fund() external payable {
        require(msg.value > 0, "Funding required");
    }

    function claim(bytes32 solution) external {
        require(!claimed, "Already claimed");
        require(keccak256(abi.encode(solution)) == solutionHash, "Incorrect solution");

        claimed = true;
        uint256 prize = address(this).balance;
        (bool success,) = payable(msg.sender).call{value: prize}("");
        require(success, "Prize transfer failed");
    }
}
