# Decentralized API Marketplace

A comprehensive smart contract built on the Stacks blockchain that enables developers to monetize their APIs through a decentralized marketplace with subscription management, usage tracking, and automated payments.

## 🚀 Features

### Core Functionality
- **API Service Registration**: Developers can register and list their APIs with detailed metadata
- **Flexible Pricing Models**: Support for per-call, subscription-based, and tiered pricing
- **Subscription Management**: Monthly, yearly, and lifetime subscription options
- **Usage Tracking**: Real-time monitoring of API calls and usage analytics
- **Revenue Distribution**: Automated revenue sharing between providers and platform
- **Rating & Reviews**: Community-driven API quality assessment

### Advanced Features
- **API Key Management**: Secure authentication system for API access
- **Auto-renewal**: Automatic subscription renewals for seamless service
- **Provider Analytics**: Comprehensive statistics for API providers
- **Category System**: Organized API discovery through predefined categories
- **Marketplace Fees**: Configurable platform fee structure (default 2.5%)

## 📋 Contract Overview

### Constants
- `CONTRACT-OWNER`: The deployer of the contract with administrative privileges
- `ERR-*`: Standardized error codes for various failure scenarios
- Default marketplace fee: 2.5% (250 basis points)

### Data Structures

#### API Services
Each registered API contains:
- Basic information (name, description, endpoint URL)
- Provider details and category
- Pricing model and rates
- Performance metrics (subscribers, revenue, ratings)
- Status and timestamps

#### Subscriptions
Subscription records track:
- API and subscriber relationship
- Subscription type and duration
- Usage limits and remaining calls
- Payment information and auto-renewal settings

#### Analytics & Statistics
- Daily usage analytics per API
- Provider performance metrics
- User API key management
- Revenue tracking and withdrawals

## 🔧 Installation & Deployment

### Prerequisites
- Stacks blockchain testnet/mainnet access
- Clarity CLI for contract deployment
- STX tokens for transactions

### Deployment Steps
1. Clone or download the contract file
2. Deploy using Clarity CLI:
```bash
clarity-cli deploy --contract-name api-marketplace --clarity-version 2
```

## 📚 Usage Guide

### For API Providers

#### 1. Register Your API
```clarity
(contract-call? .api-marketplace register-api-service
  "Weather API"                    ;; name
  u"Real-time weather data"        ;; description  
  "https://api.weather.com/v1"     ;; endpoint-url
  "data-analytics"                 ;; category
  "subscription"                   ;; pricing-model
  u0                              ;; price-per-call (0 for subscription model)
  u1000000                        ;; monthly-price (1 STX in microSTX)
  u1000                           ;; rate-limit (calls per minute)
)
```

#### 2. Update Your API
```clarity
(contract-call? .api-marketplace update-api-service
  u1                              ;; api-id
  "Updated Weather API"           ;; name
  u"Enhanced weather data with forecasts"  ;; description
  "https://api.weather.com/v2"    ;; endpoint-url
  u1500000                        ;; monthly-price
  u2000                           ;; rate-limit
  true                            ;; is-active
)
```

#### 3. Withdraw Earnings
```clarity
(contract-call? .api-marketplace withdraw-earnings)
```

### For API Consumers

#### 1. Subscribe to an API
```clarity
(contract-call? .api-marketplace subscribe-to-api
  u1            ;; api-id
  "monthly"     ;; subscription-type
  true          ;; auto-renew
)
```

#### 2. Make API Calls
```clarity
(contract-call? .api-marketplace make-api-call
  u1                                    ;; api-id
  u"GET /weather?city=NewYork"          ;; call-data
)
```

#### 3. Rate and Review APIs
```clarity
(contract-call? .api-marketplace rate-api
  u1                                    ;; api-id
  u450                                  ;; rating (4.5 stars = 450)
  u"Excellent weather data accuracy!"   ;; review-text
)
```

### Query Functions

#### Check API Service Details
```clarity
(contract-call? .api-marketplace get-api-service u1)
```

#### Verify Subscription Status
```clarity
(contract-call? .api-marketplace has-active-subscription 'SP1ABC... u1)
```

#### Get Provider Statistics
```clarity
(contract-call? .api-marketplace get-provider-stats 'SP1DEF...)
```

## 💰 Pricing & Economics

### Subscription Types
- **Monthly**: Standard 30-day access (43,200 blocks ≈ 30 days)
- **Yearly**: 12-month access with 2-month discount (10x monthly price)
- **Lifetime**: Permanent access (50x monthly price)

### Call Allowances
- **Monthly**: 10,000 API calls
- **Yearly**: 120,000 API calls  
- **Lifetime**: 999,999 API calls (effectively unlimited)

### Fee Structure
- **Marketplace Fee**: 2.5% of all subscription payments
- **Provider Revenue**: 97.5% of subscription payments
- **Configurable**: Admin can adjust marketplace fee (max 10%)

## 🏷️ API Categories

The marketplace includes pre-configured categories:
- **data-analytics**: Data processing and analytics APIs
- **ai-ml**: Artificial Intelligence and Machine Learning APIs  
- **blockchain**: Blockchain and cryptocurrency APIs
- **social-media**: Social media integration APIs
- **finance**: Financial data and services APIs
- **communication**: Messaging and communication APIs
- **iot**: Internet of Things device APIs

## 🔐 Security Features

### Authentication
- Unique API keys generated per user-API combination
- Key hashing for secure storage
- Usage tracking per API key

### Access Control
- Provider-only functions for API management
- Admin-only functions for platform configuration
- Subscription validation for API access

### Error Handling
Comprehensive error codes for:
- Unauthorized access attempts
- Invalid input validation
- Insufficient balances
- Expired subscriptions
- API availability issues

## 📊 Analytics & Monitoring

### Usage Analytics
- Daily call volume tracking
- Unique user metrics
- Revenue analytics per API
- Provider performance statistics

### Rating System
- 5-star rating system (stored as 100-500 for precision)
- Written reviews with timestamp tracking
- Automatic average rating calculations
- Provider credibility scoring

## 🛠️ Administrative Functions

### Platform Management
```clarity
;; Set marketplace fee rate (admin only)
(contract-call? .api-marketplace set-marketplace-fee-rate u300) ;; 3%

;; Create new API category (admin only)
(contract-call? .api-marketplace create-api-category 
  "gaming" 
  u"Gaming and entertainment APIs"
)
```

### Revenue Management
- Platform revenue tracking
- Provider withdrawal system
- Automated fee distribution
- Withdrawal history logging

## 🚨 Error Codes

| Code | Error | Description |
|------|-------|-------------|
| 100 | ERR-UNAUTHORIZED | Caller lacks required permissions |
| 101 | ERR-API-NOT-FOUND | Requested API does not exist |
| 102 | ERR-INVALID-INPUT | Invalid parameters provided |
| 103 | ERR-INSUFFICIENT-BALANCE | Insufficient funds for operation |
| 104 | ERR-SUBSCRIPTION-NOT-FOUND | Subscription record not found |
| 105 | ERR-SUBSCRIPTION-EXPIRED | Subscription has expired |
| 106 | ERR-ALREADY-SUBSCRIBED | User already has active subscription |
| 107 | ERR-API-NOT-ACTIVE | API service is inactive |
| 108 | ERR-INVALID-PRICING | Invalid pricing model configuration |
| 109 | ERR-WITHDRAWAL-FAILED | Earnings withdrawal failed |

## 🎯 Use Cases

### For Developers
- **Monetize existing APIs**: Convert internal APIs into revenue streams
- **Global reach**: Access worldwide customer base through blockchain
- **Automated payments**: Receive payments automatically via smart contracts
- **Usage insights**: Detailed analytics on API usage patterns

### For Businesses
- **API discovery**: Find specialized APIs for business needs
- **Transparent pricing**: Clear, upfront pricing with no hidden fees
- **Reliable billing**: Blockchain-based automatic subscription management
- **Quality assurance**: Community-driven ratings and reviews

### For Enterprises
- **Vendor management**: Centralized API subscription management
- **Cost optimization**: Flexible subscription models to match usage
- **Integration ready**: Standard authentication and access patterns
- **Compliance**: Immutable transaction and usage records

## 🔮 Future Enhancements

Potential improvements for future versions:
- Multi-token payment support
- Dynamic pricing based on demand
- API composition and bundling
- Enhanced analytics dashboard
- Integration with external API gateways
- Dispute resolution mechanism
- Referral and affiliate programs

## 📄 License

This smart contract is provided as-is for educational and development purposes. Please review and test thoroughly before deploying to mainnet.

## 🤝 Contributing

Contributions are welcome! Please ensure:
- Code follows Clarity best practices
- All functions include proper error handling
- Test coverage for new features
- Documentation updates for API changes

## 📞 Support

For technical support or questions:
- Review the error codes section for common issues
- Check function documentation for parameter requirements
- Ensure sufficient STX balance for transaction fees
- Verify API and subscription IDs exist before calling functions