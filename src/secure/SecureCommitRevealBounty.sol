// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

contract SecureCommitRevealBounty {
    bytes32 public immutable solutionHash;
    uint64 public immutable revealAfterBlock;
    mapping(address => bytes32) public commitments;
    bool public claimed;

    event CommitmentSubmitted(address indexed participant, bytes32 commitment);
    event PrizeClaimed(address indexed winner, uint256 amount);

    constructor(bytes32 _solutionHash, uint64 _revealAfterBlock) {
        require(_revealAfterBlock > block.number, "Invalid reveal block");
        solutionHash = _solutionHash;
        revealAfterBlock = _revealAfterBlock;
    }

    function fund() external payable {
        require(msg.value > 0, "Funding required");
    }

    function commit(bytes32 commitment) external {
        require(block.number < revealAfterBlock, "Commit phase ended");
        require(commitment != bytes32(0), "Invalid commitment");
        require(commitments[msg.sender] == bytes32(0), "Already committed");

        commitments[msg.sender] = commitment;
        emit CommitmentSubmitted(msg.sender, commitment);
    }

    function reveal(bytes32 solution, bytes32 salt) external {
        require(block.number >= revealAfterBlock, "Reveal phase not started");
        require(!claimed, "Already claimed");
        require(commitments[msg.sender] == keccak256(abi.encode(msg.sender, solution, salt)), "Invalid commitment");
        require(keccak256(abi.encode(solution)) == solutionHash, "Incorrect solution");

        claimed = true;
        uint256 prize = address(this).balance;
        emit PrizeClaimed(msg.sender, prize);

        (bool success,) = payable(msg.sender).call{value: prize}("");
        require(success, "Prize transfer failed");
    }
}
