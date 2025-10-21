# RealYield

Tokenized exposure to inflation-adjusted securities and real yield instruments through algorithmic price feeds on the Stacks blockchain.

## Overview

RealYield is a Clarity smart contract that enables users to gain exposure to inflation-adjusted securities and real yield instruments. The protocol features algorithmic price feeds, automatic yield distribution, and inflation-adjusted pricing mechanisms to provide real returns to token holders.

## Features

- **SIP-010 Compliant Token**: Fully compatible with the Stacks fungible token standard
- **Inflation-Adjusted Pricing**: Automatic price adjustments based on configurable inflation rates
- **Algorithmic Yield Distribution**: Automated yield calculation and distribution based on token holdings and time locked
- **Oracle-Based Price Feeds**: Secure price feed updates from authorized oracle operators
- **Multi-Instrument Support**: Ability to add and manage multiple yield instruments with different risk profiles
- **Position Tracking**: Detailed tracking of user positions including entry price, entry block, and accumulated yield
- **Protocol Pause Mechanism**: Emergency pause functionality for protocol security
- **Yield Claiming**: Users can claim accumulated yield as additional tokens
- **Minimum Deposit Protection**: Enforced minimum deposit amount to prevent dust attacks
- **Price Staleness Detection**: Automatic validation of price feed freshness

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 2.0
- **Token Standard**: SIP-010 (Fungible Token)
- **Token Symbol**: RYT
- **Token Name**: RealYield Token
- **Decimals**: 6
- **Clarity Version**: 2
- **Epoch**: 2.5

### Key Parameters

- **Minimum Deposit**: 100 tokens (100000000 with 6 decimals)
- **Price Staleness Threshold**: 6 blocks (~1 hour)
- **Default Base Inflation Rate**: 2% (200 basis points)
- **Default Yield Rate**: 5% annual (500 basis points)
- **Yield Calculation**: Based on ~52,560 blocks per year

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (v14 or higher)
- A Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd RealYield
```

2. Navigate to the contract directory:
```bash
cd RealYield_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Initialize the Contract

After deployment, the contract owner must initialize the protocol with an oracle address:

```clarity
(contract-call? .RealYield initialize 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Mint (Deposit) Tokens

Users can deposit STX to mint RealYield tokens:

```clarity
(contract-call? .RealYield mint u100000000) ;; Mint 100 RYT tokens
```

### Burn (Withdraw) Tokens

Users can burn their RealYield tokens to withdraw:

```clarity
(contract-call? .RealYield burn u50000000) ;; Burn 50 RYT tokens
```

### Claim Accumulated Yield

Users can claim their accumulated yield:

```clarity
(contract-call? .RealYield claim-yield)
```

### Check User Position

View a user's position details:

```clarity
(contract-call? .RealYield get-user-position 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Check Token Balance

```clarity
(contract-call? .RealYield get-balance 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Calculate Pending Yield

Check pending yield before claiming:

```clarity
(contract-call? .RealYield calculate-pending-yield 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

**initialize**
```clarity
(initialize (oracle principal))
```
Initializes the contract with an oracle address. Can only be called by the contract owner.

**authorize-oracle**
```clarity
(authorize-oracle (oracle principal))
```
Authorizes a new oracle operator. Owner only.

**revoke-oracle**
```clarity
(revoke-oracle (oracle principal))
```
Revokes oracle authorization. Owner only.

**update-inflation-rate**
```clarity
(update-inflation-rate (new-rate uint))
```
Updates the base inflation rate in basis points. Owner only.

**update-yield-rate**
```clarity
(update-yield-rate (new-rate uint))
```
Updates the annual yield rate in basis points. Owner only.

**pause-protocol**
```clarity
(pause-protocol)
```
Pauses all protocol operations. Owner only.

**unpause-protocol**
```clarity
(unpause-protocol)
```
Resumes protocol operations. Owner only.

**add-yield-instrument**
```clarity
(add-yield-instrument (instrument-id (string-ascii 32)) (name (string-ascii 64)) (base-yield uint) (risk-factor uint))
```
Adds a new yield instrument to the protocol. Owner only.

#### User Functions

**mint**
```clarity
(mint (amount uint))
```
Mints RealYield tokens by depositing. Updates user position and TVL.
- Requires: amount >= minimum deposit amount
- Requires: protocol not paused

**burn**
```clarity
(burn (amount uint))
```
Burns RealYield tokens to withdraw. Automatically distributes pending yield.
- Requires: sufficient token balance
- Requires: protocol not paused

**claim-yield**
```clarity
(claim-yield)
```
Claims accumulated yield and mints new tokens to the caller.
- Requires: positive accumulated yield
- Requires: protocol not paused

#### Oracle Functions

**update-price-feed**
```clarity
(update-price-feed (asset-id (string-ascii 32)) (new-price uint))
```
Updates the price feed for a specific asset. Only authorized oracles can call this.
- Automatically calculates inflation-adjusted price

### Read-Only Functions

**get-user-position**
```clarity
(get-user-position (user principal))
```
Returns the complete position data for a user including token balance, entry price, entry block, and accumulated yield.

**get-current-price**
```clarity
(get-current-price (asset-id (string-ascii 32)))
```
Returns the current price for an asset. Validates price freshness.

**get-inflation-adjusted-price**
```clarity
(get-inflation-adjusted-price (asset-id (string-ascii 32)))
```
Returns the inflation-adjusted price for an asset.

**get-total-value-locked**
```clarity
(get-total-value-locked)
```
Returns the total value locked in the protocol.

**get-balance**
```clarity
(get-balance (user principal))
```
Returns the token balance for a user.

**get-current-yield-rate**
```clarity
(get-current-yield-rate)
```
Returns the current annual yield rate in basis points.

**get-inflation-rate**
```clarity
(get-inflation-rate)
```
Returns the current inflation rate in basis points.

**is-authorized-oracle**
```clarity
(is-authorized-oracle (oracle principal))
```
Checks if an address is an authorized oracle.

**get-yield-instrument**
```clarity
(get-yield-instrument (instrument-id (string-ascii 32)))
```
Returns details about a specific yield instrument.

**calculate-pending-yield**
```clarity
(calculate-pending-yield (user principal))
```
Calculates the pending yield for a user based on their position and time elapsed.

**is-protocol-paused**
```clarity
(is-protocol-paused)
```
Returns whether the protocol is currently paused.

#### SIP-010 Functions

**get-name** - Returns "RealYield Token"

**get-symbol** - Returns "RYT"

**get-decimals** - Returns 6

**get-total-supply** - Returns the total token supply

**get-token-uri** - Returns the token metadata URI

## Deployment Guide

### Local Development (Devnet)

1. Start the local Clarinet environment:
```bash
clarinet integrate
```

2. Deploy the contract in the Clarinet console:
```clarity
::deploy_contract RealYield
```

3. Initialize the contract:
```clarity
(contract-call? .RealYield initialize tx-sender)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Initialize the contract with your oracle address:
```bash
clarinet run --testnet initialize.tx
```

### Mainnet Deployment

1. Audit the contract thoroughly
2. Configure mainnet settings in `settings/Mainnet.toml`
3. Deploy using Clarinet:
```bash
clarinet deploy --mainnet
```

4. Initialize with production oracle:
```bash
clarinet run --mainnet initialize.tx
```

5. Configure production parameters:
   - Set appropriate inflation rate
   - Set yield rate based on underlying instruments
   - Authorize production oracle addresses
   - Add yield instruments

## Security Notes

### Access Control

- **Owner-Only Functions**: Critical administrative functions (initialize, pause, rate updates) are restricted to the contract owner
- **Oracle Authorization**: Only authorized oracles can update price feeds
- **No Unauthorized Minting**: Token minting only occurs through controlled deposit and yield distribution mechanisms

### Safety Mechanisms

1. **Protocol Pause**: Emergency pause mechanism to halt operations if issues are detected
2. **Minimum Deposit**: Prevents dust attacks and ensures meaningful positions
3. **Price Staleness Check**: Validates that price feeds are recent before use
4. **Balance Validation**: Ensures users cannot withdraw more than their balance
5. **Overflow Protection**: Clarity's built-in overflow protection prevents arithmetic errors

### Known Limitations

1. **Price Oracle Dependency**: Protocol relies on authorized oracles for accurate pricing
2. **Block-Based Yield Calculation**: Yield is calculated based on blocks, which may have variable timing
3. **No Partial Yield Claims**: Users must claim all accumulated yield at once
4. **Centralized Pause Control**: Only the owner can pause/unpause the protocol

### Best Practices

- Regularly monitor oracle price feed updates
- Ensure oracle addresses are secure and properly managed
- Monitor the price staleness threshold and adjust if block times change
- Regular audits of accumulated yield and TVL
- Test all administrative functions on testnet before mainnet execution
- Use multi-signature wallets for owner and oracle accounts in production
- Implement monitoring for unusual deposit/withdrawal patterns
- Keep the oracle authorization list minimal and well-documented

### Recommendations for Production

1. **Oracle Redundancy**: Authorize multiple oracle sources and implement price aggregation
2. **Time-Lock Mechanism**: Consider adding time-locks for administrative parameter changes
3. **Yield Rate Updates**: Establish a governance process for yield rate adjustments
4. **Emergency Procedures**: Document and test emergency pause procedures
5. **Monitoring**: Implement off-chain monitoring for price feed staleness and unusual activity
6. **Formal Verification**: Consider formal verification of critical functions before mainnet deployment

## Error Codes

- `u100` - Owner-only function called by non-owner
- `u101` - Not authorized (protocol paused or unauthorized caller)
- `u102` - Insufficient balance
- `u103` - Invalid amount (below minimum or zero)
- `u104` - Oracle/price feed not found
- `u105` - Stale price (price feed outdated)
- `u106` - Invalid price (zero or negative)
- `u107` - Position not found
- `u108` - Withdrawal failed

## License

This project is provided as-is for educational and development purposes. Please ensure proper auditing and testing before any production deployment.

## Support

For issues, questions, or contributions, please contact the development team or open an issue in the repository.
