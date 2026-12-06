# Solidity Escrow

Solidity implementation of the Guarantee Protocol escrow for EVM networks.

<p align="center">
  <a href="https://github.com/guarantee-protocol/solidity-escrow">
    <img src="https://img.shields.io/badge/Source-Public-success?style=flat-square" alt="Public source" />
  </a>
  <img src="https://img.shields.io/badge/Solidity-0.8.28-blue?style=flat-square" alt="Solidity 0.8.28" />
  <img src="https://img.shields.io/badge/Framework-Foundry-orange?style=flat-square" alt="Foundry" />
</p>

> **Status: experimental MVP; unaudited. Do not use with funds you cannot afford to lose.**
> Policy v4 contracts are deployed on nine EVM mainnets. See the [deployment record](https://github.com/guarantee-protocol/guarantee-protocol/blob/main/docs/deployments.md); deployment is not an independent security audit or acceptance test.

## What it does

- Creates an agreement with a client, provider, amount, deadlines, review period, and terms hash.
- Requires provider acceptance before the client can fund the agreement.
- Locks a six-decimal ERC-20 token in the escrow contract.
- Lets the provider submit an evidence hash; the client may approve, or the provider may claim after the review period.
- Credits a refund if delivery is not submitted by the deadline.
- Supports cancellation only after both parties consent.
- Credits settlement amounts for separate withdrawals; it does not transfer funds directly to the parties during settlement.

Policy v4 charges 150 basis points, capped at 10 tokens, on every funded closure, including refunds and mutual cancellations. The fee is deducted from the recipient's allocation. The minimum principal is one token; there is no configured business maximum.

The contract has no administrator withdrawal, arbitration, dispute, or multi-milestone funding functionality. If delivery is submitted and the client does not act, the provider can claim after the review period. Read the contract and tests before interacting with it.

## Requirements

- [Foundry](https://book.getfoundry.sh/getting-started/installation)
- Git, to fetch the pinned OpenZeppelin dependency

## Build and test

From the repository root:

```sh
forge install OpenZeppelin/openzeppelin-contracts@v5.6.1
forge build
forge test -vv
```

The tests cover agreement creation, authorization, deadlines, fees, settlement paths, withdrawals, fuzzed cases, and solvency invariants. Passing tests are not a security audit or proof of correctness.

`MockUSDC` is a test token with a public faucet and has no monetary value. Do not use it as a production asset.

## Verification status

| Check | Status |
|---|---|
| Public Solidity source | Available |
| Protocol documentation | Available |
| Foundry test suite | 52 passed, 0 failed in the latest local run (2026-12-06) |
| Fuzz and invariant tests | Included and passed locally |
| CI workflow | Not configured |
| Public deployment | Nine mainnet contracts; addresses and transactions in the [deployment record](https://github.com/guarantee-protocol/guarantee-protocol/blob/main/docs/deployments.md) |
| On-chain source verification | Not confirmed |
| Independent security audit | Not performed |
| Formal verification | Not performed |

Run the test suite locally with `forge test --summary`. Passing tests do not guarantee the absence of vulnerabilities and are not a substitute for an independent security audit.

## Deployment scripts

- `script/Deploy.s.sol` deploys the test token and escrow only on the configured local and test chain IDs.
- `script/Faucet.s.sol` mints test tokens on local Anvil or Sepolia.
- `script/DeployProduction.s.sol` checks the chain ID and configured token against the addresses in `script/UsdcAddresses.sol` before deployment.

The presence of scripts alone does not prove deployment. The nine recorded policy v4 deployments have successful receipts and live code, but have not been independently audited or accepted as safe for real funds. Do not broadcast another deployment without independently reviewing the contract, configuration, token addresses, and risks. Use an encrypted Foundry account or hardware wallet; never put private keys or RPC credentials in source control.

## Project layout

- `src/` — escrow and test-token contracts
- `test/` — unit, fuzz, deployment, and invariant tests
- `script/` — test and production deployment scripts

## License

The Solidity source files declare `SPDX-License-Identifier: MIT`. A repository-wide license has not been added; confirm the intended license before redistributing this repository.
