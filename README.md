# ExploreDAO - Location-Based NFT Collection

**Founded January 8th, 2022**

> *"Everything is tending toward individuals becoming encapsulated in the metaverse and VR rather than their real-life surroundings and environment. There is nothing inherently wrong with the metaverse, but it should be utilized in moderation."* - [ExploreDAO Essay](https://mirror.xyz/onmeta.eth/-YTdK7sAwWyc2JVzxr0RVRhPpdhpcDBsYJgPqboYCr8)

## 🎯 Mission & Vision

ExploreDAO is a revolutionary decentralized autonomous organization that bridges the gap between virtual and real-world experiences. Inspired by Pokemon Go's success in encouraging physical exploration, we're building a comprehensive ecosystem that incentivizes users to maintain a healthy balance between their digital and physical lives through location-based NFT collection.

## 🌟 Core Philosophy

Our mission is to push individuals and members to explore the world around them. Take a break from the endless pit of the metaverse and VR, go explore the real-world. We believe in the power of physical exploration and the unique experiences that can only be found in the real world.

## 🏗️ Architecture Overview

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Smart Contract│    │   Website       │    │   iOS App       │
│   (Solidity)    │    │   (Flask)       │    │   (SwiftUI)     │
│                 │    │                 │    │                 │
│ • NFT Minting   │    │ • Landing Page  │    │ • Location      │
│ • Supply Mgmt   │    │ • User Dashboard│    │   Discovery     │
│ • Payment       │    │ • NFT Gallery   │    │ • NFT Collection│
│ • Ownership     │    │ • Community     │    │ • Wallet        │
└─────────────────┘    └─────────────────┘    └─────────────────┘
         │                       │                       │
         │                       │                       │
         └───────────────────────┼───────────────────────┘
                                 │
                    ┌─────────────────┐
                    │   Firebase      │
                    │   Backend       │
                    │                 │
                    │ • Authentication│
                    │ • Database      │
                    │ • Storage       │
                    │ • Hosting       │
                    └─────────────────┘
```

## 🚀 Quick Start Guide

### Prerequisites
- Node.js 18+ and npm
- Python 3.8+
- Xcode 15+ (for iOS development)
- Firebase CLI
- Solidity compiler (solc)

### 1. Smart Contract Setup
```bash
cd contract
npm install
npm run compile
npm run test
npm run deploy
```

### 2. Website Setup
```bash
cd website
npm install
npm run build:css:prod
python app.py
```

### 3. iOS App Setup
```bash
cd ios
# Open ExploreDAO.xcodeproj in Xcode
# Build and run the project
```

## ✨ Core Features

### 🌍 Location Discovery
- GPS-based location detection
- Real-time exploration tracking
- Location rarity classification
- Community discovery sharing

### 🎨 NFT Generation
- Automatic NFT creation from locations
- Unique metadata generation
- Blockchain integration (Ethereum)
- Rarity-based attributes

### 👥 Community Features
- Explorer leaderboards
- Achievement system
- Social sharing
- Community challenges

### 🔐 Wallet Integration
- Web3 wallet support
- Secure authentication
- Transaction history
- NFT ownership verification

## 🛠️ Technology Stack

### Smart Contract
- **Language**: Solidity 0.8.19
- **Framework**: Hardhat
- **Testing**: Chai + Ethers.js
- **Networks**: Ethereum, Polygon, Testnets

### Website
- **Backend**: Flask (Python)
- **Frontend**: HTML + Tailwind CSS
- **Database**: Firebase Firestore
- **Authentication**: Firebase Auth
- **Hosting**: Firebase Hosting

### iOS App
- **Framework**: SwiftUI
- **Language**: Swift
- **Backend**: FastAPI (Python)
- **Database**: Firebase Firestore
- **Authentication**: Firebase Auth

## 📱 Core Pages & Views

### Website
- **Landing Page**: Hero section, features, about
- **Explore**: Location discovery interface
- **Collection**: NFT gallery and management
- **Connect Wallet**: Web3 wallet integration

### iOS App
- **Explore View**: GPS location discovery
- **Collection View**: NFT management
- **Wallet View**: Wallet connection & balance
- **Device View**: Bluetooth device management

## 🔧 Configuration

### Environment Variables
```bash
# Smart Contract
PRIVATE_KEY=your_private_key
INFURA_URL=your_infura_url
ETHERSCAN_API_KEY=your_etherscan_key

# Website
FLASK_SECRET_KEY=your_secret_key
FIREBASE_API_KEY=your_firebase_key
CORS_ORIGINS=allowed_origins

# iOS Backend
FIREBASE_PROJECT_ID=exploredao
FIREBASE_STORAGE_BUCKET=exploredao.appspot.com
```

## 🧪 Testing

### Smart Contract
```bash
cd contract
npm run test
```

### Website
```bash
cd website
python -m pytest
```

### iOS App
- Use Xcode's built-in testing framework
- Test on iOS Simulator and real devices

## 📊 Project Specifications

### Smart Contract
- **Name**: ExploreDAO NFT Collection
- **Symbol**: EXPLORE
- **Total Supply**: 10,000 NFTs
- **Mint Price**: 0.01 ETH
- **Features**: Batch minting, supply management, admin controls

### Website
- **Framework**: Flask web application
- **Design**: Modern, responsive web3 aesthetic
- **Features**: User authentication, NFT gallery, community features
- **Deployment**: Firebase Hosting

### iOS App
- **Target**: iOS 17.0+
- **Architecture**: MVVM with SwiftUI
- **Features**: Location services, Bluetooth integration, NFT management
- **Backend**: FastAPI Python server

## 🗺️ Roadmap

### Phase 1: Foundation ✅
- [x] Smart contract development
- [x] Basic website
- [x] iOS app structure
- [x] Firebase integration

### Phase 2: Core Features 🚧
- [ ] Location discovery algorithm
- [ ] NFT generation system
- [ ] Wallet integration
- [ ] Community features

### Phase 3: Enhancement 📋
- [ ] Advanced rarity system
- [ ] Social features
- [ ] Mobile optimization
- [ ] Analytics dashboard

### Phase 4: Scale 🚀
- [ ] Multi-chain support
- [ ] Advanced gamification
- [ ] Enterprise partnerships
- [ ] Global expansion

## 🤝 Contributing

We welcome contributions from the community! Please see our contributing guidelines:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests
5. Submit a pull request

### Development Guidelines
- Follow existing code style
- Add comprehensive tests
- Update documentation
- Ensure all tests pass

## 🔒 Security

### Smart Contract Security
- Comprehensive testing suite
- Security audits (planned)
- Multi-signature admin controls
- Emergency pause functionality

### Application Security
- Firebase security rules
- Input validation
- CORS configuration
- Secure authentication

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- **Founding Team**: Omar Waked, Amaioru0
- **Community**: All contributors and supporters
- **Inspiration**: Pokemon Go, real-world exploration advocates
- **Technology**: Open source community

## 📞 Contact & Community

- **Website**: [https://exploredao.web.app](https://exploredao.web.app)
- **Essay**: [https://mirror.xyz/onmeta.eth/-YTdK7sAwWyc2JVzxr0RVRhPpdhpcDBsYJgPqboYCr8](https://mirror.xyz/onmeta.eth/-YTdK7sAwWyc2JVzxr0RVRhPpdhpcDBsYJgPqboYCr8)
- **Twitter**: [@explore_dao](https://x.com/explore_dao)
- **GitHub**: [https://github.com/ExploreDAO](https://github.com/ExploreDAO)
- **Email**: onmetaeth@gmail.com

---

**ExploreDAO** - Founded January 8th, 2022  
*Bridging the gap between virtual and real-world experiences through location-based NFT collection.*
