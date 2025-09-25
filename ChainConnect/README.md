# ChainConnect 🔗

A decentralized social network smart contract built on Stacks blockchain, where user reputation is tied to blockchain activity and community engagement.

## Overview

ChainConnect enables users to build their reputation through meaningful blockchain interactions, creating posts, connecting with other users, and receiving tips in STX tokens. The platform calculates reputation scores based on various factors including post engagement, network connections, tips received, and STX balance.

## Features

### Core Functionality
- **User Registration**: Join the network with a unique handle and profile bio
- **Post Creation**: Share messages up to 2000 characters
- **User Connections**: Build your network by connecting with other users
- **Post Engagement**: Like posts from other creators
- **STX Tipping**: Reward quality content creators with STX tokens
- **Reputation System**: Dynamic scoring based on activity and engagement

### Reputation Algorithm
User reputation scores are calculated using:
- **Posts Activity**: 10 points per post created
- **Network Effect**: 5 points per connection (follower)
- **Economic Value**: Points based on tips received (1 point per 1 STX)
- **Stake Weight**: Points based on STX balance
- **Platform Tenure**: Bonus points for time active on platform

## Smart Contract Functions

### Public Functions

#### User Management
```clarity
(register-user (handle (string-ascii 50)) (profile-bio (string-utf8 500)))
```
Register a new user with handle and bio.

#### Content Creation
```clarity
(create-post (message (string-utf8 2000)))
```
Create a new post with message content.

#### Social Features
```clarity
(connect-user (user-to-connect principal))
(like-post (post-id uint))
(tip-post (post-id uint) (amount uint))
```
Connect with users, like posts, and send STX tips.

### Read-Only Functions

#### Data Retrieval
```clarity
(get-user-profile (user principal))
(get-post (post-id uint))
(get-user-metrics (user principal))
(is-connected (connector principal) (connected principal))
(has-liked-post (post-id uint) (user principal))
```

## Data Structures

### User Profile
- Handle (username)
- Profile bio
- Reputation score
- Post count
- Connection metrics
- Registration timestamp
- Verification status

### Posts
- Creator address
- Message content
- Engagement metrics (likes, shares)
- Tips received
- Creation timestamp
- Featured status

### User Metrics
- Tips sent/received
- STX balance score
- Platform activity duration

## Getting Started

### Prerequisites
- Stacks wallet
- STX tokens for gas fees and tipping
- Clarity CLI for contract deployment

### Deployment
1. Deploy the contract to Stacks blockchain
2. Initialize with desired network parameters
3. Users can begin registering and interacting

## Security Considerations

- All user interactions are validated
- Duplicate actions (double-likes, follows) are prevented
- STX transfers are atomic and secure
- User authorization checks on all mutations
- Input validation on all parameters

## Economic Model

The platform encourages quality content creation through:
- **Direct Monetization**: Creators receive STX tips directly
- **Reputation Building**: Higher reputation leads to more visibility
- **Network Effects**: Connections increase reputation scores
- **Stake-Weighted Influence**: STX holders have higher reputation
