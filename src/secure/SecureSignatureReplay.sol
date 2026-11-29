// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

contract SecureSignatureReplay {
    bytes32 private constant DOMAIN_TYPEHASH =
        keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)");
    bytes32 private constant WITHDRAW_TYPEHASH = keccak256("Withdraw(address recipient,uint256 amount,uint256 nonce)");
    bytes32 private constant NAME_HASH = keccak256("EtherShield Signature Vault");
    bytes32 private constant VERSION_HASH = keccak256("1");
    uint256 private constant SECP256K1_HALF_ORDER = 0x7fffffffffffffffffffffffffffffff5d576e7357a4501ddfe92f46681b20a0;

    address public owner;
    uint256 public nonce;

    constructor() {
        owner = msg.sender;
    }

    function deposit() external payable {
        require(msg.value > 0, "Deposit required");
    }

    function getDigest(address recipient, uint256 amount) public view returns (bytes32) {
        bytes32 domainSeparator =
            keccak256(abi.encode(DOMAIN_TYPEHASH, NAME_HASH, VERSION_HASH, block.chainid, address(this)));
        bytes32 structHash = keccak256(abi.encode(WITHDRAW_TYPEHASH, recipient, amount, nonce));

        return keccak256(abi.encodePacked("\x19\x01", domainSeparator, structHash));
    }

    function withdrawWithSignature(address payable recipient, uint256 amount, uint8 v, bytes32 r, bytes32 s) external {
        require(recipient != address(0), "Invalid recipient");
        require(amount > 0, "Invalid amount");
        require(_recoverSigner(getDigest(recipient, amount), v, r, s) == owner, "Invalid signature");
        require(address(this).balance >= amount, "Insufficient balance");

        nonce++;
        (bool success,) = recipient.call{value: amount}("");
        require(success, "Transfer failed");
    }

    function _recoverSigner(bytes32 digest, uint8 v, bytes32 r, bytes32 s) private pure returns (address) {
        require(v == 27 || v == 28, "Invalid signature");
        require(uint256(s) <= SECP256K1_HALF_ORDER, "Invalid signature");

        return ecrecover(digest, v, r, s);
    }

    receive() external payable {}
}
