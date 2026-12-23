// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.38;

import {Script} from "forge-std/Script.sol";
import {console2} from "forge-std/console2.sol";
import {IAccessControlVault, AccessControlAttacker} from "../src/attacks/AccessControlAttacker.sol";
import {DenialOfServiceAttacker} from "../src/attacks/DenialOfServiceAttacker.sol";
import {FrontRunningAttacker} from "../src/attacks/FrontRunningAttacker.sol";
import {IVault, ReentrancyAttacker} from "../src/attacks/ReentrancyAttacker.sol";
import {ISignatureWithdrawal, SignatureReplayAttacker} from "../src/attacks/SignatureReplayAttacker.sol";
import {ITxOriginVault, TxOriginAttacker} from "../src/attacks/TxOriginAttacker.sol";
import {SecureAccessControl} from "../src/secure/SecureAccessControl.sol";
import {SecureCommitRevealBounty} from "../src/secure/SecureCommitRevealBounty.sol";
import {SecurePullPayout} from "../src/secure/SecurePullPayout.sol";
import {SecureSignatureReplay} from "../src/secure/SecureSignatureReplay.sol";
import {SecureTxOrigin} from "../src/secure/SecureTxOrigin.sol";
import {SecureVault} from "../src/secure/SecureVault.sol";
import {VulnerableAccessControl} from "../src/vulnerable/VulnerableAccessControl.sol";
import {VulnerableBatchPayout} from "../src/vulnerable/VulnerableBatchPayout.sol";
import {VulnerableFrontRunningBounty} from "../src/vulnerable/VulnerableFrontRunningBounty.sol";
import {VulnerableSignatureReplay} from "../src/vulnerable/VulnerableSignatureReplay.sol";
import {VulnerableTxOrigin} from "../src/vulnerable/VulnerableTxOrigin.sol";
import {VulnerableVault} from "../src/vulnerable/VulnerableVault.sol";

contract DeployLab is Script {
    function run() external {
        require(block.chainid == 31337, "Deploy only to local Anvil");

        vm.startBroadcast();
        _deployReentrancy();
        _deployAccessControl();
        _deployTxOrigin();
        _deploySignatureReplay();
        _deployFrontRunning();
        _deployDenialOfService();
        vm.stopBroadcast();
    }

    function _deployReentrancy() private {
        VulnerableVault vulnerable = new VulnerableVault();
        SecureVault secure = new SecureVault();
        ReentrancyAttacker vulnerableAttacker = new ReentrancyAttacker(IVault(address(vulnerable)));
        ReentrancyAttacker secureAttacker = new ReentrancyAttacker(IVault(address(secure)));

        console2.log("VULNERABLE_REENTRANCY", address(vulnerable));
        console2.log("SECURE_REENTRANCY", address(secure));
        console2.log("REENTRANCY_ATTACKER_VULNERABLE", address(vulnerableAttacker));
        console2.log("REENTRANCY_ATTACKER_SECURE", address(secureAttacker));
    }

    function _deployAccessControl() private {
        VulnerableAccessControl vulnerable = new VulnerableAccessControl();
        SecureAccessControl secure = new SecureAccessControl();
        AccessControlAttacker vulnerableAttacker = new AccessControlAttacker(IAccessControlVault(address(vulnerable)));
        AccessControlAttacker secureAttacker = new AccessControlAttacker(IAccessControlVault(address(secure)));

        console2.log("VULNERABLE_ACCESS_CONTROL", address(vulnerable));
        console2.log("SECURE_ACCESS_CONTROL", address(secure));
        console2.log("ACCESS_CONTROL_ATTACKER_VULNERABLE", address(vulnerableAttacker));
        console2.log("ACCESS_CONTROL_ATTACKER_SECURE", address(secureAttacker));
    }

    function _deployTxOrigin() private {
        VulnerableTxOrigin vulnerable = new VulnerableTxOrigin();
        SecureTxOrigin secure = new SecureTxOrigin();
        TxOriginAttacker vulnerableAttacker = new TxOriginAttacker(ITxOriginVault(address(vulnerable)));
        TxOriginAttacker secureAttacker = new TxOriginAttacker(ITxOriginVault(address(secure)));

        console2.log("VULNERABLE_TX_ORIGIN", address(vulnerable));
        console2.log("SECURE_TX_ORIGIN", address(secure));
        console2.log("TX_ORIGIN_ATTACKER_VULNERABLE", address(vulnerableAttacker));
        console2.log("TX_ORIGIN_ATTACKER_SECURE", address(secureAttacker));
    }

    function _deploySignatureReplay() private {
        VulnerableSignatureReplay vulnerable = new VulnerableSignatureReplay();
        SecureSignatureReplay secure = new SecureSignatureReplay();
        SignatureReplayAttacker vulnerableAttacker =
            new SignatureReplayAttacker(ISignatureWithdrawal(address(vulnerable)));
        SignatureReplayAttacker secureAttacker = new SignatureReplayAttacker(ISignatureWithdrawal(address(secure)));

        console2.log("VULNERABLE_SIGNATURE_REPLAY", address(vulnerable));
        console2.log("SECURE_SIGNATURE_REPLAY", address(secure));
        console2.log("SIGNATURE_ATTACKER_VULNERABLE", address(vulnerableAttacker));
        console2.log("SIGNATURE_ATTACKER_SECURE", address(secureAttacker));
    }

    function _deployFrontRunning() private {
        bytes32 solution = keccak256("EtherShield local demo solution");
        bytes32 solutionHash = keccak256(abi.encode(solution));
        VulnerableFrontRunningBounty vulnerable = new VulnerableFrontRunningBounty(solutionHash);
        SecureCommitRevealBounty secure = new SecureCommitRevealBounty(solutionHash, uint64(block.number + 500));
        FrontRunningAttacker attacker = new FrontRunningAttacker();

        console2.log("VULNERABLE_FRONT_RUNNING", address(vulnerable));
        console2.log("SECURE_COMMIT_REVEAL", address(secure));
        console2.log("FRONT_RUNNING_ATTACKER", address(attacker));
        console2.log("DEMO_SOLUTION");
        console2.logBytes32(solution);
    }

    function _deployDenialOfService() private {
        VulnerableBatchPayout vulnerable = new VulnerableBatchPayout();
        SecurePullPayout secure = new SecurePullPayout();
        DenialOfServiceAttacker attacker = new DenialOfServiceAttacker();

        console2.log("VULNERABLE_BATCH_PAYOUT", address(vulnerable));
        console2.log("SECURE_PULL_PAYOUT", address(secure));
        console2.log("DOS_ATTACKER", address(attacker));
    }
}
