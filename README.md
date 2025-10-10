# 🎓 Scholarship Fund DAO

A decentralized autonomous organization for managing scholarship applications and disbursements on the Stacks blockchain.

## 📋 Overview

This smart contract enables a community-driven scholarship program where:
- 📝 Students submit scholarship applications
- 🗳️ DAO members vote on applications
- 💰 Funds are automatically disbursed to approved students
- 🏛️ Transparent governance through blockchain voting

## ✨ Features

- **📊 Democratic Voting**: DAO members vote to approve/reject applications
- **⏰ Time-bound Voting**: 144 blocks (~24 hours) voting period per application
- **🔒 Secure Fund Management**: Funds locked in contract until disbursement
- **👥 Member Management**: Owner can add/remove DAO members
- **📈 Transparent Tracking**: All applications and votes recorded on-chain

## 🚀 Usage

### For Students

#### Apply for Scholarship
```clarity
(contract-call? .Scholarship-Fund-DAO apply-for-scholarship amount "Description of need")
```

#### Check Application Status
```clarity
(contract-call? .Scholarship-Fund-DAO get-student-application 'SP1...)
```

### For DAO Members

#### Vote on Application
```clarity
;; Vote for approval (true) or rejection (false)
(contract-call? .Scholarship-Fund-DAO vote application-id true)
```

#### Check if Already Voted
```clarity
(contract-call? .Scholarship-Fund-DAO has-voted application-id 'SP1...)
```

### For Contract Owner

#### Add DAO Member
```clarity
(contract-call? .Scholarship-Fund-DAO add-member 'SP1...)
```

#### Deposit Funds
```clarity
(contract-call? .Scholarship-Fund-DAO deposit-funds)
```

#### Finalize Application
```clarity
(contract-call? .Scholarship-Fund-DAO finalize-application application-id)
```

## 📚 Contract Functions

### Public Functions

| Function | Description | Access |
|----------|-------------|---------|
| `apply-for-scholarship` | Submit new scholarship application | Students |
| `vote` | Vote on pending applications | DAO Members |
| `add-member` | Add new DAO member | Owner Only |
| `remove-member` | Remove DAO member | Owner Only |
| `deposit-funds` | Add funds to scholarship pool | Anyone |
| `finalize-application` | Process completed votes | Owner Only |
| `withdraw-funds` | Withdraw unused funds | Owner Only |

### Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-application` | Retrieve application details |
| `get-student-application` | Get student's application ID |
| `has-voted` | Check if member voted on application |
| `is-dao-member` | Verify DAO membership status |
| `get-total-funds` | Current fund balance |
| `get-member-count` | Number of active members |

## 🏗️ Application Workflow

1. **📝 Student applies** with amount and description
2. **⏱️ Voting period starts** (144 blocks)
3. **🗳️ DAO members vote** for or against
4. **⚖️ Owner finalizes** after voting period
5. **💸 Funds disbursed** if approved (>50% support + quorum)

## 🔧 Development

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet)
- Node.js (optional, for testing)

### Setup
```bash
clarinet check
clarinet test
```

### Testing
```bash
clarinet console
```

## 📊 Voting Rules

- **Quorum**: Minimum 50% of members must vote
- **Approval**: More votes for than against required
- **Time Limit**: 144 blocks (~24 hours) per application
- **One Vote**: Each member can vote once per application

## 🔐 Security Features

- ✅ Owner-only administrative functions
- ✅ Member verification for voting
- ✅ Prevents double voting
- ✅ Time-bound voting periods
- ✅ Fund balance validation
- ✅ One application per student limit

## 💡 Error Codes

| Code | Description |
|------|-------------|
| `u100` | Owner only function |
| `u101` | Application not found |
| `u102` | Already voted |
| `u103` | Not a DAO member |
| `u104` | Insufficient funds |
| `u105` | Invalid amount |
| `u106` | Already applied |
| `u107` | Voting period ended |
| `u108` | Voting still active |

## 📄 License

This project is open source and available under the [MIT License](LICENSE).

---

Built with ❤️ on Stacks blockchain
