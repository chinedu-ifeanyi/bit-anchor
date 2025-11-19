# BitAnchor Protocol

> **Next-generation Bitcoin-backed synthetic USD protocol on Stacks**

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Clarity Version](https://img.shields.io/badge/Clarity-3.0-blue.svg)](https://clarity-lang.org/)
[![Stacks](https://img.shields.io/badge/Built%20on-Stacks-orange.svg)](https://stacks.co/)

## 🚀 Overview

BitAnchor revolutionizes DeFi by creating a trustless bridge between Bitcoin's store of value and dollar-denominated digital assets. Through sophisticated over-collateralization mechanics and real-time price oracles, users can unlock Bitcoin's liquidity without selling their holdings.

Built on Stacks for native Bitcoin settlement with enterprise-grade risk management, automated liquidation engines, and yield-optimized interest models for institutional and retail participants.

## ✨ Key Features

### 🔐 **Collateralized Debt Positions (CDPs)**

- Create synthetic USD positions backed by Bitcoin collateral
- Over-collateralization requirement of 150% for enhanced security
- Real-time interest accrual on borrowed positions

### ⚡ **Advanced Risk Management**

- Automated liquidation at 120% collateralization threshold
- 10% liquidation penalty to incentivize healthy positions
- Real-time position monitoring and safety checks

### 🏛️ **Oracle Integration**

- Real-time BTC/USD price feeds with staleness protection
- 24-hour price validity window
- Multiple oracle support for price reliability

### 💰 **Dynamic Interest Model**

- Block-based interest calculation (~10% APR)
- Compound interest accumulation
- Protocol revenue through stability fees

### 🛡️ **Security & Governance**

- Emergency pause functionality
- Ownership transfer mechanisms
- Comprehensive error handling

## 📊 Protocol Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| **Minimum Collateral Ratio** | 150% | Required overcollateralization |
| **Liquidation Threshold** | 120% | Automatic liquidation trigger |
| **Liquidation Penalty** | 10% | Penalty for liquidated positions |
| **Minimum Loan Amount** | 100 USD | Minimum synthetic USD loan |
| **Interest Rate** | ~10% APR | Dynamic interest on debt |
| **Price Validity** | 24 hours | Maximum oracle price age |

## 🏗️ Architecture

### Smart Contract Components

```
BitAnchor Protocol
├── Core Functions
│   ├── create-position     # Create new CDP
│   ├── add-collateral     # Add BTC collateral
│   ├── repay-debt         # Repay synthetic USD
│   ├── withdraw-collateral # Withdraw excess collateral
│   └── liquidate-position  # Liquidate undercollateralized CDPs
│
├── Administrative Functions
│   ├── set-protocol-owner  # Transfer ownership
│   ├── pause-protocol      # Emergency pause
│   ├── update-btc-price   # Oracle price updates
│   └── set-current-time   # Testing utilities
│
├── Read-Only Functions
│   ├── get-position           # User position data
│   ├── get-collateralization-ratio # Position health
│   ├── get-protocol-stats     # Global metrics
│   └── get-current-price      # Current BTC price
│
└── Internal Functions
    ├── Interest Calculations
    ├── Risk Assessments
    └── Price Validations
```

### Token Standard

- **bitanchor-usd**: SIP-010 compliant fungible token representing synthetic USD

## 🚀 Quick Start

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0.0+
- [Node.js](https://nodejs.org/) v18.0.0+
- [Stacks CLI](https://docs.stacks.co/stacks-cli)

### Installation

```bash
# Clone the repository
git clone https://github.com/david-cmd-byte/bit-anchor.git
cd bit-anchor

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Development Setup

```bash
# Start development with file watching
npm run test:watch

# Generate coverage report
npm run test:report

# Interactive Clarinet console
clarinet console
```

## 📝 Usage Examples

### Creating a Position

```clarity
;; Create a position with 1 BTC collateral and mint 30,000 synthetic USD
(contract-call? .bit-anchor create-position u100000000 u3000000000000)
```

### Managing Collateral

```clarity
;; Add additional collateral
(contract-call? .bit-anchor add-collateral u50000000)

;; Withdraw excess collateral
(contract-call? .bit-anchor withdraw-collateral u25000000)
```

### Debt Management

```clarity
;; Repay partial debt
(contract-call? .bit-anchor repay-debt u1000000000000)

;; Check position health
(contract-call? .bit-anchor get-collateralization-ratio tx-sender)
```

### Position Monitoring

```clarity
;; Get current position
(contract-call? .bit-anchor get-position tx-sender)

;; Protocol statistics
(contract-call? .bit-anchor get-protocol-stats)
```

## 🧪 Testing

The protocol includes comprehensive test coverage:

```bash
# Run all tests
npm test

# Run tests with coverage
npm run test:report

# Watch mode for development
npm run test:watch
```

### Test Categories

- **Unit Tests**: Individual function testing
- **Integration Tests**: Multi-function workflows
- **Edge Cases**: Boundary condition testing
- **Security Tests**: Access control and validation

## 🔒 Security Considerations

### Risk Mitigation

- **Over-collateralization**: 150% minimum ratio prevents undercollateralization
- **Liquidation System**: Automated liquidation protects protocol solvency
- **Price Oracle Security**: Time-based validation and staleness checks
- **Access Controls**: Admin functions restricted to protocol owner

### Audit Recommendations

- Regular security audits by reputable firms
- Bug bounty programs for continuous security assessment
- Multi-signature governance for critical functions
- Time-locked upgrades for transparency

## 📈 Economic Model

### Interest Rate Mechanism

- **Base Rate**: ~10% APR calculated per block
- **Compound Interest**: Continuous accrual on outstanding debt
- **Stability Fee**: Protocol revenue from interest payments

### Liquidation Economics

- **Liquidation Threshold**: 120% collateralization ratio
- **Liquidation Penalty**: 10% fee distributed to liquidators and protocol
- **Incentive Structure**: Rewards for maintaining protocol health

## 🛠️ Development

### Contract Structure

```
contracts/
└── bit-anchor.clar          # Main protocol contract

tests/
└── bit-anchor.test.ts       # Comprehensive test suite

settings/
├── Devnet.toml             # Development network config
├── Testnet.toml            # Testnet configuration
└── Mainnet.toml            # Mainnet configuration
```

### Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/amazing-feature`
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass: `npm test`
6. Commit your changes: `git commit -m 'Add amazing feature'`
7. Push to the branch: `git push origin feature/amazing-feature`
8. Open a Pull Request

### Code Standards

- Follow Clarity best practices
- Comprehensive error handling
- Detailed function documentation
- 100% test coverage for new features
- Gas optimization considerations

## 📚 Documentation

### API Reference

#### Public Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `create-position` | `btc-amount`, `stable-amount` | Create new CDP |
| `add-collateral` | `btc-amount` | Add BTC collateral |
| `repay-debt` | `amount` | Repay synthetic USD |
| `withdraw-collateral` | `btc-amount` | Withdraw excess collateral |
| `liquidate-position` | `user` | Liquidate undercollateralized position |

#### Read-Only Functions

| Function | Parameters | Return Type | Description |
|----------|------------|-------------|-------------|
| `get-position` | `user` | `{collateral, debt, last-update-block}` | User position data |
| `get-collateralization-ratio` | `user` | `uint` | Position health ratio |
| `get-protocol-stats` | - | `{total-debt, total-collateral, ...}` | Global metrics |
| `get-current-price` | - | `uint` | Current BTC price |

### Error Codes

| Code | Error | Description |
|------|-------|-------------|
| `u1000` | `ERR-NOT-AUTHORIZED` | Unauthorized access |
| `u1001` | `ERR-INSUFFICIENT-COLLATERAL` | Insufficient collateral |
| `u1002` | `ERR-POSITION-NOT-FOUND` | Position doesn't exist |
| `u1003` | `ERR-UNDERCOLLATERALIZED` | Below minimum ratio |
| `u1004` | `ERR-MINIMUM-LOAN-REQUIRED` | Below minimum loan amount |
| `u1005` | `ERR-INSUFFICIENT-DEBT` | Insufficient debt to repay |
| `u1006` | `ERR-PRICE-EXPIRED` | Oracle price too old |
| `u1007` | `ERR-PROTOCOL-PAUSED` | Protocol in emergency pause |
| `u1008` | `ERR-INVALID-AMOUNT` | Invalid amount parameter |
| `u1009` | `ERR-NO-PRICE-DATA` | No oracle price available |

## 🚀 Deployment

### Network Configurations

#### Testnet Deployment

```bash
clarinet deploy --network testnet
```

#### Mainnet Deployment

```bash
clarinet deploy --network mainnet
```

### Environment Variables

Create a `.env` file:

```env
STACKS_PRIVATE_KEY=your_private_key_here
STACKS_NETWORK=testnet  # or mainnet
ORACLE_CONTRACT_ADDRESS=SP...
```

## 📊 Metrics & Analytics

### Key Performance Indicators

- **Total Value Locked (TVL)**: Bitcoin collateral in protocol
- **Outstanding Debt**: Total synthetic USD minted
- **Collateralization Ratio**: Average protocol health
- **Liquidation Rate**: Position liquidation frequency
- **Interest Revenue**: Protocol earnings from stability fees

### Monitoring Tools

- Real-time position monitoring
- Protocol health dashboards
- Liquidation alerts
- Oracle price tracking

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
