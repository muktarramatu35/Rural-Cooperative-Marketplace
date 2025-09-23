(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-invalid-price (err u104))
(define-constant err-already-member (err u105))
(define-constant err-not-member (err u106))
(define-constant err-product-unavailable (err u107))
(define-constant err-invalid-quantity (err u108))

(define-map cooperatives
    principal
    {
        name: (string-ascii 50),
        description: (string-ascii 200),
        member-count: uint,
        created-at: uint,
        active: bool,
    }
)

(define-map cooperative-members
    {
        cooperative: principal,
        member: principal,
    }
    {
        joined-at: uint,
        contribution: uint,
        active: bool,
    }
)

(define-map products
    uint
    {
        seller: principal,
        cooperative: principal,
        name: (string-ascii 50),
        description: (string-ascii 200),
        price: uint,
        quantity: uint,
        category: (string-ascii 30),
        created-at: uint,
        active: bool,
    }
)

(define-map orders
    uint
    {
        buyer: principal,
        seller: principal,
        product-id: uint,
        quantity: uint,
        total-price: uint,
        status: (string-ascii 20),
        created-at: uint,
    }
)

(define-data-var next-product-id uint u1)
(define-data-var next-order-id uint u1)
(define-data-var platform-fee-percentage uint u250)

(define-public (create-cooperative
        (name (string-ascii 50))
        (description (string-ascii 200))
    )
    (let ((cooperative-id tx-sender))
        (asserts! (is-none (map-get? cooperatives cooperative-id))
            err-already-member
        )
        (map-set cooperatives cooperative-id {
            name: name,
            description: description,
            member-count: u1,
            created-at: stacks-block-height,
            active: true,
        })
        (map-set cooperative-members {
            cooperative: cooperative-id,
            member: tx-sender,
        } {
            joined-at: stacks-block-height,
            contribution: u0,
            active: true,
        })
        (ok cooperative-id)
    )
)

(define-public (join-cooperative (cooperative principal))
    (let (
            (coop-data (unwrap! (map-get? cooperatives cooperative) err-not-found))
            (member-key {
                cooperative: cooperative,
                member: tx-sender,
            })
        )
        (asserts! (get active coop-data) err-not-found)
        (asserts! (is-none (map-get? cooperative-members member-key))
            err-already-member
        )
        (map-set cooperative-members member-key {
            joined-at: stacks-block-height,
            contribution: u0,
            active: true,
        })
        (map-set cooperatives cooperative
            (merge coop-data { member-count: (+ (get member-count coop-data) u1) })
        )
        (ok true)
    )
)

(define-public (leave-cooperative (cooperative principal))
    (let (
            (coop-data (unwrap! (map-get? cooperatives cooperative) err-not-found))
            (member-key {
                cooperative: cooperative,
                member: tx-sender,
            })
            (member-data (unwrap! (map-get? cooperative-members member-key) err-not-member))
        )
        (asserts! (get active member-data) err-not-member)
        (map-set cooperative-members member-key
            (merge member-data { active: false })
        )
        (map-set cooperatives cooperative
            (merge coop-data { member-count: (- (get member-count coop-data) u1) })
        )
        (ok true)
    )
)

(define-public (list-product
        (cooperative principal)
        (name (string-ascii 50))
        (description (string-ascii 200))
        (price uint)
        (quantity uint)
        (category (string-ascii 30))
    )
    (let (
            (product-id (var-get next-product-id))
            (member-key {
                cooperative: cooperative,
                member: tx-sender,
            })
        )
        (asserts! (> price u0) err-invalid-price)
        (asserts! (> quantity u0) err-invalid-quantity)
        (asserts! (is-some (map-get? cooperative-members member-key))
            err-not-member
        )
        (map-set products product-id {
            seller: tx-sender,
            cooperative: cooperative,
            name: name,
            description: description,
            price: price,
            quantity: quantity,
            category: category,
            created-at: stacks-block-height,
            active: true,
        })
        (var-set next-product-id (+ product-id u1))
        (ok product-id)
    )
)

(define-public (update-product
        (product-id uint)
        (price uint)
        (quantity uint)
    )
    (let ((product-data (unwrap! (map-get? products product-id) err-not-found)))
        (asserts! (is-eq (get seller product-data) tx-sender) err-unauthorized)
        (asserts! (get active product-data) err-product-unavailable)
        (asserts! (> price u0) err-invalid-price)
        (map-set products product-id
            (merge product-data {
                price: price,
                quantity: quantity,
            })
        )
        (ok true)
    )
)

(define-public (deactivate-product (product-id uint))
    (let ((product-data (unwrap! (map-get? products product-id) err-not-found)))
        (asserts! (is-eq (get seller product-data) tx-sender) err-unauthorized)
        (map-set products product-id (merge product-data { active: false }))
        (ok true)
    )
)

(define-public (purchase-product
        (product-id uint)
        (quantity uint)
    )
    (let (
            (product-data (unwrap! (map-get? products product-id) err-not-found))
            (total-price (* (get price product-data) quantity))
            (platform-fee (/ (* total-price (var-get platform-fee-percentage)) u10000))
            (seller-amount (- total-price platform-fee))
            (order-id (var-get next-order-id))
        )
        (asserts! (get active product-data) err-product-unavailable)
        (asserts! (>= (get quantity product-data) quantity) err-invalid-quantity)
        (asserts! (> quantity u0) err-invalid-quantity)
        (try! (stx-transfer? total-price tx-sender (get seller product-data)))
        (map-set products product-id
            (merge product-data { quantity: (- (get quantity product-data) quantity) })
        )
        (map-set orders order-id {
            buyer: tx-sender,
            seller: (get seller product-data),
            product-id: product-id,
            quantity: quantity,
            total-price: total-price,
            status: "completed",
            created-at: stacks-block-height,
        })
        (var-set next-order-id (+ order-id u1))
        (ok order-id)
    )
)

(define-public (set-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee u1000) err-invalid-price)
        (var-set platform-fee-percentage new-fee)
        (ok true)
    )
)

(define-read-only (get-cooperative (cooperative principal))
    (map-get? cooperatives cooperative)
)

(define-read-only (get-cooperative-member
        (cooperative principal)
        (member principal)
    )
    (map-get? cooperative-members {
        cooperative: cooperative,
        member: member,
    })
)

(define-read-only (is-cooperative-member
        (cooperative principal)
        (member principal)
    )
    (is-some (map-get? cooperative-members {
        cooperative: cooperative,
        member: member,
    }))
)

(define-read-only (get-product (product-id uint))
    (map-get? products product-id)
)

(define-read-only (get-order (order-id uint))
    (map-get? orders order-id)
)

(define-read-only (get-platform-fee)
    (var-get platform-fee-percentage)
)

(define-read-only (get-next-product-id)
    (var-get next-product-id)
)

(define-read-only (get-next-order-id)
    (var-get next-order-id)
)

(define-read-only (calculate-total-with-fee
        (price uint)
        (quantity uint)
    )
    (let (
            (subtotal (* price quantity))
            (fee (/ (* subtotal (var-get platform-fee-percentage)) u10000))
        )
        {
            subtotal: subtotal,
            fee: fee,
            total: (+ subtotal fee),
        }
    )
)
