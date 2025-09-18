# 🏭 Assembly Line Verification

A Stacks blockchain smart contract for recording machine logs on-chain to ensure product quality assurance. Every batch is cryptographically signed by its producing machine for complete traceability and verification.

## 🚀 Features

- **Machine Registration** 📝 - Register and manage manufacturing machines
- **Batch Creation** 📦 - Record production batches with quality metrics
- **Cryptographic Signatures** 🔐 - Each batch signed by its producing machine
- **Quality Monitoring** 📊 - Automatic quality alerts for substandard products  
- **Traceability** 🔍 - Complete audit trail from machine to final product
- **Expiry Management** ⏰ - Time-bound batch signing to prevent tampering

## 📋 Contract Overview

### Core Data Structures

- **Machines**: Registered manufacturing equipment with owners and status
- **Batches**: Production records with quality metrics and signatures
- **Quality Alerts**: Automated notifications for quality issues
- **Signatures**: Cryptographic proofs of batch authenticity

### Quality Metrics Tracked

- Quality Score (0-100) 📈
- Temperature 🌡️
- Pressure 💨  
- Humidity 💧
- Custom Metadata 📝

## 🛠️ Usage Instructions

### Register a Machine

```clarity
(contract-call? .assembly-line-verification register-machine "CNC-Machine-001" "Factory Floor A")
```

### Create a Production Batch

```clarity
(contract-call? .assembly-line-verification create-batch
  u1                           ;; machine-id
  "Widget-Type-A"             ;; product-type
  u85                         ;; quality-score (0-100)
  u250                        ;; temperature
  u1013                       ;; pressure  
  u45                         ;; humidity
  "Batch processed normally"   ;; metadata
)
```

### Sign a Batch

```clarity
(contract-call? .assembly-line-verification sign-batch
  u1                          ;; batch-id
  0x1234567890abcdef...       ;; signature (65 bytes)
)
```

### Query Functions

#### Get Machine Information
```clarity
(contract-call? .assembly-line-verification get-machine u1)
```

#### Get Batch Details
```clarity
(contract-call? .assembly-line-verification get-batch u1)
```

#### Check Quality Status
```clarity
(contract-call? .assembly-line-verification is-quality-acceptable u1)
(contract-call? .assembly-line-verification is-batch-verified u1)
```

#### Get Quality Thresholds
```clarity
(contract-call? .assembly-line-verification get-quality-thresholds)
```

## ⚙️ Admin Functions

### Set Quality Thresholds
```clarity
(contract-call? .assembly-line-verification set-quality-thresholds u70 u100)
```

### Configure Batch Expiry
```clarity
(contract-call? .assembly-line-verification set-batch-expiry u144) ;; blocks
```

## 🔒 Security Features

- **Owner-only Access** - Machines can only be controlled by their registered owners
- **Signature Verification** - Batches must be cryptographically signed
- **Time-bound Signing** - Prevents retroactive batch manipulation
- **Quality Alerts** - Automatic flagging of substandard products
- **Immutable Records** - All batch data permanently recorded on-chain

## 📊 Quality Monitoring

The system automatically generates quality alerts when:
- Quality scores fall below the minimum threshold (default: 70)
- Environmental parameters are outside normal ranges
- Batches remain unsigned past expiry time

## 🏗️ Development

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Stacks development environment

### Testing
```bash
clarinet check
clarinet test
```

### Deployment
```bash
clarinet deploy --network testnet
```

## 📈 Use Cases

- **Manufacturing Quality Control** 🏭
- **Supply Chain Verification** 🚛
- **Regulatory Compliance** 📋
- **Product Recall Management** 🚨
- **Audit Trail Creation** 📚
- **Insurance Claims** 🛡️

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

---

**Built with ❤️ for manufacturing excellence and blockchain transparency** 🌟
