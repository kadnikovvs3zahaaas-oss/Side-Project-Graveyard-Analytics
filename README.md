# Side Project Graveyard Analytics

## Overview

Side Project Graveyard Analytics is a blockchain-based forensic analysis system designed to track and analyze abandoned repositories and their lifecycle patterns. This smart contract platform provides data-driven insights into project abandonment velocities and permanence indices for perpetually "coming soon" pages.

## Description

Forensic analysis of abandoned repos and their last commit timestamps. This system leverages the immutability of blockchain technology to create transparent, verifiable records of project lifecycle data, helping developers and analysts understand patterns in project abandonment and sustainability.

## Smart Contracts

This project includes two core smart contracts:

### 1. Initial Commit to Abandonment Velocity

**Purpose**: Predicts project death based on README enthusiasm levels.

This contract analyzes the correlation between initial commit enthusiasm (measured through README content metrics) and project abandonment timelines. By tracking key indicators such as:
- Initial README word count and sentiment
- Commit frequency patterns
- Time between first and last significant commits
- README update frequency

The contract generates abandonment velocity scores that help predict whether a project is likely to be abandoned and estimate the timeframe.

### 2. Coming Soon Page Permanence Index

**Purpose**: Tracks landing pages that have been 'launching soon' since 2019.

This contract maintains a registry of projects with perpetual "coming soon" status, calculating permanence indices based on:
- Duration of "coming soon" status
- Number of promised launch dates vs actual launches
- Update frequency of landing page content
- External reference and social media activity

The permanence index serves as a metric for vaporware detection and helps identify projects that may never materialize.

## Technical Architecture

### Built With
- **Clarinet**: Smart contract development framework
- **Clarity**: Smart contract language for Stacks blockchain
- **Stacks Blockchain**: Layer-1 blockchain for Bitcoin

### Key Features
- On-chain data storage for repository metadata
- Timestamp-based tracking mechanisms
- Statistical analysis functions for pattern recognition
- Read-only query functions for data retrieval
- Administrative functions for data management

## Project Structure

```
Side-Project-Graveyard-Analytics/
├── contracts/
│   ├── initial-commit-to-abandonment-velocity.clar
│   └── coming-soon-page-permanence-index.clar
├── tests/
│   ├── initial-commit-to-abandonment-velocity.test.ts
│   └── coming-soon-page-permanence-index.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing)
- Git

### Installation

1. Clone the repository:
```bash
git clone https://github.com/kadnikovvs3zahaaas-oss/Side-Project-Graveyard-Analytics.git
cd Side-Project-Graveyard-Analytics
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

### Development

Run tests:
```bash
npm test
```

Check contract syntax:
```bash
clarinet check
```

Start local development environment:
```bash
clarinet integrate
```

## Usage

### Analyzing Abandonment Velocity

The Initial Commit to Abandonment Velocity contract allows you to:
- Register new repositories for tracking
- Record commit activity and README updates
- Calculate abandonment risk scores
- Query historical data for pattern analysis

### Tracking Coming Soon Pages

The Coming Soon Page Permanence Index contract enables you to:
- Register landing pages with "coming soon" status
- Update status timestamps
- Calculate permanence indices
- Query long-running vaporware projects

## Data Privacy

All data stored on-chain is public and immutable. This project is designed for aggregate analysis and does not store personal information. Repository tracking is based on public GitHub data only.

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for bugs and feature requests.

## License

MIT License - See LICENSE file for details

## Contact

GitHub: [@kadnikovvs3zahaaas-oss](https://github.com/kadnikovvs3zahaaas-oss)

## Acknowledgments

- Built with Clarinet framework by Hiro Systems
- Powered by Stacks blockchain
- Inspired by the countless side projects that never saw the light of day

---

*"In memory of all the ambitious README files that promised to change the world."*
