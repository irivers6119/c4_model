const AWS = require('aws-sdk');
const dynamodb = new AWS.DynamoDB.DocumentClient();

const ORDERS_TABLE = process.env.ORDERS_TABLE;
const PRODUCTS_TABLE = process.env.PRODUCTS_TABLE;
const USERS_TABLE = process.env.USERS_TABLE;

/**
 * Order Management Lambda Function
 * Handles order creation and retrieval with complex business logic
 * 
 * Features:
 * - Order creation with inventory validation
 * - Multi-item order processing
 * - Tax and shipping calculation
 * - Order status management
 * - Customer order history
 */

exports.handler = async (event) => {
    console.log('Event:', JSON.stringify(event, null, 2));
    
    const { httpMethod, pathParameters, queryStringParameters, body } = event;
    const orderId = pathParameters?.id;
    
    try {
        let response;
        
        switch (httpMethod) {
            case 'GET':
                if (orderId) {
                    response = await getOrder(orderId);
                } else {
                    response = await listOrders(queryStringParameters);
                }
                break;
                
            case 'POST':
                response = await createOrder(JSON.parse(body));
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
                'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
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
 * Get order by ID with full details
 */
async function getOrder(orderId) {
    const params = {
        TableName: ORDERS_TABLE,
        Key: { orderId }
    };
    
    const result = await dynamodb.get(params).promise();
    
    if (!result.Item) {
        return {
            statusCode: 404,
            body: JSON.stringify({ error: 'Order not found' })
        };
    }
    
    // Enrich order with product details
    const enrichedOrder = await enrichOrderWithProducts(result.Item);
    
    return {
        statusCode: 200,
        body: JSON.stringify(enrichedOrder)
    };
}

/**
 * List orders with filtering options
 */
async function listOrders(queryParams = {}) {
    const { customerId, status, limit = 20, lastKey } = queryParams;
    
    let params = {
        TableName: ORDERS_TABLE,
        Limit: parseInt(limit)
    };
    
    if (lastKey) {
        params.ExclusiveStartKey = JSON.parse(decodeURIComponent(lastKey));
    }
    
    // Filter by customer using GSI
    if (customerId) {
        params.IndexName = 'CustomerIndex';
        params.KeyConditionExpression = 'customerId = :customerId';
        params.ExpressionAttributeValues = {
            ':customerId': customerId
        };
        
        if (status) {
            params.FilterExpression = '#status = :status';
            params.ExpressionAttributeNames = { '#status': 'status' };
            params.ExpressionAttributeValues[':status'] = status;
        }
        
        const result = await dynamodb.query(params).promise();
        return formatListResponse(result);
    }
    
    // Filter by status using GSI
    if (status) {
        params.IndexName = 'StatusIndex';
        params.KeyConditionExpression = '#status = :status';
        params.ExpressionAttributeNames = { '#status': 'status' };
        params.ExpressionAttributeValues = {
            ':status': status
        };
        
        const result = await dynamodb.query(params).promise();
        return formatListResponse(result);
    }
    
    // Default scan for all orders (admin view)
    const result = await dynamodb.scan(params).promise();
    return formatListResponse(result);
}

/**
 * Create a new order with validation and calculations
 */
async function createOrder(orderData) {
    const { customerId, items, shippingAddress, billingAddress, paymentMethod } = orderData;
    
    // Validate customer exists
    await validateCustomer(customerId);
    
    // Validate and enrich order items
    const validatedItems = await validateOrderItems(items);
    
    // Calculate totals
    const calculations = calculateOrderTotals(validatedItems, shippingAddress);
    
    const timestamp = new Date().toISOString();
    const orderId = generateOrderId();
    const orderNumber = generateOrderNumber();
    
    const order = {
        orderId,
        orderNumber,
        customerId,
        items: validatedItems,
        shippingAddress,
        billingAddress,
        paymentMethod,
        subtotal: calculations.subtotal,
        taxAmount: calculations.taxAmount,
        shippingCost: calculations.shippingCost,
        discountAmount: calculations.discountAmount,
        totalAmount: calculations.totalAmount,
        status: 'PENDING',
        orderDate: timestamp,
        createdAt: timestamp,
        updatedAt: timestamp,
        metadata: {
            userAgent: orderData.userAgent,
            ipAddress: orderData.ipAddress,
            referrer: orderData.referrer
        }
    };
    
    // Create order in DynamoDB
    const params = {
        TableName: ORDERS_TABLE,
        Item: order,
        ConditionExpression: 'attribute_not_exists(orderId)'
    };
    
    await dynamodb.put(params).promise();
    
    // TODO: Process payment, update inventory, send notifications
    
    return {
        statusCode: 201,
        body: JSON.stringify({
            ...order,
            message: 'Order created successfully'
        })
    };
}

/**
 * Validate customer exists
 */
async function validateCustomer(customerId) {
    const params = {
        TableName: USERS_TABLE,
        Key: { userId: customerId }
    };
    
    const result = await dynamodb.get(params).promise();
    
    if (!result.Item) {
        throw new Error('Invalid customer ID');
    }
    
    if (!result.Item.isActive) {
        throw new Error('Customer account is inactive');
    }
    
    return result.Item;
}

/**
 * Validate order items and enrich with product data
 */
async function validateOrderItems(items) {
    const validatedItems = [];
    
    for (const item of items) {
        // Get product details
        const productParams = {
            TableName: PRODUCTS_TABLE,
            Key: { productId: item.productId }
        };
        
        const productResult = await dynamodb.get(productParams).promise();
        
        if (!productResult.Item) {
            throw new Error(`Product ${item.productId} not found`);
        }
        
        const product = productResult.Item;
        
        if (!product.isActive) {
            throw new Error(`Product ${product.name} is not available`);
        }
        
        // Validate quantity
        if (item.quantity <= 0) {
            throw new Error('Invalid quantity');
        }
        
        // Calculate item total
        const itemPrice = product.price;
        const itemTotal = itemPrice * item.quantity;
        
        validatedItems.push({
            productId: item.productId,
            productName: product.name,
            productSku: product.sku,
            quantity: item.quantity,
            unitPrice: itemPrice,
            totalPrice: itemTotal,
            productData: {
                categoryId: product.categoryId,
                weight: product.weight,
                dimensions: product.dimensions
            }
        });
    }
    
    return validatedItems;
}

/**
 * Calculate order totals (tax, shipping, discounts)
 */
function calculateOrderTotals(items, shippingAddress) {
    const subtotal = items.reduce((sum, item) => sum + item.totalPrice, 0);
    
    // Calculate tax based on shipping address
    const taxRate = getTaxRate(shippingAddress.state);
    const taxAmount = subtotal * taxRate;
    
    // Calculate shipping cost based on weight and destination
    const totalWeight = items.reduce((sum, item) => {
        return sum + (item.productData.weight * item.quantity);
    }, 0);
    
    const shippingCost = calculateShippingCost(totalWeight, shippingAddress);
    
    // Apply discounts (placeholder logic)
    const discountAmount = 0;
    
    const totalAmount = subtotal + taxAmount + shippingCost - discountAmount;
    
    return {
        subtotal: Math.round(subtotal * 100) / 100,
        taxAmount: Math.round(taxAmount * 100) / 100,
        shippingCost: Math.round(shippingCost * 100) / 100,
        discountAmount: Math.round(discountAmount * 100) / 100,
        totalAmount: Math.round(totalAmount * 100) / 100
    };
}

/**
 * Get tax rate by state
 */
function getTaxRate(state) {
    const taxRates = {
        'CA': 0.0875,
        'NY': 0.08,
        'TX': 0.0625,
        'FL': 0.06,
        'WA': 0.065
    };
    
    return taxRates[state] || 0.05; // Default 5%
}

/**
 * Calculate shipping cost based on weight and destination
 */
function calculateShippingCost(weight, address) {
    const baseRate = 5.99;
    const weightRate = weight * 0.5;
    
    // Zone-based pricing
    const zoneMultiplier = getZoneMultiplier(address.zipCode);
    
    return Math.max(baseRate + weightRate * zoneMultiplier, 0);
}

/**
 * Get shipping zone multiplier by zip code
 */
function getZoneMultiplier(zipCode) {
    // Simplified zone logic
    const zip = parseInt(zipCode);
    
    if (zip >= 90000) return 1.5; // West Coast
    if (zip >= 80000) return 1.3; // Mountain
    if (zip >= 60000) return 1.1; // Central
    if (zip >= 40000) return 1.2; // South
    return 1.0; // East Coast
}

/**
 * Enrich order with full product details
 */
async function enrichOrderWithProducts(order) {
    if (!order.items || order.items.length === 0) {
        return order;
    }
    
    // If items already have full product data, return as-is
    if (order.items[0].productName) {
        return order;
    }
    
    // Otherwise, fetch product details
    const enrichedItems = [];
    
    for (const item of order.items) {
        const productParams = {
            TableName: PRODUCTS_TABLE,
            Key: { productId: item.productId }
        };
        
        try {
            const productResult = await dynamodb.get(productParams).promise();
            if (productResult.Item) {
                enrichedItems.push({
                    ...item,
                    productName: productResult.Item.name,
                    productSku: productResult.Item.sku
                });
            } else {
                enrichedItems.push(item);
            }
        } catch (error) {
            console.error('Error fetching product:', error);
            enrichedItems.push(item);
        }
    }
    
    return {
        ...order,
        items: enrichedItems
    };
}

/**
 * Format list response with pagination
 */
function formatListResponse(result) {
    const response = {
        orders: result.Items,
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
 * Generate unique order ID
 */
function generateOrderId() {
    return 'ord_' + Date.now().toString(36) + Math.random().toString(36).substr(2, 9);
}

/**
 * Generate human-readable order number
 */
function generateOrderNumber() {
    const date = new Date();
    const year = date.getFullYear().toString().substr(-2);
    const month = (date.getMonth() + 1).toString().padStart(2, '0');
    const day = date.getDate().toString().padStart(2, '0');
    const random = Math.floor(Math.random() * 10000).toString().padStart(4, '0');
    
    return `ORD-${year}${month}${day}-${random}`;
}
