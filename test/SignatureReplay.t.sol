// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Test} from "forge-std/Test.sol";
import {ISignatureWithdrawal, SignatureReplayAttacker} from "../src/attacks/SignatureReplayAttacker.sol";
import {SecureSignatureReplay} from "../src/secure/SecureSignatureReplay.sol";
import {VulnerableSignatureReplay} from "../src/vulnerable/VulnerableSignatureReplay.sol";

interface ISignatureDeposit {
    function deposit() external payable;
}

contract SignatureReplayTest is Test {
    uint256 private constant OWNER_PRIVATE_KEY = 0xA11CE;
    uint256 private constant WITHDRAW_AMOUNT = 5 ether;

    address private owner = vm.addr(OWNER_PRIVATE_KEY);
    address private victim = makeAddr("victim");
    address payable private recipient = payable(makeAddr("recipient"));

    function test_SignatureCanBeReplayedOnVulnerableVault() public {
        vm.prank(owner);
        VulnerableSignatureReplay vault = new VulnerableSignatureReplay();
        SignatureReplayAttacker attacker = new SignatureReplayAttacker(ISignatureWithdrawal(address(vault)));

        _deposit(address(vault), WITHDRAW_AMOUNT);
        (uint8 v, bytes32 r, bytes32 s) = _sign(vault.getDigest(recipient, WITHDRAW_AMOUNT));

        attacker.replay(recipient, WITHDRAW_AMOUNT, v, r, s);
        _deposit(address(vault), WITHDRAW_AMOUNT);
        attacker.replay(recipient, WITHDRAW_AMOUNT, v, r, s);

        assertEq(recipient.balance, 2 * WITHDRAW_AMOUNT);
        assertEq(address(vault).balance, 0);
    }

    function test_SecureVaultRejectsReplayedSignature() public {
        vm.prank(owner);
        SecureSignatureReplay vault = new SecureSignatureReplay();
        SignatureReplayAttacker attacker = new SignatureReplayAttacker(ISignatureWithdrawal(address(vault)));

        _deposit(address(vault), WITHDRAW_AMOUNT);
        (uint8 v, bytes32 r, bytes32 s) = _sign(vault.getDigest(recipient, WITHDRAW_AMOUNT));

        attacker.replay(recipient, WITHDRAW_AMOUNT, v, r, s);
        _deposit(address(vault), WITHDRAW_AMOUNT);

        vm.expectRevert(bytes("Invalid signature"));
        attacker.replay(recipient, WITHDRAW_AMOUNT, v, r, s);

        assertEq(vault.nonce(), 1);
        assertEq(recipient.balance, WITHDRAW_AMOUNT);
        assertEq(address(vault).balance, WITHDRAW_AMOUNT);
    }

    function test_SecureVaultAcceptsSignatureForNextNonce() public {
        vm.prank(owner);
        SecureSignatureReplay vault = new SecureSignatureReplay();

        _deposit(address(vault), 2 * WITHDRAW_AMOUNT);
        (uint8 firstV, bytes32 firstR, bytes32 firstS) = _sign(vault.getDigest(recipient, WITHDRAW_AMOUNT));
        vault.withdrawWithSignature(recipient, WITHDRAW_AMOUNT, firstV, firstR, firstS);

        (uint8 nextV, bytes32 nextR, bytes32 nextS) = _sign(vault.getDigest(recipient, WITHDRAW_AMOUNT));
        vault.withdrawWithSignature(recipient, WITHDRAW_AMOUNT, nextV, nextR, nextS);

        assertEq(vault.nonce(), 2);
        assertEq(recipient.balance, 2 * WITHDRAW_AMOUNT);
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
