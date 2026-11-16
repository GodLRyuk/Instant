# Cashfree backend contract

Cashfree client checkout is wired to these server responses and routes. The
backend must keep Cashfree App ID and Secret Key in server-side environment
variables. It must determine the payable amount from server-side prices and
confirm payment with Cashfree before fulfilling an order or activating a pass.

## Grocery orders

`POST /api/orders/create/` receives the existing order fields with
`payment_method: "cashfree"` and `payment_status: "PENDING"`. It creates a
payment intent and Cashfree session, but does not create or fulfill an app order.
It returns HTTP 200 or 201:

```json
{
  "payment_intent_id": "cashfree-order-id",
  "cashfree_order_id": "cashfree-order-id",
  "payment_session_id": "cashfree-payment-session"
}
```

After checkout returns, the app calls `POST /api/verify-payment/` with:

```json
{
  "cashfree_order_id": "cashfree-order-id"
}
```

The backend verifies payment directly with Cashfree, checks the expected amount
and currency, and only then creates and fulfills the app order. Return
`payment_status: "PAID"` and the new `order_id` only after that succeeds. A
failed, cancelled, or still-pending payment must not create an app order.

## Restaurant orders

`POST /api/restaurants/orders/` should create a pending order for `online`
payments and return the same `cashfree.order_id` and
`cashfree.payment_session_id` object. The app calls
`POST /api/restaurants/orders/{id}/verify-payment/` with
`{"cashfree_order_id": "..."}`; return the refreshed order including
`payment_status: "PAID"` only after verification.

## Membership passes

`POST /api/promotions/pass/payment-session/` accepts `{"plan_type": "MONTHLY"}`
or `YEARLY` and returns the Cashfree order ID and payment session ID. It must
not activate the pass yet. After checkout, the app calls
`POST /api/promotions/pass/verify-payment/` with
`{"cashfree_order_id": "..."}`. Verify the order server-side, activate the
pass only when paid, and return `payment_status: "PAID"` and `valid_until`.

## Webhooks and environments

Configure signed Cashfree webhooks on the backend, verify signatures against
the raw request body, and process repeated events idempotently. `APP_ENV`
selects app API URLs; `CASHFREE_ENV` independently selects Cashfree's `sandbox`
or `production` environment. The production-flavor debug launch configuration
uses `APP_ENV=prod` with `CASHFREE_ENV=sandbox` for testing, so the backend must
also create orders through Cashfree's sandbox API with sandbox credentials.
Keep the backend environment aligned with the SDK environment.
