# Focus-Mode-Context-Switching-Latency-Simulator

## Overview

The Focus-Mode-Context-Switching-Latency-Simulator is a smart contract system designed to estimate and track productivity losses caused by context switching between different focus modes. By quantifying the cognitive cost of switching tasks and handling interruptions, this system helps users identify the optimal focus mode for their work patterns.

## Description

This project estimates productivity lost while switching focus modes to find the best focus mode. The system models how interruptions and context switches impact deep work sessions, providing data-driven insights into focus optimization.

## Smart Contracts

### 1. notification-gravity-well-mapper

Charts how one ping bends time around it into doomscroll orbits. This contract maps the gravitational pull of notifications and their tendency to create time-consuming interaction loops that pull users away from productive work.

**Key Features:**
- Tracks notification impact scores
- Maps doomscroll orbit patterns
- Calculates time distortion effects
- Records notification clusters and their cumulative pull

### 2. deep-work-entry-tax-collector

Levies a 23-minute toll every time you glance at a tab. Based on research showing it takes an average of 23 minutes to return to deep work after an interruption, this contract quantifies the cognitive switching cost.

**Key Features:**
- Records context switch events
- Calculates accumulated time debt
- Tracks deep work session integrity
- Measures productivity tax over time

## Technical Stack

- **Language:** Clarity
- **Platform:** Stacks Blockchain
- **Development Tool:** Clarinet
- **Testing Framework:** Vitest

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing)

### Installation

```bash
git clone https://github.com/bensmith9308-wq/Focus-Mode-Context-Switching-Latency-Simulator.git
cd Focus-Mode-Context-Switching-Latency-Simulator
npm install
```

### Running Tests

```bash
clarinet test
```

### Contract Validation

```bash
clarinet check
```

## Project Structure

```
Focus-Mode-Context-Switching-Latency-Simulator/
├── contracts/
│   ├── notification-gravity-well-mapper.clar
│   └── deep-work-entry-tax-collector.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
└── package.json
```

## Use Cases

- **Personal Productivity Tracking:** Quantify your own context-switching costs
- **Team Performance Analysis:** Understand team-wide interruption patterns
- **Focus Mode Optimization:** Data-driven selection of best work modes
- **Notification Strategy:** Optimize when and how to handle notifications

## Research Foundation

This system is based on research into cognitive switching costs, including:
- The 23-minute rule for returning to deep work after interruptions
- Notification cascade effects and attention residue
- Time perception distortion during context switches

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for bugs and feature requests.

## License

MIT License

## Contact

For questions or feedback, please open an issue on GitHub.
