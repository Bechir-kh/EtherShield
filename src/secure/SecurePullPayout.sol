// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

contract SecurePullPayout {
    address public immutable owner;
    mapping(address => uint256) public pendingWithdrawals;

    constructor() {
        owner = msg.sender;
    }

    function deposit() external payable {
        require(msg.value > 0, "Deposit required");
    }

    function distribute(address[] calldata recipients, uint256 amount) external {
        require(msg.sender == owner, "Not authorized");
        require(recipients.length > 0, "No recipients");
        require(amount > 0, "Invalid amount");
        require(address(this).balance >= amount * recipients.length, "Insufficient balance");

        for (uint256 i; i < recipients.length; i++) {
            require(recipients[i] != address(0), "Invalid recipient");
            pendingWithdrawals[recipients[i]] += amount;
        }
    }

    function withdrawTo(address payable recipient) external {
        require(recipient != address(0), "Invalid recipient");
        uint256 amount = pendingWithdrawals[msg.sender];
        require(amount > 0, "Nothing to withdraw");

        pendingWithdrawals[msg.sender] = 0;
        (bool success,) = recipient.call{value: amount}("");
        require(success, "Transfer failed");
    }

    receive() external payable {}
}
