// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.38;

import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import {EIP712} from "@openzeppelin/contracts/utils/cryptography/EIP712.sol";

contract SecureSignatureReplay is EIP712 {
    bytes32 private constant WITHDRAW_TYPEHASH =
        keccak256("Withdraw(address recipient,uint256 amount,uint256 nonce,uint256 deadline)");

    address public immutable owner;
    uint256 public nonce;

    constructor() EIP712("EtherShield Signature Vault", "1") {
        owner = msg.sender;
    }

    function deposit() external payable {
        require(msg.value > 0, "Deposit required");
    }

    function getDigest(address recipient, uint256 amount, uint256 deadline) public view returns (bytes32) {
        bytes32 structHash = keccak256(abi.encode(WITHDRAW_TYPEHASH, recipient, amount, nonce, deadline));

        return _hashTypedDataV4(structHash);
    }

    function withdrawWithSignature(
        address payable recipient,
        uint256 amount,
        uint256 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external {
        require(recipient != address(0), "Invalid recipient");
        require(amount > 0, "Invalid amount");
        require(block.timestamp <= deadline, "Signature expired");
        require(ECDSA.recover(getDigest(recipient, amount, deadline), v, r, s) == owner, "Invalid signature");
        require(address(this).balance >= amount, "Insufficient balance");

        nonce++;
        (bool success,) = recipient.call{value: amount}("");
        require(success, "Transfer failed");
    }

    receive() external payable {}
}
