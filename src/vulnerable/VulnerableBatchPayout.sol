// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

contract VulnerableBatchPayout {
    address public immutable owner;

    constructor() {
        owner = msg.sender;
    }

    function deposit() external payable {
        require(msg.value > 0, "Deposit required");
    }

    function distribute(address payable[] calldata recipients, uint256 amount) external {
        require(msg.sender == owner, "Not authorized");
        require(recipients.length > 0, "No recipients");
        require(amount > 0, "Invalid amount");
        require(address(this).balance >= amount * recipients.length, "Insufficient balance");

        for (uint256 i; i < recipients.length; i++) {
            (bool success,) = recipients[i].call{value: amount}("");
            require(success, "Payout failed");
        }
    }

    receive() external payable {}
}
