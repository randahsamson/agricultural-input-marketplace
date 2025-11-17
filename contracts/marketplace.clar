;; title: agricultural-input-marketplace
;; version: 1.0.0
;; summary: A tokenized marketplace where farmers purchase agricultural inputs using community tokens
;; description: This contract manages a decentralized marketplace for seeds, fertilizers, and farming tools
;;              Farmers can list products, purchase using community tokens, manage inventory, and track transactions

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-insufficient-stock (err u103))
(define-constant err-invalid-price (err u104))
(define-constant err-invalid-quantity (err u105))
(define-constant err-product-inactive (err u106))
(define-constant err-unauthorized (err u107))
(define-constant err-already-exists (err u108))
(define-constant err-invalid-category (err u109))
(define-constant err-order-not-pending (err u110))
(define-constant err-order-completed (err u111))
(define-constant err-invalid-rating (err u112))

;; product categories
(define-constant category-seeds u1)
(define-constant category-fertilizers u2)
(define-constant category-tools u3)
(define-constant category-pesticides u4)
(define-constant category-irrigation u5)

;; order status
(define-constant status-pending u1)
(define-constant status-confirmed u2)
(define-constant status-shipped u3)
(define-constant status-delivered u4)
(define-constant status-cancelled u5)

;; data variables
(define-data-var product-counter uint u0)
(define-data-var order-counter uint u0)
(define-data-var platform-fee-percentage uint u2)
(define-data-var total-platform-revenue uint u0)

;; data maps
(define-map products
  { product-id: uint }
  {
    seller: principal,
    name: (string-ascii 100),
    description: (string-ascii 500),
    category: uint,
    price: uint,
    stock-quantity: uint,
    unit: (string-ascii 20),
    is-active: bool,
    total-sold: uint,
    rating-sum: uint,
    rating-count: uint,
    created-at: uint
  }
)

(define-map seller-products
  { seller: principal, index: uint }
  { product-id: uint }
)

(define-map seller-product-count
  { seller: principal }
  { count: uint }
)

(define-map orders
  { order-id: uint }
  {
    buyer: principal,
    product-id: uint,
    quantity: uint,
    total-price: uint,
    status: uint,
    created-at: uint,
    completed-at: (optional uint)
  }
)

(define-map buyer-orders
  { buyer: principal, index: uint }
  { order-id: uint }
)

(define-map buyer-order-count
  { buyer: principal }
  { count: uint }
)

(define-map seller-orders
  { seller: principal, index: uint }
  { order-id: uint }
)

(define-map seller-order-count
  { seller: principal }
  { count: uint }
)

(define-map token-balances
  { account: principal }
  { balance: uint }
)

(define-map product-reviews
  { order-id: uint }
  {
    rating: uint,
    comment: (string-ascii 300),
    created-at: uint
  }
)

(define-map seller-reputation
  { seller: principal }
  {
    total-sales: uint,
    completed-orders: uint,
    total-revenue: uint,
    average-rating: uint
  }
)

;; public functions

;; mint community tokens (for testing/distribution)
(define-public (mint-tokens (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-quantity)
    (let
      (
        (current-balance (get-token-balance recipient))
      )
      (map-set token-balances { account: recipient } { balance: (+ current-balance amount) })
      (ok true)
    )
  )
)

;; list a new product
(define-public (list-product 
  (name (string-ascii 100))
  (description (string-ascii 500))
  (category uint)
  (price uint)
  (stock-quantity uint)
  (unit (string-ascii 20))
)
  (let
    (
      (product-id (+ (var-get product-counter) u1))
      (seller-count (default-to u0 (get count (map-get? seller-product-count { seller: tx-sender }))))
    )
    (asserts! (> price u0) err-invalid-price)
    (asserts! (> stock-quantity u0) err-invalid-quantity)
    (asserts! (and (>= category u1) (<= category u5)) err-invalid-category)
    
    (map-set products
      { product-id: product-id }
      {
        seller: tx-sender,
        name: name,
        description: description,
        category: category,
        price: price,
        stock-quantity: stock-quantity,
        unit: unit,
        is-active: true,
        total-sold: u0,
        rating-sum: u0,
        rating-count: u0,
        created-at: burn-block-height
      }
    )
    
    (map-set seller-products { seller: tx-sender, index: seller-count } { product-id: product-id })
    (map-set seller-product-count { seller: tx-sender } { count: (+ seller-count u1) })
    (var-set product-counter product-id)
    
    (ok product-id)
  )
)

;; update product details
(define-public (update-product
  (product-id uint)
  (price uint)
  (stock-quantity uint)
  (is-active bool)
)
  (let
    (
      (product (unwrap! (map-get? products { product-id: product-id }) err-not-found))
    )
    (asserts! (is-eq (get seller product) tx-sender) err-unauthorized)
    (asserts! (> price u0) err-invalid-price)
    
    (map-set products
      { product-id: product-id }
      (merge product {
        price: price,
        stock-quantity: stock-quantity,
        is-active: is-active
      })
    )
    
    (ok true)
  )
)

;; purchase product with community tokens
(define-public (purchase-product (product-id uint) (quantity uint))
  (let
    (
      (product (unwrap! (map-get? products { product-id: product-id }) err-not-found))
      (buyer-balance (get-token-balance tx-sender))
      (total-cost (* (get price product) quantity))
      (platform-fee (/ (* total-cost (var-get platform-fee-percentage)) u100))
      (seller-amount (- total-cost platform-fee))
      (order-id (+ (var-get order-counter) u1))
      (buyer-count (default-to u0 (get count (map-get? buyer-order-count { buyer: tx-sender }))))
      (seller-count (default-to u0 (get count (map-get? seller-order-count { seller: (get seller product) }))))
    )
    (asserts! (get is-active product) err-product-inactive)
    (asserts! (> quantity u0) err-invalid-quantity)
    (asserts! (>= (get stock-quantity product) quantity) err-insufficient-stock)
    (asserts! (>= buyer-balance total-cost) err-insufficient-balance)
    (asserts! (not (is-eq tx-sender (get seller product))) err-unauthorized)
    
    ;; transfer tokens from buyer to seller
    (try! (transfer-tokens tx-sender (get seller product) seller-amount))
    
    ;; transfer platform fee
    (try! (transfer-tokens tx-sender contract-owner platform-fee))
    (var-set total-platform-revenue (+ (var-get total-platform-revenue) platform-fee))
    
    ;; update product stock
    (map-set products
      { product-id: product-id }
      (merge product {
        stock-quantity: (- (get stock-quantity product) quantity),
        total-sold: (+ (get total-sold product) quantity)
      })
    )
    
    ;; create order
    (map-set orders
      { order-id: order-id }
      {
        buyer: tx-sender,
        product-id: product-id,
        quantity: quantity,
        total-price: total-cost,
        status: status-pending,
        created-at: burn-block-height,
        completed-at: none
      }
    )
    
    ;; track buyer orders
    (map-set buyer-orders { buyer: tx-sender, index: buyer-count } { order-id: order-id })
    (map-set buyer-order-count { buyer: tx-sender } { count: (+ buyer-count u1) })
    
    ;; track seller orders
    (map-set seller-orders { seller: (get seller product), index: seller-count } { order-id: order-id })
    (map-set seller-order-count { seller: (get seller product) } { count: (+ seller-count u1) })
    
    (var-set order-counter order-id)
    
    (ok order-id)
  )
)

;; update order status
(define-public (update-order-status (order-id uint) (new-status uint))
  (let
    (
      (order (unwrap! (map-get? orders { order-id: order-id }) err-not-found))
      (product (unwrap! (map-get? products { product-id: (get product-id order) }) err-not-found))
    )
    (asserts! (is-eq (get seller product) tx-sender) err-unauthorized)
    (asserts! (not (is-eq (get status order) status-delivered)) err-order-completed)
    (asserts! (and (>= new-status u1) (<= new-status u5)) err-invalid-rating)
    
    (map-set orders
      { order-id: order-id }
      (merge order {
        status: new-status,
        completed-at: (if (is-eq new-status status-delivered) (some burn-block-height) (get completed-at order))
      })
    )
    
    ;; update seller reputation on delivery
    (if (is-eq new-status status-delivered)
      (begin
        (let
          (
            (seller-rep (default-to 
              { total-sales: u0, completed-orders: u0, total-revenue: u0, average-rating: u0 }
              (map-get? seller-reputation { seller: (get seller product) })
            ))
          )
          (map-set seller-reputation
            { seller: (get seller product) }
            {
              total-sales: (+ (get total-sales seller-rep) (get quantity order)),
              completed-orders: (+ (get completed-orders seller-rep) u1),
              total-revenue: (+ (get total-revenue seller-rep) (get total-price order)),
              average-rating: (get average-rating seller-rep)
            }
          )
          (ok true)
        )
      )
      (ok true)
    )
  )
)

;; submit product review and rating
(define-public (submit-review (order-id uint) (rating uint) (comment (string-ascii 300)))
  (let
    (
      (order (unwrap! (map-get? orders { order-id: order-id }) err-not-found))
      (product (unwrap! (map-get? products { product-id: (get product-id order) }) err-not-found))
    )
    (asserts! (is-eq (get buyer order) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status order) status-delivered) err-order-not-pending)
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
    
    ;; save review
    (map-set product-reviews
      { order-id: order-id }
      {
        rating: rating,
        comment: comment,
        created-at: burn-block-height
      }
    )
    
    ;; update product rating
    (let
      (
        (new-rating-sum (+ (get rating-sum product) rating))
        (new-rating-count (+ (get rating-count product) u1))
      )
      (map-set products
        { product-id: (get product-id order) }
        (merge product {
          rating-sum: new-rating-sum,
          rating-count: new-rating-count
        })
      )
    )
    
    ;; update seller reputation rating
    (let
      (
        (seller-rep (default-to 
          { total-sales: u0, completed-orders: u0, total-revenue: u0, average-rating: u0 }
          (map-get? seller-reputation { seller: (get seller product) })
        ))
        (current-avg (get average-rating seller-rep))
        (completed (get completed-orders seller-rep))
        (new-avg (if (is-eq completed u0)
          rating
          (/ (+ (* current-avg completed) rating) (+ completed u1))
        ))
      )
      (map-set seller-reputation
        { seller: (get seller product) }
        (merge seller-rep { average-rating: new-avg })
      )
    )
    
    (ok true)
  )
)

;; add stock to existing product
(define-public (add-stock (product-id uint) (additional-quantity uint))
  (let
    (
      (product (unwrap! (map-get? products { product-id: product-id }) err-not-found))
    )
    (asserts! (is-eq (get seller product) tx-sender) err-unauthorized)
    (asserts! (> additional-quantity u0) err-invalid-quantity)
    
    (map-set products
      { product-id: product-id }
      (merge product {
        stock-quantity: (+ (get stock-quantity product) additional-quantity)
      })
    )
    
    (ok true)
  )
)

;; transfer tokens between accounts
(define-private (transfer-tokens (sender principal) (recipient principal) (amount uint))
  (let
    (
      (sender-balance (get-token-balance sender))
      (recipient-balance (get-token-balance recipient))
    )
    (asserts! (>= sender-balance amount) err-insufficient-balance)
    
    (map-set token-balances { account: sender } { balance: (- sender-balance amount) })
    (map-set token-balances { account: recipient } { balance: (+ recipient-balance amount) })
    
    (ok true)
  )
)

;; read-only functions

(define-read-only (get-product (product-id uint))
  (ok (map-get? products { product-id: product-id }))
)

(define-read-only (get-order (order-id uint))
  (ok (map-get? orders { order-id: order-id }))
)

(define-read-only (get-token-balance (account principal))
  (default-to u0 (get balance (map-get? token-balances { account: account })))
)

(define-read-only (get-product-rating (product-id uint))
  (match (map-get? products { product-id: product-id })
    product
      (if (> (get rating-count product) u0)
        (ok (/ (get rating-sum product) (get rating-count product)))
        (ok u0)
      )
    err-not-found
  )
)

(define-read-only (get-seller-product-count (seller principal))
  (ok (default-to u0 (get count (map-get? seller-product-count { seller: seller }))))
)

(define-read-only (get-seller-product-id (seller principal) (index uint))
  (ok (map-get? seller-products { seller: seller, index: index }))
)

(define-read-only (get-buyer-order-count (buyer principal))
  (ok (default-to u0 (get count (map-get? buyer-order-count { buyer: buyer }))))
)

(define-read-only (get-buyer-order-id (buyer principal) (index uint))
  (ok (map-get? buyer-orders { buyer: buyer, index: index }))
)

(define-read-only (get-seller-order-count (seller principal))
  (ok (default-to u0 (get count (map-get? seller-order-count { seller: seller }))))
)

(define-read-only (get-seller-order-id (seller principal) (index uint))
  (ok (map-get? seller-orders { seller: seller, index: index }))
)

(define-read-only (get-product-review (order-id uint))
  (ok (map-get? product-reviews { order-id: order-id }))
)

(define-read-only (get-seller-reputation (seller principal))
  (ok (map-get? seller-reputation { seller: seller }))
)

(define-read-only (get-platform-stats)
  (ok {
    total-products: (var-get product-counter),
    total-orders: (var-get order-counter),
    platform-fee-percentage: (var-get platform-fee-percentage),
    total-revenue: (var-get total-platform-revenue)
  })
)

(define-read-only (get-contract-owner)
  (ok contract-owner)
)

