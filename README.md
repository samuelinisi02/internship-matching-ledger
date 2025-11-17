# Internship Matching Ledger

A decentralized matching system for pairing students with internships based on verified skills, built on the Stacks blockchain using Clarity smart contracts.

## Overview

The Internship Matching Ledger revolutionizes how students connect with internship opportunities by creating a transparent, skill-based matching system on the blockchain. Students build verifiable skill profiles, companies post internship requirements, and an intelligent matching engine pairs them based on validated competencies.

## Features

### Skill Registry
- **Verified Skills**: Students can register and verify their skills on-chain
- **Achievement Tracking**: Record certifications, projects, and accomplishments
- **Endorsements**: Professors and mentors can endorse student skills
- **Skill Levels**: Track proficiency from beginner to expert
- **Immutable Records**: All skills and achievements are permanently recorded

### Matching Engine
- **Intelligent Matching**: Algorithm matches students with suitable internships
- **Requirement Matching**: Compares student skills against company requirements
- **Score-Based Ranking**: Generates match scores for better placement
- **Multi-Criteria Evaluation**: Considers skills, experience, and preferences
- **Real-Time Updates**: Instant notification when matches are found

## Smart Contracts

### 1. skill-registry
Manages student skill profiles and verification:
- Registers new skills for students
- Tracks skill proficiency levels
- Handles skill endorsements
- Maintains achievement records
- Provides skill verification status

### 2. match-engine
Pairs students with internship opportunities:
- Matches students to internships
- Calculates compatibility scores
- Manages internship listings
- Tracks match history
- Handles acceptance/rejection workflow

## Use Cases

- **Student Profiles**: Students build comprehensive skill portfolios
- **Company Postings**: Companies list internship requirements and preferences
- **Automated Matching**: System finds best-fit candidates automatically
- **Transparent Selection**: Blockchain provides verifiable, bias-free matching
- **Career Development**: Students track skill growth over time
- **Alumni Network**: Past interns can verify and endorse future candidates

## Benefits

### For Students
- Build verifiable skill credentials
- Get matched with relevant opportunities
- Track professional development
- Increase visibility to employers
- Secure blockchain-verified achievements

### For Companies
- Access pre-verified candidate pools
- Reduce recruitment time and costs
- Find candidates with exact skill matches
- Transparent and auditable hiring process
- Build long-term talent pipelines

### For Universities
- Monitor student placement success
- Verify industry skill alignment
- Track program effectiveness
- Strengthen industry partnerships
- Provide career services at scale

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Tool**: Clarinet
- **Network**: Deployable to Testnet/Mainnet

## Getting Started

### Prerequisites
- Clarinet installed
- Node.js and npm
- Stacks wallet

### Installation

```bash
# Clone the repository
git clone https://github.com/samuelinisi02/internship-matching-ledger.git

# Navigate to project directory
cd internship-matching-ledger

# Install dependencies
npm install

# Check contracts
clarinet check
```

### Running Tests

```bash
# Run all tests
npm test

# Run specific contract tests
clarinet test
```

## Contract Architecture

```
internship-matching-ledger/
├── contracts/
│   ├── skill-registry.clar
│   └── match-engine.clar
├── tests/
│   ├── skill-registry.test.ts
│   └── match-engine.test.ts
└── settings/
    ├── Devnet.toml
    ├── Testnet.toml
    └── Mainnet.toml
```

## Data Model

### Student Profile
- Principal address (unique ID)
- Registered skills with proficiency levels
- Endorsement count per skill
- Match history
- Achievements and certifications

### Internship Listing
- Company information
- Required skills and minimum levels
- Position details
- Duration and compensation
- Application deadline

### Match Record
- Student-internship pairing
- Match score/compatibility rating
- Match timestamp
- Status (pending, accepted, rejected, completed)

## Security Considerations

- **Identity Verification**: All participants verified on-chain
- **Data Privacy**: Sensitive data stored off-chain, only hashes on-chain
- **Endorsement Validity**: Only authorized endorsers can verify skills
- **Immutable Records**: Achievements and matches permanently recorded
- **Access Control**: Role-based permissions for different user types

## Roadmap

- [x] Core skill registry functionality
- [x] Basic matching engine
- [ ] Advanced matching algorithms with ML integration
- [ ] Reputation system for companies and students
- [ ] Integration with LinkedIn and other professional networks
- [ ] Mobile application
- [ ] Analytics dashboard for universities
- [ ] Multi-university consortium support

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT License

## Contact

For questions or support, please open an issue in the GitHub repository.

## Acknowledgments

Built with Clarity and Clarinet for the Stacks blockchain ecosystem, empowering the future of decentralized career development.
