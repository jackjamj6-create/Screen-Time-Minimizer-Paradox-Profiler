# Screen-Time-Minimizer-Paradox-Profiler

A blockchain-based system that studies how tracking screen time becomes... more screen time.

## Overview

The Screen-Time-Minimizer-Paradox-Profiler is a decentralized smart contract system built on the Stacks blockchain using Clarity. This project ironically explores the paradox of digital wellness tools: the more we try to minimize screen time by tracking it, the more time we spend on screens managing those very tools.

## The Paradox

Modern productivity and wellness apps promise to help us reclaim our time, but they often create a meta-layer of screen interaction that compounds the problem they aim to solve. This system provides transparent, immutable tracking of these paradoxical behaviors.

## Core Concepts

### 1. Doomscroll Feedback Loop Detection
Identifies when "just checking" social media or news feeds morphs into hours-long browsing sessions. The system tracks session patterns, timestamps, and behavioral markers that indicate the transition from intentional use to compulsive consumption.

### 2. Productivity App Overhead Ratio
Quantifies the time spent managing productivity tools versus actually doing productive work. This metric reveals whether your productivity stack is actually making you productive or just making you busy with busywork.

## Smart Contracts

This project consists of two primary smart contracts:

### doomscroll-feedback-loop-detector
- Tracks user session data and browsing patterns
- Detects transition points from intentional to compulsive usage
- Records "just checking" events and their actual durations
- Provides immutable records of doomscroll incidents
- Calculates severity scores based on duration and frequency

### productivity-app-overhead-ratio
- Monitors time spent in productivity applications
- Tracks actual productive output vs. management time
- Calculates overhead ratios for different productivity tools
- Identifies tool-switching patterns and context-switching costs
- Provides transparency on true productivity costs

## Features

- **Decentralized Tracking**: All data stored on blockchain for transparency and immutability
- **Privacy-Focused**: User-controlled data with blockchain-level security
- **Behavioral Analytics**: Pattern recognition for screen time behaviors
- **Paradox Quantification**: Metrics that reveal the irony of digital wellness tools
- **Historical Records**: Permanent on-chain history of usage patterns

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Tool**: Clarinet
- **Testing Framework**: Clarinet built-in testing

## Project Structure

```
Screen-Time-Minimizer-Paradox-Profiler/
├── contracts/
│   ├── doomscroll-feedback-loop-detector.clar
│   └── productivity-app-overhead-ratio.clar
├── tests/
│   ├── doomscroll-feedback-loop-detector_test.ts
│   └── productivity-app-overhead-ratio_test.ts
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

- [Clarinet](https://docs.hiro.so/clarinet/getting-started) installed
- Node.js and npm (for testing)
- Basic understanding of Clarity and Stacks blockchain

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Screen-Time-Minimizer-Paradox-Profiler

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Development Workflow

1. **Contract Development**: Edit contracts in the `contracts/` directory
2. **Syntax Validation**: Run `clarinet check` to validate Clarity syntax
3. **Testing**: Write and run tests using `clarinet test`
4. **Deployment**: Configure network settings and deploy using Clarinet

## Usage Examples

### Recording a Doomscroll Event

```clarity
(contract-call? .doomscroll-feedback-loop-detector record-session
  "social-media"
  u5
  u180
  true)
```

### Calculating Productivity Overhead

```clarity
(contract-call? .productivity-app-overhead-ratio calculate-overhead
  "task-manager"
  u45
  u120)
```

## The Meta-Irony

This project itself is a productivity tool that requires screen time to set up, configure, and monitor. By using this system, you're participating in the very paradox it aims to study. The blockchain ensures this irony is permanently recorded.

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure `clarinet check` passes
5. Submit a pull request

## License

MIT License - feel free to use this project to explore your own screen time paradoxes.

## Acknowledgments

Built with irony, awareness, and a touch of digital wellness humor. Special thanks to everyone who has ever spent 30 minutes configuring a productivity app to save 5 minutes of work.

## Resources

- [Clarity Language Reference](https://docs.stacks.co/clarity)
- [Clarinet Documentation](https://docs.hiro.so/clarinet)
- [Stacks Blockchain](https://www.stacks.co/)

---

*"The first rule of productivity tools is that you must spend time learning productivity tools."*
