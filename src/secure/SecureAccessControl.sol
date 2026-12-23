// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.38;

import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";

contract SecureAccessControl is AccessControl {
    bytes32 public constant TREASURY_MANAGER_ROLE = keccak256("TREASURY_MANAGER_ROLE");
    bytes32 public constant WITHDRAWER_ROLE = keccak256("WITHDRAWER_ROLE");
    address public treasury;

    constructor() {
        address admin = msg.sender;
        require(admin != address(0), "Invalid admin");
        treasury = admin;

        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(TREASURY_MANAGER_ROLE, admin);
        _grantRole(WITHDRAWER_ROLE, admin);
    }

    function deposit() external payable {
        require(msg.value > 0, "Deposit required");
    }

    function setTreasury(address newTreasury) external onlyRole(TREASURY_MANAGER_ROLE) {
        require(newTreasury != address(0), "Invalid treasury");
        treasury = newTreasury;
    }

    function withdrawAll() external onlyRole(WITHDRAWER_ROLE) {
        uint256 amount = address(this).balance;

        require(amount > 0, "Vault is empty");

        (bool success,) = payable(treasury).call{value: amount}("");
        require(success, "Transfer failed");
    }

    receive() external payable {}
}
