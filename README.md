
## Overview

This smart contract provides an immutable ledger for recording and verifying the ownership history of used electronics. By maintaining a transparent chain of custody, the system helps prevent stolen devices from being sold on secondary markets.

## Core Features

### Device Registration
- Register new electronic devices with unique serial numbers
- Record manufacturer details, model information, and initial purchase data
- Create permanent blockchain records for each device

### Ownership Transfer
- Transfer device ownership with verified consent from current owner
- Maintain complete transfer history for every device
- Timestamp all ownership changes on-chain

### Theft Reporting
- Mark devices as stolen with detailed incident reporting
- Flag prevents future transfers until resolved
- Store law enforcement reference numbers

### Verification System
- Instant lookup of device ownership status
- View complete ownership chain for any device
- Check theft status before purchasing used electronics

### Recovery Management
- Report recovered stolen devices
- Clear theft flags with proper authorization
- Update device status throughout lifecycle

## Technical Architecture

The contract maintains several key data structures:

- **Device Registry**: Core device information and current status
- **Ownership History**: Complete chain of custody records
- **Theft Reports**: Detailed theft incident tracking
- **Owner Management**: Links between principals and their devices

## Security Measures

- Only current owners can initiate transfers
- Stolen devices cannot be transferred
- All changes are permanently recorded
- Cryptographic verification of all transactions

## Use Cases

1. **Consumer Protection**: Buyers verify device history before purchase
2. **Insurance Claims**: Immutable proof of ownership for claims
3. **Law Enforcement**: Track stolen devices across jurisdictions
4. **Warranty Management**: Verify legitimate ownership for warranty claims
5. **Trade-In Programs**: Authenticate devices during trade-in processes

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for transactions

### Installation

```bash
clarinet check
clarinet test
```

### Basic Usage

1. **Register a Device**
   - Call `register-device` with serial number and device details
   - System creates permanent blockchain record

2. **Transfer Ownership**
   - Current owner calls `transfer-ownership` with new owner's address
   - Transfer is recorded in ownership history

3. **Report Theft**
   - Owner calls `report-stolen` with incident details
   - Device is flagged to prevent resale

4. **Verify Device**
   - Anyone can call `get-device-info` to check status
   - View complete ownership history with `get-ownership-history`

## Contract Functions

### Public Functions
- `register-device`: Register new device on blockchain
- `transfer-ownership`: Transfer device to new owner
- `report-stolen`: Mark device as stolen
- `report-recovered`: Clear theft flag on recovered device
- `update-device-info`: Modify device metadata

### Read-Only Functions
- `get-device-info`: Retrieve device details and status
- `get-ownership-history`: View complete transfer history
- `get-owner-devices`: List all devices owned by an address
- `is-device-stolen`: Check theft status
- `verify-ownership`: Confirm current owner

## Development

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to devnet
clarinet integrate
```

## License

MIT License

## Contributing

This project maintains high standards for code quality and security. All contributions must pass syntax validation and comprehensive testing.
