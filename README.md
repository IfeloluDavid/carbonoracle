# Carbon Oracle 🌱

A revolutionary decentralized carbon credit trading platform built on Stacks blockchain, enabling verified carbon credit issuance, trading, and real-world environmental impact verification.

## Overview

Carbon Oracle bridges the gap between traditional carbon markets and decentralized finance by creating a transparent, trustless ecosystem for carbon credit trading. The platform leverages authorized oracles to verify real-world carbon reduction projects and enables peer-to-peer trading of verified carbon credits.

## Key Features

### 🏭 Project Registration
- **Decentralized Project Submission**: Any entity can register carbon reduction projects
- **Comprehensive Project Data**: Name, location, project type, and estimated credits
- **Verification Fee System**: Anti-spam mechanism with STX-based registration fees

### 🔍 Oracle Verification System
- **Authorized Oracle Network**: Only pre-approved oracles can verify projects
- **Real-world Verification**: Oracles validate actual carbon reduction impact
- **Immutable Verification Records**: All verifications are permanently recorded on-chain

### 💱 Carbon Credit Trading
- **Dynamic Pricing**: Project owners set their own credit prices
- **Peer-to-Peer Trading**: Direct trading between buyers and sellers
- **Trading Fee Structure**: Sustainable platform economics with basis point fees
- **Automated Settlement**: Smart contract handles all transfers and payments

### 🔒 Enhanced Security
- **Multi-layer Authorization**: Owner, oracle, and project-specific permissions
- **Emergency Controls**: Project pause functionality for crisis management
- **Comprehensive Error Handling**: 11 distinct error codes for precise debugging
- **Anti-fraud Measures**: Self-transfer prevention and balance validation

## Contract Architecture

### Data Structures

```clarity
;; Core project information
carbon-projects: { project-id -> project-details }

;; Credit ownership tracking
carbon-credits: { (holder, project-id) -> balance }

;; Oracle authorization
authorized-oracles: { principal -> bool }

;; Market pricing
credit-prices: { project-id -> price-info }

;; Trading history
trading-history: { trade-id -> trade-details }
```

### Key Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `verification-fee` | 1,000,000 μSTX | Fee for project registration |
| `trading-fee-basis-points` | 50 (0.5%) | Trading fee percentage |

## Getting Started

### Prerequisites

- Stacks wallet (Hiro Wallet, Xverse, etc.)
- STX tokens for transactions
- Access to Stacks testnet/mainnet

### Deployment

1. **Deploy the Contract**
```bash
clarinet deploy --testnet
```

2. **Authorize Initial Oracles**
```clarity
(contract-call? .carbon-oracle authorize-oracle 'SP1ORACLE...)
```

### Usage Examples

#### Register a Carbon Project

```clarity
(contract-call? .carbon-oracle register-carbon-project
  u"Solar Farm Project"
  u"California, USA"
  u"Renewable Energy"
  u1000000) ;; 1M estimated credits
```

#### Verify a Project (Oracle Only)

```clarity
(contract-call? .carbon-oracle verify-project
  u1 ;; project-id
  u800000 ;; verified credits (80% of estimated)
  u"Verified through satellite imagery and energy production data")
```

#### Set Credit Price

```clarity
(contract-call? .carbon-oracle set-credit-price
  u1 ;; project-id
  u50) ;; 50 μSTX per credit
```

#### Buy Credits

```clarity
(contract-call? .carbon-oracle buy-credits
  u1 ;; project-id
  u1000 ;; amount of credits
  u50) ;; max price per credit
```

#### Transfer Credits

```clarity
(contract-call? .carbon-oracle transfer-credits
  'SP2RECIPIENT...
  u1 ;; project-id
  u100) ;; amount
```

## API Reference

### Public Functions

#### Project Management
- `register-carbon-project(name, location, type, credits)` - Register new project
- `verify-project(project-id, verified-credits, data)` - Verify project (Oracle only)
- `emergency-pause-project(project-id)` - Pause suspicious project

#### Trading Functions
- `set-credit-price(project-id, price)` - Set credit price (Project owner)
- `buy-credits(project-id, amount, max-price)` - Purchase credits
- `transfer-credits(to, project-id, amount)` - Transfer credits

#### Administrative Functions
- `authorize-oracle(oracle)` - Add authorized oracle (Owner only)
- `revoke-oracle(oracle)` - Remove oracle authorization (Owner only)
- `update-verification-fee(fee)` - Modify registration fee (Owner only)
- `update-trading-fee(fee-bp)` - Modify trading fee (Owner only)

### Read-Only Functions

- `get-project-info(project-id)` - Retrieve project details
- `get-credit-balance(holder, project-id)` - Check credit balance
- `get-credit-price(project-id)` - Get current credit price
- `get-trade-info(trade-id)` - Retrieve trading history
- `get-total-credits-issued()` - Total platform credits
- `is-oracle-authorized(oracle)` - Check oracle status

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | `err-owner-only` | Function restricted to contract owner |
| u101 | `err-not-found` | Requested resource doesn't exist |
| u102 | `err-unauthorized` | Insufficient permissions |
| u103 | `err-insufficient-balance` | Not enough credits for operation |
| u104 | `err-invalid-amount` | Invalid or zero amount |
| u105 | `err-project-not-verified` | Project hasn't been verified |
| u106 | `err-oracle-not-authorized` | Oracle not authorized |
| u107 | `err-invalid-verification` | Verification parameters invalid |
| u108 | `err-project-already-exists` | Duplicate project registration |
| u109 | `err-invalid-price` | Invalid or zero price |
| u110 | `err-self-transfer` | Cannot transfer to self |

## Events

The contract emits detailed events for all major operations:

```clarity
;; Project registered
{ event: "project-registered", project-id: uint, owner: principal, ... }

;; Project verified
{ event: "project-verified", project-id: uint, oracle: principal, ... }

;; Credits traded
{ event: "credits-traded", trade-id: uint, seller: principal, buyer: principal, ... }

;; Credits transferred
{ event: "credits-transferred", from: principal, to: principal, ... }

;; Project paused
{ event: "project-paused", project-id: uint, paused-by: principal }
```

## Security Considerations

### Best Practices Implemented

1. **Access Control**: Multi-tiered permission system
2. **Input Validation**: Comprehensive parameter checking
3. **State Management**: Atomic operations prevent inconsistencies
4. **Error Handling**: Explicit error codes for debugging
5. **Event Logging**: Complete audit trail

### Recommended Oracle Selection

- Environmental certification bodies
- Satellite monitoring services
- Government environmental agencies
- Established carbon registries (Verra, Gold Standard)

## Economic Model

### Fee Structure

- **Registration Fee**: 1 STX per project (anti-spam)
- **Trading Fee**: 0.5% of transaction value
- **Oracle Rewards**: Determined by governance (future upgrade)

### Token Flow

1. Project owners pay registration fees
2. Buyers pay for credits + trading fees
3. Sellers receive payment minus trading fees
4. Platform collects fees for sustainability

## Roadmap

### Phase 1: Core Platform ✅
- Basic project registration
- Oracle verification system
- Peer-to-peer trading
- Security implementation

### Phase 2: Enhanced Features 🚧
- Governance token integration
- Oracle reward system
- Batch trading operations
- Advanced analytics

### Phase 3: Ecosystem Expansion 🔮
- Cross-chain bridge integration
- Mobile application
- Enterprise API
- Automated market makers

## Contributing

We welcome contributions! Please see our contributing guidelines:

1. Fork the repository
2. Create a feature branch
3. Write comprehensive tests
4. Submit a pull request

### Development Setup

```bash
# Clone repository
git clone https://github.com/your-org/carbon-oracle

# Install dependencies
npm install

# Run tests
clarinet test

# Check contract
clarinet check
```

## Testing

The contract includes comprehensive test coverage:

```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/project-registration.test.ts

# Generate coverage report
clarinet test --coverage
```

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Support & Community

- **Documentation**: [docs.carbon-oracle.com](https://docs.carbon-oracle.com)
- **Discord**: [Join our community](https://discord.gg/carbon-oracle)
- **Twitter**: [@CarbonOracle](https://twitter.com/CarbonOracle)
- **Email**: support@carbon-oracle.com

## Acknowledgments

- Stacks Foundation for blockchain infrastructure
- Environmental partners for verification standards
- Open-source community for development tools
- Climate action organizations for domain expertise

---

**⚠️ Disclaimer**: This is experimental software. Always conduct thorough testing before mainnet deployment. Carbon credit verification requires real-world validation beyond smart contract capabilities.
