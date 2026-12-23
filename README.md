# EtherShield

EtherShield is a Foundry-based Ethereum smart-contract security lab. Each
lesson pairs an intentionally vulnerable contract with a mitigation and tests
that demonstrate the exploit and verify the secure behavior.

> **Warning:** Contracts under `src/vulnerable/` are deliberately insecure
> teaching examples. Do not deploy them or reuse them in production.

## Project layout

```text
src/
  attacks/       Helper contracts that exercise attack call paths
  secure/        Mitigated contract examples
  vulnerable/    Intentionally vulnerable contract examples
test/            Foundry tests for exploits and expected secure behavior
script/          Foundry scripts
```

## Lessons

| Vulnerability | Demonstration | Mitigation |
| --- | --- | --- |
| Reentrancy | The attacker reenters a withdrawal before the vulnerable vault updates its balance. | Update state before making an external call (checks-effects-interactions). |
| Access control | An unauthorized caller changes the vault treasury and redirects its funds. | Protect critical settings and separate treasury-manager and withdrawal roles with OpenZeppelin `AccessControl`. |
| `tx.origin` authentication | An owner is induced to call an attacker contract, which then withdraws funds because the vault trusts `tx.origin`. | Authorize using `msg.sender`, so the vault sees and rejects the attacker contract. |
| Signature replay | A valid signed withdrawal is submitted more than once or after its intended lifetime. | Use OpenZeppelin EIP-712/ECDSA helpers, include a nonce and signed deadline, and reject expired signatures. |
| Front-running / MEV | An attacker copies a public bounty claim and gets it included before the original claimant. | Hide the solution in a commit and bind the later reveal to the committer. |
| Denial of Service | A recipient that rejects ETH causes an all-or-nothing batch payout to revert. | Credit recipients individually and let them withdraw (pull payments). |

The corresponding test files are `test/Reentrancy.t.sol`,
`test/AccessControl.t.sol`, `test/TxOrigin.t.sol`, and
`test/SignatureReplay.t.sol`, `test/FrontRunning.t.sol`, and
`test/DenialOfService.t.sol`. The front-running test manually orders a copied
claim before the victim's transaction; it demonstrates transaction-order
effects, not a real mempool or MEV relay. The attacker contracts in
`src/attacks/` are helpers called by these local tests; they do not send
transactions to a live network.

## Run the project

Run these commands from the repository root:

```bash
# Check Solidity formatting
forge fmt --check

# Compile contracts and report bytecode sizes
forge build --sizes

# Run every test
forge test -vvv

# Run stateful accounting invariants
forge test --match-path 'test/invariant/*.t.sol' -vvv
```

With Slither installed, run the source-level static analysis from the repository
root:

```bash
slither . --compile-force-framework foundry --filter-paths 'lib/'
```

The scan intentionally includes insecure lesson contracts, so its findings must
be interpreted alongside the vulnerable/secure comparisons and tests.

To run just one lesson, pass its test file to Forge, for example:

```bash
forge test --match-path test/TxOrigin.t.sol -vvv
```

Replace the path with any lesson test file, for example
`test/FrontRunning.t.sol` or `test/DenialOfService.t.sol`.

## Local Anvil demonstration

The Foundry tests use an isolated in-memory EVM. For a persistent local-chain
demonstration, open two terminals and use only the disposable accounts printed
by Anvil:

```bash
# Terminal 1: start a local chain
anvil --chain-id 31337

# Terminal 2: set these from Anvil's printed account list
export ANVIL_RPC_URL=http://127.0.0.1:8545
export ANVIL_OWNER_PRIVATE_KEY=<Anvil account 0 private key>
export ANVIL_VICTIM_PRIVATE_KEY=<Anvil account 1 private key>

# Deploy all vulnerable/secure pairs and attack helpers
forge script script/DeployLab.s.sol:DeployLab \
  --rpc-url "$ANVIL_RPC_URL" \
  --broadcast \
  --private-key "$ANVIL_OWNER_PRIVATE_KEY"
```

The script prints each deployed address. For example, to demonstrate the
`tx.origin` exploit, assign the printed vulnerable vault and attacker addresses
to `VULNERABLE_TX_ORIGIN` and `TX_ORIGIN_ATTACKER_VULNERABLE`; assign the
corresponding secure addresses to `SECURE_TX_ORIGIN` and
`TX_ORIGIN_ATTACKER_SECURE`. Then run:

```bash
cast send "$VULNERABLE_TX_ORIGIN" "deposit()" \
  --value 10ether --rpc-url "$ANVIL_RPC_URL" \
  --private-key "$ANVIL_VICTIM_PRIVATE_KEY"
cast send "$TX_ORIGIN_ATTACKER_VULNERABLE" "attack()" \
  --rpc-url "$ANVIL_RPC_URL" --private-key "$ANVIL_OWNER_PRIVATE_KEY"
cast balance "$TX_ORIGIN_ATTACKER_VULNERABLE" --rpc-url "$ANVIL_RPC_URL"
cast send "$TX_ORIGIN_ATTACKER_VULNERABLE" "withdrawFunds()" \
  --rpc-url "$ANVIL_RPC_URL" --private-key "$ANVIL_OWNER_PRIVATE_KEY"
```

Repeat using the secure vault and its matching attacker helper. The call is
expected to revert because the secure vault authorizes `msg.sender`, which is
the attacker contract; its deposited balance remains in the vault. The deploy
script refuses to run unless the chain ID is `31337`. Never use a real private
key, funds, or a public RPC endpoint for this lab. Attack helpers let only
their deployer recover ETH after a demo.

Foundry creates local build output in `out/` and `cache/`; these directories
are ignored by Git.
