// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.38;

import {Test} from "forge-std/Test.sol";
import {ISignatureWithdrawal, SignatureReplayAttacker} from "../src/attacks/SignatureReplayAttacker.sol";
import {SecureSignatureReplay} from "../src/secure/SecureSignatureReplay.sol";
import {VulnerableSignatureReplay} from "../src/vulnerable/VulnerableSignatureReplay.sol";

interface ISignatureDeposit {
    function deposit() external payable;
}

contract SignatureReplayTest is Test {
    uint256 private constant OWNER_PRIVATE_KEY = 0xA11CE;
    uint256 private constant OTHER_PRIVATE_KEY = 0xBAD;
    uint256 private constant WITHDRAW_AMOUNT = 5 ether;
    uint256 private constant SIGNATURE_VALID_FOR = 1 days;

    address private owner = vm.addr(OWNER_PRIVATE_KEY);
    address private victim = makeAddr("victim");
    address payable private recipient = payable(makeAddr("recipient"));

    function test_SignatureCanBeReplayedOnVulnerableVault() public {
        vm.prank(owner);
        VulnerableSignatureReplay vault = new VulnerableSignatureReplay();
        SignatureReplayAttacker attacker = new SignatureReplayAttacker(ISignatureWithdrawal(address(vault)));

        _deposit(address(vault), WITHDRAW_AMOUNT);
        (uint8 v, bytes32 r, bytes32 s) = _sign(vault.getDigest(recipient, WITHDRAW_AMOUNT));

        attacker.replay(recipient, WITHDRAW_AMOUNT, 0, v, r, s);
        _deposit(address(vault), WITHDRAW_AMOUNT);
        attacker.replay(recipient, WITHDRAW_AMOUNT, 0, v, r, s);

        assertEq(recipient.balance, 2 * WITHDRAW_AMOUNT);
        assertEq(address(vault).balance, 0);
    }

    function test_SecureVaultRejectsReplayedSignature() public {
        vm.prank(owner);
        SecureSignatureReplay vault = new SecureSignatureReplay();
        SignatureReplayAttacker attacker = new SignatureReplayAttacker(ISignatureWithdrawal(address(vault)));

        _deposit(address(vault), WITHDRAW_AMOUNT);
        uint256 deadline = block.timestamp + SIGNATURE_VALID_FOR;
        (uint8 v, bytes32 r, bytes32 s) = _sign(vault.getDigest(recipient, WITHDRAW_AMOUNT, deadline));

        attacker.replay(recipient, WITHDRAW_AMOUNT, deadline, v, r, s);
        _deposit(address(vault), WITHDRAW_AMOUNT);

        vm.expectRevert(bytes("Invalid signature"));
        attacker.replay(recipient, WITHDRAW_AMOUNT, deadline, v, r, s);

        assertEq(vault.nonce(), 1);
        assertEq(recipient.balance, WITHDRAW_AMOUNT);
        assertEq(address(vault).balance, WITHDRAW_AMOUNT);
    }

    function test_SecureVaultAcceptsSignatureForNextNonce() public {
        vm.prank(owner);
        SecureSignatureReplay vault = new SecureSignatureReplay();

        _deposit(address(vault), 2 * WITHDRAW_AMOUNT);
        uint256 deadline = block.timestamp + SIGNATURE_VALID_FOR;
        (uint8 firstV, bytes32 firstR, bytes32 firstS) = _sign(vault.getDigest(recipient, WITHDRAW_AMOUNT, deadline));
        vault.withdrawWithSignature(recipient, WITHDRAW_AMOUNT, deadline, firstV, firstR, firstS);

        (uint8 nextV, bytes32 nextR, bytes32 nextS) = _sign(vault.getDigest(recipient, WITHDRAW_AMOUNT, deadline));
        vault.withdrawWithSignature(recipient, WITHDRAW_AMOUNT, deadline, nextV, nextR, nextS);

        assertEq(vault.nonce(), 2);
        assertEq(recipient.balance, 2 * WITHDRAW_AMOUNT);
        assertEq(address(vault).balance, 0);
    }

    function test_SecureVaultRejectsExpiredSignature() public {
        vm.prank(owner);
        SecureSignatureReplay vault = new SecureSignatureReplay();

        _deposit(address(vault), WITHDRAW_AMOUNT);
        uint256 deadline = vm.getBlockTimestamp() + 1;
        (uint8 v, bytes32 r, bytes32 s) = _sign(vault.getDigest(recipient, WITHDRAW_AMOUNT, deadline));

        vm.warp(deadline + 1);
        vm.expectRevert(bytes("Signature expired"));
        vault.withdrawWithSignature(recipient, WITHDRAW_AMOUNT, deadline, v, r, s);

        assertEq(vault.nonce(), 0);
        assertEq(recipient.balance, 0);
        assertEq(address(vault).balance, WITHDRAW_AMOUNT);
    }

    function test_SecureVaultRejectsExtendedDeadline() public {
        vm.prank(owner);
        SecureSignatureReplay vault = new SecureSignatureReplay();

        _deposit(address(vault), WITHDRAW_AMOUNT);
        uint256 signedDeadline = block.timestamp + SIGNATURE_VALID_FOR;
        (uint8 v, bytes32 r, bytes32 s) = _sign(vault.getDigest(recipient, WITHDRAW_AMOUNT, signedDeadline));

        vm.expectRevert(bytes("Invalid signature"));
        vault.withdrawWithSignature(recipient, WITHDRAW_AMOUNT, signedDeadline + SIGNATURE_VALID_FOR, v, r, s);

        assertEq(vault.nonce(), 0);
        assertEq(recipient.balance, 0);
        assertEq(address(vault).balance, WITHDRAW_AMOUNT);
    }

    function test_SecureVaultRejectsSignatureFromWrongSigner() public {
        vm.prank(owner);
        SecureSignatureReplay vault = new SecureSignatureReplay();

        _deposit(address(vault), WITHDRAW_AMOUNT);
        uint256 deadline = block.timestamp + SIGNATURE_VALID_FOR;
        (uint8 v, bytes32 r, bytes32 s) =
            vm.sign(OTHER_PRIVATE_KEY, vault.getDigest(recipient, WITHDRAW_AMOUNT, deadline));

        vm.expectRevert(bytes("Invalid signature"));
        vault.withdrawWithSignature(recipient, WITHDRAW_AMOUNT, deadline, v, r, s);

        assertEq(vault.nonce(), 0);
        assertEq(recipient.balance, 0);
        assertEq(address(vault).balance, WITHDRAW_AMOUNT);
    }

    function test_SecureVaultRejectsAlteredRecipient() public {
        vm.prank(owner);
        SecureSignatureReplay vault = new SecureSignatureReplay();

        _deposit(address(vault), WITHDRAW_AMOUNT);
        uint256 deadline = block.timestamp + SIGNATURE_VALID_FOR;
        (uint8 v, bytes32 r, bytes32 s) = _sign(vault.getDigest(recipient, WITHDRAW_AMOUNT, deadline));
        address payable otherRecipient = payable(makeAddr("otherRecipient"));

        vm.expectRevert(bytes("Invalid signature"));
        vault.withdrawWithSignature(otherRecipient, WITHDRAW_AMOUNT, deadline, v, r, s);

        assertEq(vault.nonce(), 0);
        assertEq(recipient.balance, 0);
        assertEq(otherRecipient.balance, 0);
        assertEq(address(vault).balance, WITHDRAW_AMOUNT);
    }

    function test_SecureVaultRejectsAlteredAmount() public {
        vm.prank(owner);
        SecureSignatureReplay vault = new SecureSignatureReplay();

        _deposit(address(vault), WITHDRAW_AMOUNT);
        uint256 deadline = block.timestamp + SIGNATURE_VALID_FOR;
        (uint8 v, bytes32 r, bytes32 s) = _sign(vault.getDigest(recipient, WITHDRAW_AMOUNT, deadline));

        vm.expectRevert(bytes("Invalid signature"));
        vault.withdrawWithSignature(recipient, WITHDRAW_AMOUNT - 1, deadline, v, r, s);

        assertEq(vault.nonce(), 0);
        assertEq(recipient.balance, 0);
        assertEq(address(vault).balance, WITHDRAW_AMOUNT);
    }

    function testFuzz_SecureVaultAcceptsValidBoundedWithdrawal(uint96 rawAmount, uint32 rawDuration) public {
        uint256 amount = bound(uint256(rawAmount), 1, 20 ether);
        uint256 duration = bound(uint256(rawDuration), 1, 30 days);

        vm.prank(owner);
        SecureSignatureReplay vault = new SecureSignatureReplay();
        _deposit(address(vault), amount);

        uint256 deadline = block.timestamp + duration;
        (uint8 v, bytes32 r, bytes32 s) = _sign(vault.getDigest(recipient, amount, deadline));
        vault.withdrawWithSignature(recipient, amount, deadline, v, r, s);

        assertEq(vault.nonce(), 1);
        assertEq(recipient.balance, amount);
        assertEq(address(vault).balance, 0);
    }

    function _sign(bytes32 digest) private pure returns (uint8 v, bytes32 r, bytes32 s) {
        return vm.sign(OWNER_PRIVATE_KEY, digest);
    }

    function _deposit(address vaultAddress, uint256 amount) private {
        vm.deal(victim, amount);
        vm.prank(victim);
        ISignatureDeposit(vaultAddress).deposit{value: amount}();
    }
}
