// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.38;

contract VulnerableTxOrigin {
    address public immutable owner;

    constructor() {
        owner = msg.sender;
    }

    function deposit() external payable {
        require(msg.value > 0, "Deposit required");
    }

    function withdrawAll() external {
        require(tx.origin == owner, "Not authorized");

        uint256 amount = address(this).balance;
        require(amount > 0, "Vault is empty");

        (bool success,) = payable(msg.sender).call{value: amount}("");
        require(success, "Transfer failed");
    }

    receive() external payable {}
}
