# EtherShield
Ethereum Smart Contract Security &amp; Exploitation Lab

## Signature Replay

The vulnerable vault accepts an owner-signed withdrawal but does not mark the
signature as used, so anyone who obtains it can submit it repeatedly. The
secure vault includes a sequential nonce in the signed EIP-712 message and
increments it before transferring funds, making each signature valid only
once. Both versions bind signatures to the chain and vault address.
