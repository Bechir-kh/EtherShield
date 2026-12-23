// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.38;

contract SecurePullPayout {
    address public immutable owner;
    mapping(address => uint256) public pendingWithdrawals;
    uint256 public totalPendingWithdrawals;

    event DistributionCredited(address indexed recipient, uint256 amount);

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
        uint256 totalAmount = amount * recipients.length;
        require(address(this).balance >= totalPendingWithdrawals + totalAmount, "Insufficient balance");

        for (uint256 i; i < recipients.length; i++) {
            require(recipients[i] != address(0), "Invalid recipient");
            pendingWithdrawals[recipients[i]] += amount;
            emit DistributionCredited(recipients[i], amount);
        }
        totalPendingWithdrawals += totalAmount;
    }

    function withdrawTo(address payable recipient) external {
        require(recipient != address(0), "Invalid recipient");
        uint256 amount = pendingWithdrawals[msg.sender];
        require(amount > 0, "Nothing to withdraw");

        pendingWithdrawals[msg.sender] = 0;
        totalPendingWithdrawals -= amount;
        (bool success,) = recipient.call{value: amount}("");
        require(success, "Transfer failed");
    }

    receive() external payable {}
}
