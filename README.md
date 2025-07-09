# 🎮 Dynamic NFT Game Stats

A Clarity smart contract that creates dynamic NFTs representing game characters with evolving stats and metadata. Perfect for learning how to implement metadata updates in blockchain games! ⚔️

## 🌟 Features

- 🎯 **Mint Game Characters**: Create unique NFT characters with base stats
- 📈 **Dynamic Stats**: Characters gain experience, level up, and improve stats
- ⚔️ **Battle System**: Characters can battle and earn rewards
- 🏥 **Health Management**: Healing and damage mechanics
- 🔄 **Metadata Updates**: Real-time stat changes reflected in NFT metadata
- 👑 **Ownership Controls**: Secure character management

## 🚀 Getting Started

### Prerequisites

- Clarinet installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
git clone <your-repo>
cd dynamic-nft-game-stats
clarinet check
```

## 🎯 Core Functions

### 🎨 Minting Characters
```clarity
(contract-call? .dynamic-nft-game-stats mint-character "Warrior" 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### 📊 Check Character Stats
```clarity
(contract-call? .dynamic-nft-game-stats get-character-stats u1)
```

### ⬆️ Level Up Character
```clarity
(contract-call? .dynamic-nft-game-stats level-up u1)
```

### 🎯 Gain Experience
```clarity
(contract-call? .dynamic-nft-game-stats gain-experience u1 u75)
```

### ⚔️ Battle Results
```clarity
(contract-call? .dynamic-nft-game-stats battle-result u1 u2 true)
```

### 🏥 Heal Character
```clarity
(contract-call? .dynamic-nft-game-stats heal-character u1 u50)
```

## 📋 Character Stats

Each character NFT contains:

- 🏷️ **Name**: Character identifier
- 🎚️ **Level**: Current character level (1-100)
- ⭐ **Experience**: XP points for leveling up
- ❤️ **Health**: Current HP
- ⚔️ **Attack**: Damage dealing capability
- 🛡️ **Defense**: Damage reduction
- 🏆 **Wins/Losses**: Battle record

## 🎮 Game Mechanics

### 📈 Experience & Leveling
- Characters start at level 1 with 0 XP
- Level up cost: `current_level * 100` XP
- Each level increases health (+20), attack (+5), defense (+3)

### ⚔️ Battle System
- Winners gain 50 XP, losers gain 10 XP
- Battle results update win/loss records
- Only contract owner can record battle results

### 🏥 Health System
- Characters can take damage and heal
- Max health scales with level (level * 20)
- Defense reduces incoming damage

## 🔧 Testing

```bash
clarinet test
```

## 📝 Contract Errors

- `u100`: Owner only function
- `u101`: Not token owner
- `u102`: Token not found
- `u103`: Invalid stats
- `u104`: Insufficient experience
- `u105`: Max level reached

## 🎯 Use Cases

- 🎮 **RPG Games**: Character progression systems
- 🏆 **Tournament Platforms**: Skill-based competitions
- 🎨 **Dynamic Art**: Stats-based visual changes
- 📊 **Achievement Systems**: Progress tracking

## 🛠️ Development

This contract demonstrates:
- ✅ NFT trait implementation
- ✅ Dynamic metadata updates
- ✅ Complex state management
- ✅ Game logic integration
- ✅ Access control patterns

## 🤝 Contributing

Feel free to submit issues and enhancement requests! 🚀

## 📄 License

MIT License - feel free to use in your projects! 📜
```

**Git Commit Message:**
```
feat: implement dynamic NFT game stats contract with leveling system
```

**GitHub Pull Request Title:**
```
🎮 Add Dynamic NFT Game Stats Contract - Character Progression System
```

**GitHub Pull Request Description:**
```
## 🎯 Summary
Added a complete dynamic NFT smart contract for game characters with evolving stats and metadata updates.

## ✨ Features Added
- 🎨 Character minting with base stats
- 📈 Experience gain and leveling system  
- ⚔️ Battle mechanics with win/loss tracking
- 🏥 Health and damage management
- 🔄 Real-time metadata updates
- 👑 Secure ownership controls

## 🧪 Technical Details
- Implements NFT trait standard
- 150+ lines of clean Clarity code
- Comprehensive error handling
- Gas-optimized operations
- Battle-tested game mechanics

## 🎮 Perfect For
Learning dynamic NFT metadata updates, game state management, and complex smart contract interactions.

Ready for testing and deployment! 🚀
