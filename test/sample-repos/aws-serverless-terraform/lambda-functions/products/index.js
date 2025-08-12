const AWS = require('aws-sdk');
const dynamodb = new AWS.DynamoDB.DocumentClient();

const PRODUCTS_TABLE = process.env.PRODUCTS_TABLE;

/**
 * Product Management Lambda Function
 * Handles CRUD operations for products in DynamoDB
 * 
 * API Endpoints:
 * - GET /products - List all products with pagination
 * - GET /products/{id} - Get specific product
 * - POST /products - Create new product
 * - PUT /products/{id} - Update existing product
 * - DELETE /products/{id} - Delete product
 */

exports.handler = async (event) => {
    console.log('Event:', JSON.stringify(event, null, 2));
    
    const { httpMethod, pathParameters, queryStringParameters, body } = event;
    const productId = pathParameters?.id;
    
    try {
        let response;
        
        switch (httpMethod) {
            case 'GET':
                if (productId) {
                    response = await getProduct(productId);
                } else {
                    response = await listProducts(queryStringParameters);
                }
                break;
                
            case 'POST':
                response = await createProduct(JSON.parse(body));
                break;
                
            case 'PUT':
                response = await updateProduct(productId, JSON.parse(body));
                break;
                
            case 'DELETE':
                response = await deleteProduct(productId);
                break;
                
            default:
                response = {
                    statusCode: 405,
                    body: JSON.stringify({ error: 'Method not allowed' })
                };
        }
        
        return {
            ...response,
            headers: {
                'Content-Type': 'application/json',
                'Access-Control-Allow-Origin': '*',
                'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
                'Access-Control-Allow-Headers': 'Content-Type, Authorization'
            }
        };
        
    } catch (error) {
        console.error('Error:', error);
        return {
            statusCode: 500,
            headers: {
                'Content-Type': 'application/json',
                'Access-Control-Allow-Origin': '*'
            },
            body: JSON.stringify({ 
                error: 'Internal server error',
                message: error.message 
            })
        };
    }
};

/**
 * Get a single product by ID
 */
async function getProduct(productId) {
    const params = {
        TableName: PRODUCTS_TABLE,
        Key: { productId }
    };
    
    const result = await dynamodb.get(params).promise();
    
    if (!result.Item) {
        return {
            statusCode: 404,
            body: JSON.stringify({ error: 'Product not found' })
        };
    }
    
    return {
        statusCode: 200,
        body: JSON.stringify(result.Item)
    };
}

/**
 * List products with optional filtering and pagination
 */
async function listProducts(queryParams = {}) {
    const { categoryId, merchantId, limit = 20, lastKey } = queryParams;
    
    let params = {
        TableName: PRODUCTS_TABLE,
        Limit: parseInt(limit)
    };
    
    // Add pagination
    if (lastKey) {
        params.ExclusiveStartKey = JSON.parse(decodeURIComponent(lastKey));
    }
    
    // Filter by category using GSI
    if (categoryId) {
        params.IndexName = 'CategoryIndex';
        params.KeyConditionExpression = 'categoryId = :categoryId';
        params.ExpressionAttributeValues = {
            ':categoryId': categoryId
        };
        
        const result = await dynamodb.query(params).promise();
        return formatListResponse(result);
    }
    
    // Filter by merchant using GSI
    if (merchantId) {
        params.IndexName = 'MerchantIndex';
        params.KeyConditionExpression = 'merchantId = :merchantId';
        params.ExpressionAttributeValues = {
            ':merchantId': merchantId
        };
        
        const result = await dynamodb.query(params).promise();
        return formatListResponse(result);
    }
    
    // Default scan for all products
    const result = await dynamodb.scan(params).promise();
    return formatListResponse(result);
}

/**
 * Create a new product
 */
async function createProduct(productData) {
    const timestamp = new Date().toISOString();
    const productId = generateProductId();
    
    const product = {
        productId,
        name: productData.name,
        description: productData.description || '',
        sku: productData.sku,
        price: productData.price,
        costPrice: productData.costPrice || 0,
        categoryId: productData.categoryId,
        merchantId: productData.merchantId,
        weight: productData.weight || 0,
        dimensions: productData.dimensions || {},
        isActive: productData.isActive !== false,
        isFeatured: productData.isFeatured || false,
        createdAt: timestamp,
        updatedAt: timestamp
    };
    
    const params = {
        TableName: PRODUCTS_TABLE,
        Item: product,
        ConditionExpression: 'attribute_not_exists(productId)'
    };
    
    await dynamodb.put(params).promise();
    
    return {
        statusCode: 201,
        body: JSON.stringify(product)
    };
}

/**
 * Update an existing product
 */
async function updateProduct(productId, updates) {
    const timestamp = new Date().toISOString();
    
    // Build update expression
    const updateExpr = [];
    const exprNames = {};
    const exprValues = { ':updatedAt': timestamp };
    
    Object.keys(updates).forEach(key => {
        if (key !== 'productId' && key !== 'createdAt') {
            updateExpr.push(`#${key} = :${key}`);
            exprNames[`#${key}`] = key;
            exprValues[`:${key}`] = updates[key];
        }
    });
    
    updateExpr.push('#updatedAt = :updatedAt');
    exprNames['#updatedAt'] = 'updatedAt';
    
    const params = {
        TableName: PRODUCTS_TABLE,
        Key: { productId },
        UpdateExpression: 'SET ' + updateExpr.join(', '),
        ExpressionAttributeNames: exprNames,
        ExpressionAttributeValues: exprValues,
        ConditionExpression: 'attribute_exists(productId)',
        ReturnValues: 'ALL_NEW'
    };
    
    try {
        const result = await dynamodb.update(params).promise();
        return {
            statusCode: 200,
            body: JSON.stringify(result.Attributes)
        };
    } catch (error) {
        if (error.code === 'ConditionalCheckFailedException') {
            return {
                statusCode: 404,
                body: JSON.stringify({ error: 'Product not found' })
            };
        }
        throw error;
    }
}

/**
 * Delete a product
 */
async function deleteProduct(productId) {
    const params = {
        TableName: PRODUCTS_TABLE,
        Key: { productId },
        ConditionExpression: 'attribute_exists(productId)'
    };
    
    try {
        await dynamodb.delete(params).promise();
        return {
            statusCode: 204,
            body: ''
        };
    } catch (error) {
        if (error.code === 'ConditionalCheckFailedException') {
            return {
                statusCode: 404,
                body: JSON.stringify({ error: 'Product not found' })
            };
        }
        throw error;
    }
}

/**
 * Format list response with pagination metadata
 */
function formatListResponse(result) {
    const response = {
        items: result.Items,
        count: result.Items.length
    };
    
    if (result.LastEvaluatedKey) {
        response.lastKey = encodeURIComponent(JSON.stringify(result.LastEvaluatedKey));
    }
    
    return {
        statusCode: 200,
        body: JSON.stringify(response)
    };
}

/**
 * Generate unique product ID
 */
function generateProductId() {
    return 'prod_' + Date.now().toString(36) + Math.random().toString(36).substr(2, 9);
}
