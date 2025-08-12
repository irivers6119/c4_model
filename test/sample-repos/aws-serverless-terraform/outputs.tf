output "api_gateway_url" {
  description = "URL of the API Gateway"
  value       = aws_api_gateway_stage.main.invoke_url
}

output "api_gateway_id" {
  description = "ID of the API Gateway"
  value       = aws_api_gateway_rest_api.main.id
}

output "api_gateway_stage" {
  description = "Stage name of the API Gateway"
  value       = aws_api_gateway_stage.main.stage_name
}

output "dynamodb_tables" {
  description = "DynamoDB table names and ARNs"
  value = {
    products = {
      name = aws_dynamodb_table.products.name
      arn  = aws_dynamodb_table.products.arn
    }
    orders = {
      name = aws_dynamodb_table.orders.name
      arn  = aws_dynamodb_table.orders.arn
    }
    users = {
      name = aws_dynamodb_table.users.name
      arn  = aws_dynamodb_table.users.arn
    }
  }
}

output "lambda_functions" {
  description = "Lambda function names and ARNs"
  value = {
    for k, v in aws_lambda_function.functions : k => {
      name = v.function_name
      arn  = v.arn
    }
  }
}

output "s3_buckets" {
  description = "S3 bucket names and ARNs"
  value = {
    product_images = {
      name = aws_s3_bucket.product_images.bucket
      arn  = aws_s3_bucket.product_images.arn
    }
    static_website = {
      name = aws_s3_bucket.static_website.bucket
      arn  = aws_s3_bucket.static_website.arn
    }
  }
}

output "iam_role_arn" {
  description = "ARN of the Lambda execution IAM role"
  value       = aws_iam_role.lambda_execution.arn
}

output "cloudwatch_log_groups" {
  description = "CloudWatch Log Group names"
  value = {
    api_gateway = aws_cloudwatch_log_group.api_gateway_logs.name
    lambda_logs = {
      for k, v in aws_cloudwatch_log_group.lambda_logs : k => v.name
    }
  }
}

output "region" {
  description = "AWS region"
  value       = local.region
}

output "account_id" {
  description = "AWS account ID"
  value       = local.account_id
}

output "project_info" {
  description = "Project information"
  value = {
    name        = var.project_name
    environment = var.environment
    region      = local.region
  }
}

# API Endpoints Documentation
output "api_endpoints" {
  description = "Available API endpoints"
  value = {
    base_url = aws_api_gateway_stage.main.invoke_url
    endpoints = {
      products = {
        list_products   = "GET ${aws_api_gateway_stage.main.invoke_url}/products"
        create_product  = "POST ${aws_api_gateway_stage.main.invoke_url}/products"
        update_product  = "PUT ${aws_api_gateway_stage.main.invoke_url}/products/{id}"
        delete_product  = "DELETE ${aws_api_gateway_stage.main.invoke_url}/products/{id}"
      }
      orders = {
        list_orders   = "GET ${aws_api_gateway_stage.main.invoke_url}/orders"
        create_order  = "POST ${aws_api_gateway_stage.main.invoke_url}/orders"
      }
      users = {
        signup = "POST ${aws_api_gateway_stage.main.invoke_url}/users/signup"
      }
      images = {
        upload = "POST ${aws_api_gateway_stage.main.invoke_url}/images/upload"
      }
    }
  }
}

# Resource Dependencies for Infrastructure Diagrams
output "resource_dependencies" {
  description = "Resource dependencies for infrastructure diagram generation"
  value = {
    api_gateway = {
      depends_on = ["lambda_functions"]
      integrates_with = ["products_lambda", "orders_lambda", "users_lambda", "images_lambda"]
    }
    lambda_functions = {
      depends_on = ["iam_role", "dynamodb_tables", "s3_buckets"]
      accesses = ["dynamodb", "s3", "cloudwatch"]
    }
    dynamodb_tables = {
      provides_data_to = ["lambda_functions"]
      streams_to = ["lambda_functions"]
    }
    s3_buckets = {
      stores_data_for = ["lambda_functions", "static_website"]
      serves_content_via = ["cloudfront"]
    }
    iam_role = {
      grants_permissions_to = ["lambda_functions"]
      allows_access_to = ["dynamodb", "s3", "cloudwatch"]
    }
    cloudwatch = {
      monitors = ["lambda_functions", "api_gateway", "dynamodb"]
      stores_logs_from = ["all_services"]
    }
  }
}
