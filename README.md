# Crypto Credit Scoring System
A decentralized credit scoring system that generates credit scores based on on-chain payment history and staking behavior.

## 🎯 Features

- Initialize user credit profiles
- Record payment history
- Stake tokens to improve credit score
- View credit scores and user data
- Admin controls for score adjustments

## 📝 Contract Functions

### User Functions
- `initialize-user`: Create new user profile with default score (500)
- `record-payment`: Record a payment to improve credit score
- `stake-tokens`: Stake tokens for duration to boost score
- `get-credit-score`: View user's current credit score
- `get-user-data`: View complete user profile data

### Admin Functions
- `update-credit-score`: Manually adjust user credit score
- `set-min-stake-amount`: Set minimum staking requirement
- `set-min-payment-amount`: Set minimum payment amount

## 🚀 Usage

1. Deploy contract using Clarinet
2. Initialize user profile
3. Start building credit score through payments and staking
4. Monitor score improvements over time

## ⚙️ Configuration

- Default credit score: 500
- Minimum stake amount: 1000
- Minimum payment amount: 100
- Score range: 0-1000
```
