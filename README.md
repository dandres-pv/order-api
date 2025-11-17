# Order API - RoR

Minimal backend project implementing an order management system. It focuses on ensuring **data integrity through atomic Active Record transactions** and organizing business logic using **Service Objects**.

---

## Tech Stack

* **Language:** Ruby 3.4.7
* **Framework:** Rails 8.1.1 (API Mode)
* **Database:** PostgreSQL
* **Containerization:** Docker & Docker Compose
* **Testing:** RSpec & FactoryBot

---

## Design and Architecture

The application design follows Clean Code principles, focusing on separating concerns for robust data handling.

### 1. Data Modeling (Many-to-Many Relationship)

A many-to-many relationship is implemented via the **`LineItem`** model to connect `Order` and `Product`.

| Model | Function | Key Relationships |
| :--- | :--- | :--- |
| **`Order`** | The main container for the transaction. | `has_many :products, through: :line_items` |
| **`Product`** | The purchasable item (holds `stock_quantity`). | `has_many :orders, through: :line_items` |
| **`LineItem`** | The join table, which records the purchased `quantity` and the `unit_price` at the time of purchase (historical data). | `belongs_to :order`, `belongs_to :product` |

### 2. Service Object (`OrderCreatorService`)

All complex business logic (price calculation, stock verification, transaction execution) is encapsulated within the `app/services/order_creator_service.rb`.

* **Benefit:** This keeps the `OrdersController` **"thin,"** ensuring it only handles request receiving and HTTP response formatting (201 or 422 codes).

### 3. Atomic Transactions for Integrity

The most critical feature is guaranteeing data integrity during the order process:

* The `OrderCreatorService#call` method wraps all steps (create order, create line items, reduce stock) in an **`ActiveRecord::Base.transaction do...end`** block.
* If **stock verification fails** for any product, an exception is raised. Active Record automatically catches this exception and executes a **full Rollback**.
* **Result:** Either the entire order succeeds, or nothing changes in the database, preventing partial orders or incorrect stock levels.

---

## Setup and Execution

### 1. Database (Docker)

Ensure `docker-compose.yml` is correctly configured to expose port `5432` to the host machine (`"5432:5432"`).

```bash
# 1. Start the PostgreSQL container
docker-compose up -d

# 2. Create the development and test databases
rails db:create

# 3. Run migrations
rails db:migrate
```
### 2. Server and Endpoints

Start the Rails server:

```bash
bin/rails s
```
The server will be running at `http://localhost:3000`

### 3. Running Tests

To verify the transaction logic (Service Object) and controller mapping:

```bash
bundle exec rspec
```

---

## API Endpoint

The main functionality is exposed via the following endpoint:

| Purpose| Method | URL |
| :--- | :--- | :--- |
| **Create a new order** | `POST` | `api/v1/orders` |

### Example Request Body

This body is sent to the `POST` endpoint:

```json
{
  "order": {
    "line_items": [
      {
        "product_id": 1,
        "quantity": 2
      },
      {
        "product_id": 2,
        "quantity": 1
      }
    ]
  }
}
```

### HTTP Responses

| Code | Condition | Response Body |
| :--- | :--- | :--- |
| `201 Created` | Transaction successful; stock reduced. | Returns the complete `Order` object as JSON |
| `422 Unprocessable Entity` | Logic or validation failure (e.g., insufficient stock). | Returns the error message from the Service Object (e.g., `"Insufficient stock..."`) |