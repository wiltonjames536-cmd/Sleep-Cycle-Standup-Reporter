# Sleep-Cycle-Standup-Reporter

Daily standups where everyone reports blockers like 'pillow gravity'.

## Overview

The Sleep-Cycle-Standup-Reporter is a blockchain-based system designed to track and manage daily standup meetings with a humorous twist on common productivity blockers. This smart contract implementation provides a decentralized way to facilitate retrospectives and manage alarm escalations.

## System Architecture

This project consists of two core smart contracts:

### 1. Snooze-Retrospective-Facilitator
Captures root causes like 'warm blanket' with action items no one does. This contract enables teams to:
- Record retrospective sessions
- Document blockers and their root causes
- Track action items (even if they're never completed)
- Maintain historical records of past retrospectives

### 2. Alarm-Escalation-Operator
Retries alerting with increasing shame until headphones are removed. This contract manages:
- Alert escalation levels
- Retry mechanisms with increasing intensity
- Shame metrics for persistent snoozers
- Notification tracking and acknowledgment

## Technology Stack

- **Blockchain Platform**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Version Control**: Git

## Features

- Decentralized standup reporting
- Immutable blocker tracking
- Escalating alarm systems
- Retrospective facilitation
- Action item management
- Transparent accountability

## Getting Started

### Prerequisites

- Clarinet installed
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Sleep-Cycle-Standup-Reporter

# Install dependencies
npm install

# Check contracts
clarinet check
```

## Contract Structure

```
contracts/
├── snooze-retrospective-facilitator.clar
└── alarm-escalation-operator.clar
```

## Testing

Run tests using:

```bash
clarinet test
```

## Development

This project follows a standard Git workflow:
- `main` branch: Production-ready code
- `development` branch: Active development

## Contributing

1. Fork the repository
2. Create your feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## License

MIT License

## Contact

For questions or suggestions, please open an issue on GitHub.

---

*Because even blockchain can't solve the snooze button problem.*
