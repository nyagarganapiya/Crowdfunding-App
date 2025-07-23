# 🚀 Crowdfunding App Smart Contract

A decentralized crowdfunding platform built on the Stacks blockchain using Clarity smart contracts. Create campaigns, accept contributions, and implement conditional fund release based on campaign goals! 💰

## ✨ Features

- 🎯 **Create Campaigns**: Set funding goals and deadlines
- 💵 **Secure Contributions**: Contributors can pledge STX tokens
- 🔒 **Conditional Release**: Funds are only released when goals are met
- 💸 **Automatic Refunds**: Contributors get refunds if campaigns fail
- 📊 **Progress Tracking**: Monitor campaign status and progress
- ⚡ **Campaign Management**: Creators can cancel campaigns if needed

## 🏗️ Contract Overview

The crowdfunding contract implements a robust funding mechanism with the following key concepts:

### 📋 Core Data Structures
- **Campaigns**: Store creator, goal, deadline, and funding status
- **Contributions**: Track individual contributor amounts
- **Contributors List**: Maintain list of all campaign supporters

### 🎛️ Key Functions

#### Campaign Creation
```clarity
(create-campaign "My Project" "Description" u1000000 u1440) ;; Goal: 1 STX, Duration: 1440 blocks
```

#### Contributing to Campaigns
```clarity
(contribute u1 u500000) ;; Contribute 0.5 STX to campaign #1
```

#### Withdrawing Funds (Creator Only)
```clarity
(withdraw-funds u1) ;; Withdraw funds from successful campaign #1
```

#### Getting Refunds (Contributors)
```clarity
(get-refund u1) ;; Get refund from failed campaign #1
```

## 🚀 Getting Started

### Prerequisites
- [Clarinet CLI](https://docs.hiro.so/clarinet) installed
- Basic understanding of Clarity smart contracts

### 🛠️ Installation

1. Clone this repository:
```bash
git clone <your-repo-url>
cd crowdfunding-app
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## 📖 Usage Examples

### 🎯 Creating a Campaign

```clarity
;; Create a campaign with 1 STX goal and 1000 block duration
(contract-call? .crowdfunding-app create-campaign 
  "Revolutionary DApp" 
  "Building the future of decentralized applications"
  u1000000  ;; 1 STX in microSTX
  u1000     ;; 1000 blocks duration
)
```

### 💰 Contributing to a Campaign

```clarity
;; Contribute 0.5 STX to campaign #1
(contract-call? .crowdfunding-app contribute u1 u500000)
```

### 📊 Checking Campaign Status

```clarity
;; Get campaign details
(contract-call? .crowdfunding-app get-campaign u1)

;; Check campaign progress (percentage)
(contract-call? .crowdfunding-app get-campaign-progress u1)

;; Get campaign status
(contract-call? .crowdfunding-app get-campaign-status u1)
```

### 💸 Fund Management

```clarity
;; Creator withdraws funds from successful campaign
(contract-call? .crowdfunding-app withdraw-funds u1)

;; Contributor gets refund from failed campaign
(contract-call? .crowdfunding-app get-refund u1)

;; Creator cancels active campaign
(contract-call? .crowdfunding-app cancel-campaign u1)
```

## 🔍 Campaign States

| Status | Description | Actions Available |
|--------|-------------|-------------------|
| `active` | Campaign is running, goal not reached | ✅ Contribute |
| `successful` | Goal reached, not expired | ✅ Withdraw (creator) |
| `successful-expired` | Goal reached, deadline passed | ✅ Withdraw (creator) |
| `failed` | Goal not reached, deadline passed | ✅ Refund (contributors) |
| `completed` | Funds withdrawn by creator | ❌ No actions |
| `cancelled` | Campaign cancelled by creator | ✅ Refund (contributors) |

## 🔒 Security Features

- ✅ **Authorization Checks**: Only creators can withdraw/cancel
- ✅ **Deadline Enforcement**: Time-based conditional logic
- ✅ **Goal Validation**: Funds only release when goals are met
- ✅ **Refund Protection**: Automatic refunds for failed campaigns
- ✅ **Double-spending Prevention**: Proper state management

## 🧪 Testing

Run the test suite to ensure everything works correctly:

```bash
clarinet test
```

## 📝 Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Action requires contract owner |
| u101 | `err-not-found` | Campaign not found |
| u102 | `err-insufficient-funds` | Insufficient STX balance |
| u103 | `err-campaign-not-active` | Campaign is not active |
| u104 | `err-campaign-ended` | Campaign deadline passed |
| u105 | `err-goal-not-reached` | Funding goal not met |
| u106 | `err-goal-already-reached` | Goal already achieved |
| u107 | `err-already-withdrawn` | Funds already withdrawn |
| u108 | `err-no-contribution` | No contribution found |
| u109 | `err-invalid-amount` | Invalid amount specified |
| u110 | `err-unauthorized` | Unauthorized access |

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📄 License

This project is open source and available under the [MIT License](LICENSE).

## 🙏 Acknowledgments

- Built with ❤️ using [Clarity](https://clarity-lang.org/)
- Powered by [Stacks Blockchain](https://www.stacks.co/)
- Scaffolded with [Clarinet](https://docs.hiro.so/clarinet)

---

💡 **Pro Tip**: Always test your campaigns on testnet before deploying to mainnet! 

🔗 **Learn More**: Check out the [Clarity documentation](https://docs.stacks.co/clarity) for advanced features.
