# AWS Serverless E-commerce API

This sample repository demonstrates a serverless e-commerce API built with AWS services and managed through Terraform Infrastructure as Code (IaC).

## Architecture Overview

This serverless application implements a simple e-commerce system with the following AWS services:

### Core Services
- **API Gateway**: RESTful API endpoints for product and order management
- **Lambda Functions**: Serverless compute for business logic
- **DynamoDB**: NoSQL database for products, orders, and user data
- **S3**: Object storage for product images and static assets

### Infrastructure Components
- **Lambda Functions**:
  - Product CRUD operations (GET, POST, PUT, DELETE /products)
  - Order management (GET, POST /orders)
  - User authentication and profile management
  - Image upload and processing
  
- **DynamoDB Tables**:
  - Products table with GSI for category queries
  - Orders table with GSI for user and status queries
  - Users table for customer data
  
- **API Gateway**:
  - RESTful endpoints with Lambda proxy integration
  - CORS configuration for web clients
  - Request validation and throttling
  
- **S3 Buckets**:
  - Product images storage
  - Static website hosting for admin dashboard
  - CloudFront distribution for CDN

## File Structure

```
├── main.tf              # Main Terraform configuration
├── variables.tf         # Input variables
├── outputs.tf          # Output values
├── terraform.tfvars    # Variable values
├── modules/
│   ├── lambda/         # Lambda function modules
│   ├── dynamodb/       # DynamoDB table modules
│   ├── api-gateway/    # API Gateway module
│   └── s3/            # S3 bucket modules
├── lambda-functions/   # Lambda function source code
│   ├── products/       # Product management functions
│   ├── orders/         # Order management functions
│   ├── users/          # User management functions
│   └── images/         # Image processing functions
└── scripts/
    ├── deploy.sh       # Deployment script
    ├── destroy.sh      # Cleanup script
    └── test-api.sh     # API testing script
```

## Infrastructure Features

- **Scalability**: Auto-scaling Lambda functions and DynamoDB
- **Security**: IAM roles with least privilege access
- **Monitoring**: CloudWatch logs and metrics
- **Cost Optimization**: Pay-per-use serverless model
- **CI/CD Ready**: Terraform state management and automation

## API Endpoints

- `GET /products` - List all products
- `GET /products/{id}` - Get product by ID
- `POST /products` - Create new product
- `PUT /products/{id}` - Update product
- `DELETE /products/{id}` - Delete product
- `GET /orders` - List user orders
- `POST /orders` - Create new order
- `GET /orders/{id}` - Get order details
- `POST /users/signup` - User registration
- `POST /users/login` - User authentication
- `POST /images/upload` - Upload product image

## Deployment

```bash
# Initialize Terraform
terraform init

# Plan deployment
terraform plan

# Apply infrastructure
terraform apply

# Test API
./scripts/test-api.sh
```

## Testing ERD Generation

This repository is designed to test the ERD generation script with:
- Infrastructure-as-Code files (Terraform)
- Multiple interconnected AWS services
- Complex service relationships and dependencies
- Lambda function architectures
- Database schema definitions in DynamoDB
