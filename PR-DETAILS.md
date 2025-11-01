## Overview

This PR introduces two smart contracts that quantify and track the cognitive costs of context switching and notification interruptions. The system provides data-driven insights into focus mode optimization by modeling productivity losses from task switching.

## Contracts Added

### notification-gravity-well-mapper.clar

A 345-line Clarity contract that maps how notifications create gravitational pull effects, drawing users into doomscroll orbits and time-distortion loops.

**Core Features:**
- **Notification Impact Tracking**: Records notifications with impact scores and initial pull strength
- **Doomscroll Orbit Modeling**: Tracks users entering notification loops with increasing orbit depth
- **Gravity Well Calculations**: Dynamically calculates gravitational strength based on impact and cascade effects
- **Time Distortion Metrics**: Applies multipliers (1.1x to 5x) based on gravity well severity
- **Cluster Detection**: Groups related notifications to measure compounded pull effects
- **User Exposure Analytics**: Maintains lifetime statistics per user including resistance scores

**Key Functions:**
- `create-notification`: Initialize notification with impact parameters
- `enter-doomscroll-orbit`: Record when a user enters a notification loop
- `deepen-orbit`: Track increasing engagement depth
- `escape-orbit`: Calculate actual time lost with distortion multipliers
- `create-notification-cluster`: Group notifications with cumulative effects

### deep-work-entry-tax-collector.clar

A 401-line Clarity contract implementing the 23-minute context switching penalty based on cognitive science research.

**Core Features:**
- **Deep Work Session Management**: Start, track, and complete focused work sessions
- **Context Switch Recording**: Log each interruption with type, severity, and notes
- **Automated Tax Calculation**: Apply 23-minute base penalty with severity multipliers (1x-3x)
- **Session Quality Metrics**: Calculate integrity scores based on duration and interruptions
- **Recovery Time Modeling**: Estimate time needed to return to deep work state
- **Time Debt Tracking**: Accumulate lifetime productivity costs per user

**Key Functions:**
- `start-deep-work-session`: Initialize focused work session with planned duration
- `record-context-switch`: Log interruption with severity level (1-4)
- `end-deep-work-session`: Complete session and calculate quality metrics
- `abandon-session`: Exit session early with zero quality score

## Technical Implementation

**Data Structures:**
- Multiple maps for tracking sessions, switches, orbits, and metrics
- Comprehensive error handling with descriptive error codes
- Efficient counter management for ID generation
- User-level and global statistics aggregation

**Quality Assurance:**
- All contracts validated with `clarinet check`
- Clean Clarity syntax throughout
- Proper principal-based authorization checks
- No cross-contract dependencies or trait usage

## Testing

Both contracts include generated test scaffolding:
- `tests/notification-gravity-well-mapper.test.ts`
- `tests/deep-work-entry-tax-collector.test.ts`

## Configuration

Updated `Clarinet.toml` with both contract definitions and proper path mappings.

## Research Foundation

The 23-minute switching penalty is based on cognitive psychology research showing average recovery time to deep work after interruptions. Notification gravity modeling represents the cascading attention costs of digital interruptions.

## Lines of Code

- notification-gravity-well-mapper.clar: **345 lines**
- deep-work-entry-tax-collector.clar: **401 lines**
- **Total: 746 lines of production Clarity code**
