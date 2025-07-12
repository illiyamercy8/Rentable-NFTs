# 🏠 Rentable NFTs Contract

A Clarity smart contract that enables NFT owners to temporarily lease out access to their tokens. Perfect for learning time-limited access patterns in blockchain development! ⏰

## 🌟 Features

- 🎨 **Mint NFTs** with custom metadata
- 💰 **Set rental prices** for your tokens
- ⏳ **Time-limited rentals** with automatic expiry
- 🔄 **Extend rentals** while active
- 🛡️ **Access control** for token usage
- 📊 **Rental status tracking**

## 🚀 Getting Started

### Prerequisites
- Clarinet installed
- Basic understanding of Clarity and Stacks blockchain

### Installation

```bash
clarinet new rentable-nfts-project
cd rentable-nfts-project
```

Copy the contract code into `contracts/rentable-nfts.clar`

## 📖 Usage Guide

### 🎨 Minting NFTs

```clarity
(contract-call? .rentable-nfts mint-nft 'SP1234... "Cool NFT" "A very cool NFT for rental")
```

### 💸 Setting Rental Price

```clarity
(contract-call? .rentable-nfts set-rental-price u1 u1000)
```

### 🏠 Renting a Token

```clarity
(contract-call? .rentable-nfts rent-token u1 u144)
```
*Rents token #1 for 144 blocks (~24 hours)*

### 🎮 Using a Rented Token

```clarity
(contract-call? .rentable-nfts use-token u1)
```

### ⏰ Extending Rental

```clarity
(contract-call? .rentable-nfts extend-rental u1 u72)
```
*Extends rental by 72 blocks (~12 hours)*

### 🔚 Ending Rental

```clarity
(contract-call? .rentable-nfts end-rental u1)
```

## 🔍 Read-Only Functions

- `get-token-owner` - Get the original owner of a token
- `get-token-renter` - Get current renter of a token
- `get-rental-expiry` - Get when rental expires
- `get-rental-price` - Get rental price per block
- `is-rental-active` - Check if token is currently rented
- `can-use-token` - Check if user can use the token
- `get-rental-info` - Get complete rental information

## 🎯 Core Concepts

### Time-Limited Access 🕐
Rentals automatically expire after the specified duration (measured in blocks). Only active renters can use tokens during the rental period.

### Dual Ownership 👥
- **Owner**: Original NFT owner who receives rental payments
- **Renter**: Temporary user who can access the token during rental period

### Rental States 📊
- **Available**: Token can be rented
- **Rented**: Token is currently being rented
- **Expired**: Rental period has ended

## 🛠️ Development

### Testing
```bash
clarinet test
```

### Console
```bash
clarinet console
```

## 🎓 Learning Outcomes

This contract teaches:
- ⏰ Time-based access control
- 💰 Payment handling in smart contracts
- 🔐 Multi-party permission systems
- 📊 State management for rentals
- 🎨 NFT standard implementation

## 🤝 Contributing

Feel free to submit issues and enhancement requests!

## 📄 License

MIT License - feel free to use this for learning and building!

---

*Built with ❤️ using Clarity and Clarinet*
```

**Git Commit Message:**
```
feat: implement rentable NFTs contract with time-limited access system
```

**GitHub Pull Request Title:**
```
🏠 Add Rentable NFTs Contract - Time-Limited Access System
```

**GitHub Pull Request Description:**
```
## 🎯 Summary
Added a complete rentable NFTs smart contract that enables temporary leasing of NFT access with automatic expiry.

## ✨ Features Added
- NFT minting with metadata support
- Rental price setting by owners
- Time-limited rental system (block-based)
- Rental extension functionality
- Access control for token usage
- Comprehensive rental status tracking

## 🔧 Technical Details
- Implements Clarity NFT trait
- Uses block height for time-based expiry
- Dual ownership model (owner + renter)
- STX payment handling for rentals
- Complete CRUD operations for rental management

## 📚 Learning Focus
Perfect for understanding time-limited access patterns in blockchain development, demonstrating how to implement temporary permissions that automatically expire.

## 🧪 Testing
- All core functions implemented
- Error handling for edge cases
- Read-only functions for status checking
- Ready for Clarinet testing framework

