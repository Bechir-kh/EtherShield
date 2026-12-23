// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

contract VulnerableAccessControl {
    address public treasury;

    constructor() {
        treasury = msg.sender;
    }

    function deposit() external payable {
        require(msg.value > 0, "Deposit required");
    }

    function setTreasury(address newTreasury) external {
        require(newTreasury != address(0), "Invalid treasury");
        treasury = newTreasury;
    }

    function withdrawAll() external {
        uint256 amount = address(this).balance;

        require(amount > 0, "Vault is empty");

        (bool success,) = payable(treasury).call{value: amount}("");
        require(success, "Transfer failed");
    }

    receive() external payable {}
}
