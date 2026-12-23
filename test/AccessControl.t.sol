// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.38;

import {Test} from "forge-std/Test.sol";
import {IAccessControlVault, AccessControlAttacker} from "../src/attacks/AccessControlAttacker.sol";
import {VulnerableAccessControl} from "../src/vulnerable/VulnerableAccessControl.sol";
import {SecureAccessControl} from "../src/secure/SecureAccessControl.sol";

contract AccessControlTest is Test {
    address private victim = makeAddr("victim");
    address private manager = makeAddr("manager");
    address private operator = makeAddr("operator");
    address private replacementTreasury = makeAddr("replacementTreasury");

    function test_UnauthorizedUserCanChangeTreasuryAndWithdrawFromVulnerableVault() public {
        VulnerableAccessControl vault = new VulnerableAccessControl();

        AccessControlAttacker attacker = new AccessControlAttacker(IAccessControlVault(address(vault)));
        uint256 ownerBalanceBefore = address(this).balance;

        vm.deal(victim, 10 ether);

        vm.prank(victim);
        vault.deposit{value: 10 ether}();

        attacker.attack();

        assertEq(address(vault).balance, 0);
        assertEq(vault.treasury(), address(attacker));
        assertEq(address(attacker).balance, 10 ether);

        vm.expectRevert(bytes("Not authorized"));
        vm.prank(victim);
        attacker.withdrawFunds();

        attacker.withdrawFunds();

        assertEq(address(attacker).balance, 0);
        assertEq(address(this).balance - ownerBalanceBefore, 10 ether);
    }

    function test_UnauthorizedUserCannotChangeTreasuryOrWithdrawFromSecureVault() public {
        SecureAccessControl vault = new SecureAccessControl();

        AccessControlAttacker attacker = new AccessControlAttacker(IAccessControlVault(address(vault)));

        vm.deal(victim, 10 ether);

        vm.prank(victim);
        vault.deposit{value: 10 ether}();

        vm.expectRevert();
        attacker.attack();

        assertEq(address(vault).balance, 10 ether);
        assertEq(vault.treasury(), address(this));
        assertEq(address(attacker).balance, 0);

        vm.expectRevert();
        vm.prank(victim);
        vault.withdrawAll();
    }

    function test_TreasuryManagerCanChangeTreasuryButCannotWithdraw() public {
        SecureAccessControl vault = new SecureAccessControl();
        vault.grantRole(vault.TREASURY_MANAGER_ROLE(), manager);

        vm.prank(manager);
        vault.setTreasury(replacementTreasury);

        assertEq(vault.treasury(), replacementTreasury);

        vm.deal(victim, 10 ether);
        vm.prank(victim);
        vault.deposit{value: 10 ether}();

        vm.expectRevert();
        vm.prank(manager);
        vault.withdrawAll();

        assertEq(address(vault).balance, 10 ether);
    }

    function test_WithdrawerCanWithdrawButCannotChangeTreasury() public {
        SecureAccessControl vault = new SecureAccessControl();
        vault.grantRole(vault.WITHDRAWER_ROLE(), operator);

        vm.expectRevert();
        vm.prank(operator);
        vault.setTreasury(replacementTreasury);

        vm.deal(victim, 10 ether);
        vm.prank(victim);
        vault.deposit{value: 10 ether}();

        uint256 treasuryBalanceBefore = address(this).balance;
        vm.prank(operator);
        vault.withdrawAll();

        assertEq(vault.treasury(), address(this));
        assertEq(address(vault).balance, 0);
        assertEq(address(this).balance - treasuryBalanceBefore, 10 ether);
    }

    function test_OwnerCanWithdrawFromSecureVault() public {
        SecureAccessControl vault = new SecureAccessControl();

        vm.deal(victim, 10 ether);

        vm.prank(victim);
        vault.deposit{value: 10 ether}();

        uint256 ownerBalanceBefore = address(this).balance;

        vault.withdrawAll();

        uint256 ownerBalanceAfter = address(this).balance;

        assertEq(address(vault).balance, 0);
        assertEq(ownerBalanceAfter - ownerBalanceBefore, 10 ether);
    }

    receive() external payable {}
}
