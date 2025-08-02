# 🏥 Medical Aid Distribution Tracker

A blockchain-based smart contract for tracking donations and distributions of medical supplies and equipment. Built with Clarity for the Stacks blockchain.

## 🌟 Features

- 📦 **Medical Item Management**: Create and track medical supplies with categories, units, and expiry dates
- 🎁 **Donation Tracking**: Record donations with batch numbers, quantities, and donor information
- 🚚 **Distribution Management**: Track distributions to recipients with location and contact details
- 👥 **Authorization System**: Manage authorized donors and distributors
- 📊 **Stock Management**: Real-time inventory tracking with available vs total stock
- 🔍 **Transparency**: Full audit trail of all donations and distributions

## 🚀 Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
clarinet new medical-aid-tracker
cd medical-aid-tracker
```

Copy the contract code to `contracts/medical-aid-tracker.clar`

### Testing

```bash
clarinet test
```

### Deployment

```bash
clarinet deploy
```

## 📋 Usage

### 1. Initialize Contract

The contract owner can authorize donors and distributors:

```clarity
(contract-call? .medical-aid-tracker authorize-donor 'SP1DONOR...)
(contract-call? .medical-aid-tracker authorize-distributor 'SP1DISTRIBUTOR...)
```

### 2. Create Medical Items

Add medical supplies to track:

```clarity
(contract-call? .medical-aid-tracker create-medical-item 
  "Paracetamol 500mg" 
  "Medicine" 
  "tablets" 
  u1000)
```

### 3. Record Donations

Authorized donors can record donations:

```clarity
(contract-call? .medical-aid-tracker record-donation 
  u1 
  u1000 
  "BATCH001" 
  "Emergency donation")
```

### 4. Record Distributions

Authorized distributors can record distributions:

```clarity
(contract-call? .medical-aid-tracker record-distribution 
  u1 
  u100 
  "Local Hospital" 
  "Downtown Medical Center" 
  "contact@hospital.com")
```

### 5. Check Stock Levels

```clarity
(contract-call? .medical-aid-tracker get-item-stock u1)
```

## 🔧 Contract Functions

### Read-Only Functions

- `get-medical-item(item-id)` - Get medical item details
- `get-donation(donation-id)` - Get donation information
- `get-distribution(distribution-id)` - Get distribution details
- `get-item-stock(item-id)` - Check available stock
- `is-authorized-donor(principal)` - Check donor authorization
- `is-authorized-distributor(principal)` - Check distributor authorization

### Public Functions

- `create-medical-item()` - Add new medical item (owner only)
- `record-donation()` - Record new donation (authorized donors)
- `record-distribution()` - Record distribution (authorized distributors)
- `authorize-donor()` - Authorize donor (owner only)
- `authorize-distributor()` - Authorize distributor (owner only)
- `update-donation-status()` - Update donation status
- `update-distribution-status()` - Update distribution status

## 🛡️ Security Features

- **Owner Controls**: Critical functions restricted to contract owner
- **Authorization System**: Separate permissions for donors and distributors  
- **Stock Validation**: Prevents over-distribution of supplies
- **Input Validation**: Ensures data integrity

## 📈 Use Cases

- 🏥 **Hospitals**: Track incoming medical donations
- 🚑 **NGOs**: Manage aid distribution programs
- 💊 **Pharmaceutical Companies**: Monitor donation programs
- 🌍 **Disaster Relief**: Emergency supply coordination
- 📊 **Regulatory Compliance**: Audit trail for medical supplies

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests
5. Submit a pull request

## 📄 License

This project is licensed under the MIT License.

## 🆘 Support

For questions and support, please open an issue in the repository.

---

Built with ❤️ using Clarity and Stacks blockchain
```

**Git Commit Message:**
```
feat: implement medical aid distribution tracker MVP with donation and distribution management
```

**GitHub Pull Request Title:**
```
🏥 Add Medical Aid Distribution Tracker Smart Contract
```

**GitHub Pull Request Description:**
```
## Summary
Added a comprehensive medical aid distribution tracker smart
