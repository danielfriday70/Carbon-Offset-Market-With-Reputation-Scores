# 🌱 Carbon Offset Market With Reputation Scores

A blockchain-based carbon offset marketplace that enables projects to build verifiable trust scores through delivery audits.

## 🚀 Features

- **📊 Project Registration**: Carbon offset projects can register with details and pricing
- **🛒 Offset Trading**: Users can purchase carbon offsets directly from projects
- **⭐ Reputation System**: Projects earn reputation scores based on audit success rates
- **🔍 Audit Mechanism**: Authorized auditors can verify project deliverables
- **✅ Offset Verification**: Contract owner can verify purchased offsets
- **💰 Dynamic Pricing**: Project owners can update offset prices

## 🏗️ Contract Architecture

### Core Data Structures

- **Projects**: Store project details, reputation scores, and audit history
- **Offsets**: Track purchased offsets and their verification status
- **Auditors**: Manage authorized auditors for each project
- **Reputation Scoring**: Algorithm that calculates trust scores based on audit success rates

### Reputation Scoring Algorithm

The reputation system uses a weighted algorithm:
- **80%+ success rate**: 70-85 points
- **60-79% success rate**: 50-69 points  
- **40-59% success rate**: 30-49 points
- **Below 40%**: 0-29 points

## 📋 Usage Instructions

### 1. Register a Carbon Offset Project

```clarity
(contract-call? .carbon-offset-market register-project 
  "Forest Conservation" 
  "Protecting 1000 hectares of Amazon rainforest" 
  u1000 
  u50)
```

### 2. Purchase Carbon Offsets

```clarity
(contract-call? .carbon-offset-market purchase-offsets u1 u10)
```

### 3. Add Auditor to Project

```clarity
(contract-call? .carbon-offset-market add-auditor u1 'SP1234567890)
```

### 4. Conduct Audit

```clarity
(contract-call? .carbon-offset-market conduct-audit u1 true)
```

### 5. Verify Purchased Offsets

```clarity
(contract-call? .carbon-offset-market verify-offset u1)
```

## 🔍 Read-Only Functions

### Get Project Information
```clarity
(contract-call? .carbon-offset-market get-project u1)
```

### Check Reputation Score
```clarity
(contract-call? .carbon-offset-market get-reputation-score u1)
```

### View User's Offsets
```clarity
(contract-call? .carbon-offset-market get-user-offsets 'SP1234567890)
```

## 🛡️ Security Features

- **Owner-only functions**: Critical operations restricted to contract owner
- **Authorization checks**: Only project owners can manage their projects
- **Auditor verification**: Only authorized auditors can conduct audits
- **Input validation**: All user inputs are validated for security

## 🔧 Development Setup

1. **Install Clarinet**:
   ```bash
   npm install -g @hirosystems/clarinet
   ```

2. **Deploy Contract**:
   ```bash
   clarinet deploy
   ```

3. **Run Tests**:
   ```bash
   clarinet test
   ```

## 📈 Example Workflow

1. **🌳 Project Registration**: A reforestation project registers with 1000 carbon offsets at $50 each
2. **🛒 Purchase**: User buys 10 offsets, paying 500 STX to the project
3. **👥 Auditor Assignment**: Project owner adds certified auditors
4. **🔍 Audit Process**: Auditors verify project deliverables and update reputation
5. **✅ Verification**: Contract owner verifies the purchased offsets
6. **📊 Reputation Update**: Project's trust score increases based on successful audits

## 🎯 Trust Score Benefits

- **High Reputation (80+)**: Premium pricing and increased buyer confidence
- **Medium Reputation (50-79)**: Standard market positioning
- **Low Reputation (<50)**: Requires improvement to attract buyers

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Submit a pull request

## 📄 License

This project is open source and available under the MIT License.

---

*Built with ❤️ for a sustainable future* 🌍
