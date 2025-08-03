# EchoShare Smart Contract

A decentralized message sharing and echoing platform built on the Stacks blockchain using Clarity smart contract language. EchoShare enables users to share messages, echo (reshare) content from others, build reputation, and tip content creators with STX tokens.

## Overview

EchoShare is inspired by social media platforms but built with Web3 principles in mind. It leverages the Stacks blockchain to provide:

- **Decentralized messaging** without central authority
- **Immutable content** stored on blockchain
- **Cryptocurrency incentives** through tipping mechanism
- **Reputation system** based on community engagement
- **Transparent operations** through open-source smart contract

## Features

### Core Functionality

- **Message Sharing**: Post messages up to 280 characters
- **Echo System**: Reshare messages from other users (similar to retweeting)
- **Tipping Mechanism**: Send STX tokens to reward content creators
- **User Profiles**: Track statistics and build reputation
- **Anti-Spam Protection**: Prevent duplicate echoes and self-echoing

### User Statistics

- **Message Count**: Number of original messages posted
- **Echo Count**: Number of messages echoed by user
- **Reputation Score**: Earned when others echo your messages
- **Tips Received**: Total STX tokens received from tips

## Contract Architecture

### Data Structures

#### Messages
```clarity
{
  author: principal,
  content: (string-ascii 280),
  timestamp: uint,
  echo-count: uint,
  tip-amount: uint
}
```

#### User Profiles
```clarity
{
  message-count: uint,
  echo-count: uint,
  reputation: uint,
  total-tips-received: uint
}
```

#### Echoes
```clarity
{
  timestamp: uint
}
```

### Constants

- `MAX-MESSAGE-LENGTH`: 280 characters
- `DEFAULT-PLATFORM-FEE`: 0.1% (1000 out of 1,000,000)
- `MAX-PLATFORM-FEE`: 5% (50,000 out of 1,000,000)

## Installation & Deployment

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for frontend integration)
- Stacks wallet (Hiro Wallet recommended)

### Deployment Steps

1. **Clone the repository**
```bash
git clone https://github.com/your-repo/echoshare
cd echoshare
```

2. **Initialize Clarinet project**
```bash
clarinet new echoshare-project
cd echoshare-project
```

3. **Add the contract**
```bash
# Copy the contract file to contracts/echoshare.clar
cp ../echoshare.clar contracts/
```

4. **Test the contract**
```bash
clarinet test
```

5. **Deploy to testnet**
```bash
clarinet deploy --network testnet
```

6. **Deploy to mainnet**
```bash
clarinet deploy --network mainnet
```

## Usage

### Sharing a Message

```clarity
(contract-call? .echoshare share-message "Hello, decentralized world!")
```

### Echoing a Message

```clarity
(contract-call? .echoshare echo-message u1)
```

### Tipping a Message Author

```clarity
(contract-call? .echoshare tip-message u1 u1000000) ;; Tip 1 STX (1,000,000 microSTX)
```

### Querying User Profile

```clarity
(contract-call? .echoshare get-user-profile 'SP1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE)
```

## API Reference

### Public Functions

#### `share-message`
**Purpose**: Post a new message to the platform
**Parameters**: 
- `content` (string-ascii 280): Message content
**Returns**: `(response uint uint)` - Message ID on success
**Example**:
```clarity
(share-message "This is my first message on EchoShare!")
```

#### `echo-message`
**Purpose**: Reshare an existing message
**Parameters**:
- `message-id` (uint): ID of the message to echo
**Returns**: `(response bool uint)` - Success boolean
**Restrictions**: Cannot echo own messages or already echoed messages
**Example**:
```clarity
(echo-message u5)
```

#### `tip-message`
**Purpose**: Send STX tip to message author
**Parameters**:
- `message-id` (uint): Target message ID
- `amount` (uint): Tip amount in microSTX
**Returns**: `(response bool uint)` - Success boolean
**Example**:
```clarity
(tip-message u3 u500000) ;; Tip 0.5 STX
```

#### `set-platform-fee`
**Purpose**: Update platform fee (admin only)
**Parameters**:
- `new-fee` (uint): New fee in basis points (max 50,000 = 5%)
**Returns**: `(response bool uint)` - Success boolean
**Authorization**: Contract owner only

### Read-Only Functions

#### `get-message`
**Purpose**: Retrieve message details
**Parameters**:
- `message-id` (uint): Message identifier
**Returns**: `(optional message-data)` - Message data or none
**Example**:
```clarity
(get-message u1)
```

#### `get-user-profile`
**Purpose**: Get user statistics and profile
**Parameters**:
- `user` (principal): User's principal address
**Returns**: User profile data
**Example**:
```clarity
(get-user-profile 'SP1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE)
```

#### `has-echoed`
**Purpose**: Check if user has echoed a specific message
**Parameters**:
- `message-id` (uint): Message ID
- `user` (principal): User's address
**Returns**: `bool` - True if user has echoed the message

#### `get-user-echo`
**Purpose**: Get specific echo from user's history
**Parameters**:
- `user` (principal): User's address
- `echo-index` (uint): Index in user's echo list
**Returns**: `(optional echo-data)` - Echo data or none

#### `get-user-echo-count`
**Purpose**: Get total number of echoes by user
**Parameters**:
- `user` (principal): User's address
**Returns**: `uint` - Total echo count

#### `get-message-counter`
**Purpose**: Get the current message counter
**Returns**: `uint` - Total number of messages posted

#### `get-platform-fee`
**Purpose**: Get current platform fee percentage
**Returns**: `uint` - Fee in basis points

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u401 | `ERR-NOT-AUTHORIZED` | User lacks required permissions |
| u404 | `ERR-MESSAGE-NOT-FOUND` | Requested message doesn't exist |
| u400 | `ERR-INVALID-MESSAGE` | Invalid message content or parameters |
| u409 | `ERR-ALREADY-ECHOED` | User has already echoed this message |
| u403 | `ERR-SELF-ECHO` | User attempted to echo their own message |

## Security Considerations

### Access Control
- Only contract owner can modify platform fee
- Users can only echo messages they haven't echoed before
- Self-echoing is prevented to avoid reputation manipulation

### Input Validation
- Message content limited to 280 characters
- Platform fee capped at 5% maximum
- Tip amounts must be greater than zero

### Economic Security
- Platform fee prevents spam through small cost
- Tipping provides positive incentives for quality content
- Reputation system rewards engaging content

### Data Integrity
- All messages are immutable once posted
- Echo relationships are permanently recorded
- User statistics are automatically maintained

## Gas Optimization

The contract is optimized for gas efficiency through:

- **Efficient data structures**: Using maps with composite keys
- **Minimal storage operations**: Batching updates where possible
- **Read-only functions**: Extensive use for data queries
- **Default values**: Reducing storage for new users

## Integration Examples

### Frontend Integration (JavaScript)

```javascript
import { openContractCall } from '@stacks/connect';

// Share a message
const shareMessage = async (message) => {
  const functionArgs = [stringAsciiCV(message)];
  
  await openContractCall({
    contractAddress: 'SP...',
    contractName: 'echoshare',
    functionName: 'share-message',
    functionArgs,
    network: 'mainnet'
  });
};

// Echo a message
const echoMessage = async (messageId) => {
  const functionArgs = [uintCV(messageId)];
  
  await openContractCall({
    contractAddress: 'SP...',
    contractName: 'echoshare',
    functionName: 'echo-message',
    functionArgs,
    network: 'mainnet'
  });
};
```

## Roadmap

### Phase 1 (Current)
- ✅ Basic message sharing
- ✅ Echo functionality
- ✅ Tipping system
- ✅ User profiles and reputation

### Phase 2 (Planned)
- 🔄 Message threading and replies
- 🔄 Content moderation features
- 🔄 Advanced search and filtering
- 🔄 User following system

### Phase 3 (Future)
- 📋 NFT integration for profile pictures
- 📋 Governance token for platform decisions
- 📋 Content monetization features
- 📋 Cross-chain compatibility

## Contributing

We welcome contributions to EchoShare! Please follow these steps:

1. **Fork the repository**
2. **Create a feature branch**
   ```bash
   git checkout -b feature/your-feature-name
   ```
3. **Write tests** for your changes
4. **Submit a pull request** with detailed description

### Development Guidelines

- Follow Clarity best practices
- Include comprehensive tests
- Update documentation for API changes
- Ensure gas efficiency optimization

### Testing

```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/echoshare_test.ts

# Check contract analysis
clarinet check
```

## Community

- **Discord**: [Join our community](https://discord.gg/echoshare)
- **Twitter**: [@EchoShareWeb3](https://twitter.com/echoshareweb3)
- **Documentation**: [Full docs](https://docs.echoshare.xyz)
- **Bug Reports**: [GitHub Issues](https://github.com/echoshare/issues)

## FAQ

**Q: What happens to my STX when I tip?**
A: The tip amount minus platform fee (0.1%) goes directly to the message author. The platform fee goes to the contract owner for maintenance.

**Q: Can I delete my messages?**
A: No, messages are immutable once posted to maintain data integrity and prevent censorship.

**Q: How is reputation calculated?**
A: Reputation increases by 1 point each time someone echoes your message.

**Q: Is there a limit to how many messages I can post?**
A: No posting limits, but each transaction requires gas fees.

**Q: Can I tip my own messages?**
A: No, self-tipping is prevented to avoid reputation manipulation.