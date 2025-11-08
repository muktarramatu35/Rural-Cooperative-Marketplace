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
(define-constant err-already-reviewed (err u109))
(define-constant err-not-reviewed (err u110))
(define-constant err-not-eligible (err u111))
(define-constant err-invalid-rating (err u112))
(define-constant err-already-wishlisted (err u113))
(define-constant err-not-wishlisted (err u114))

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

(define-map purchase-index
    {
        buyer: principal,
        product-id: uint,
    }
    {
        total-quantity: uint,
        last-purchased-at: uint,
    }
)

(define-map reviews
    {
        product-id: uint,
        reviewer: principal,
    }
    {
        rating: uint,
        text: (string-utf8 280),
        created-at: uint,
        updated-at: uint,
    }
)

(define-map review-stats
    uint
    {
        count: uint,
        sum: uint,
    }
)

(define-map wishlists
    {
        buyer: principal,
        product-id: uint,
    }
    { added-at: uint }
)

(define-map wishlist-stats
    uint
    { wishlist-count: uint }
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
            (purchase-key {
                buyer: tx-sender,
                product-id: product-id,
            })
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
        (let ((existing-purchase (map-get? purchase-index purchase-key)))
            (match existing-purchase
                purchase (map-set purchase-index purchase-key {
                    total-quantity: (+ (get total-quantity purchase) quantity),
                    last-purchased-at: stacks-block-height,
                })
                (map-set purchase-index purchase-key {
                    total-quantity: quantity,
                    last-purchased-at: stacks-block-height,
                })
            )
        )
        (ok order-id)
    )
)

(define-public (create-review
        (product-id uint)
        (rating uint)
        (text (string-utf8 280))
    )
    (let (
            (review-key {
                product-id: product-id,
                reviewer: tx-sender,
            })
            (purchase-key {
                buyer: tx-sender,
                product-id: product-id,
            })
        )
        (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
        (asserts! (is-none (map-get? reviews review-key)) err-already-reviewed)
        (let ((purchase-data (unwrap! (map-get? purchase-index purchase-key) err-not-eligible)))
            (asserts! (> (get total-quantity purchase-data) u0) err-not-eligible)
            (map-set reviews review-key {
                rating: rating,
                text: text,
                created-at: stacks-block-height,
                updated-at: stacks-block-height,
            })
            (let ((existing-stats (map-get? review-stats product-id)))
                (match existing-stats
                    stats (map-set review-stats product-id {
                        count: (+ (get count stats) u1),
                        sum: (+ (get sum stats) rating),
                    })
                    (map-set review-stats product-id {
                        count: u1,
                        sum: rating,
                    })
                )
            )
            (ok true)
        )
    )
)

(define-public (update-review
        (product-id uint)
        (rating uint)
        (text (string-utf8 280))
    )
    (let ((review-key {
            product-id: product-id,
            reviewer: tx-sender,
        }))
        (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
        (let ((existing-review (unwrap! (map-get? reviews review-key) err-not-reviewed)))
            (let ((old-rating (get rating existing-review)))
                (map-set reviews review-key {
                    rating: rating,
                    text: text,
                    created-at: (get created-at existing-review),
                    updated-at: stacks-block-height,
                })
                (let ((existing-stats (map-get? review-stats product-id)))
                    (match existing-stats
                        stats (let ((new-sum (+ (- (get sum stats) old-rating) rating)))
                            (map-set review-stats product-id {
                                count: (get count stats),
                                sum: new-sum,
                            })
                        )
                        (map-set review-stats product-id {
                            count: u1,
                            sum: rating,
                        })
                    )
                )
                (ok true)
            )
        )
    )
)

(define-public (add-to-wishlist (product-id uint))
    (let (
            (product-data (unwrap! (map-get? products product-id) err-not-found))
            (wishlist-key {
                buyer: tx-sender,
                product-id: product-id,
            })
        )
        (asserts! (get active product-data) err-product-unavailable)
        (asserts! (is-none (map-get? wishlists wishlist-key))
            err-already-wishlisted
        )
        (map-set wishlists wishlist-key { added-at: stacks-block-height })
        (let ((existing-stats (map-get? wishlist-stats product-id)))
            (match existing-stats
                stats (map-set wishlist-stats product-id { wishlist-count: (+ (get wishlist-count stats) u1) })
                (map-set wishlist-stats product-id { wishlist-count: u1 })
            )
        )
        (ok true)
    )
)

(define-public (remove-from-wishlist (product-id uint))
    (let ((wishlist-key {
            buyer: tx-sender,
            product-id: product-id,
        }))
        (asserts! (is-some (map-get? wishlists wishlist-key)) err-not-wishlisted)
        (map-delete wishlists wishlist-key)
        (let ((existing-stats (map-get? wishlist-stats product-id)))
            (match existing-stats
                stats (map-set wishlist-stats product-id { wishlist-count: (if (> (get wishlist-count stats) u0)
                    (- (get wishlist-count stats) u1)
                    u0
                ) }
                )
                true
            )
        )
        (ok true)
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

(define-read-only (get-review
        (product-id uint)
        (reviewer principal)
    )
    (map-get? reviews {
        product-id: product-id,
        reviewer: reviewer,
    })
)

(define-read-only (get-product-rating (product-id uint))
    (let ((stats (map-get? review-stats product-id)))
        (match stats
            rating-stats
            {
                count: (get count rating-stats),
                sum: (get sum rating-stats),
                average: (if (is-eq (get count rating-stats) u0)
                    u0
                    (/ (get sum rating-stats) (get count rating-stats))
                ),
            }
            {
                count: u0,
                sum: u0,
                average: u0,
            }
        )
    )
)

(define-read-only (has-purchased
        (product-id uint)
        (buyer principal)
    )
    (let ((purchase-data (map-get? purchase-index {
            buyer: buyer,
            product-id: product-id,
        })))
        (match purchase-data
            purchase (> (get total-quantity purchase) u0)
            false
        )
    )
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

(define-read-only (is-wishlisted
        (product-id uint)
        (buyer principal)
    )
    (is-some (map-get? wishlists {
        buyer: buyer,
        product-id: product-id,
    }))
)

(define-read-only (get-wishlist-item
        (product-id uint)
        (buyer principal)
    )
    (map-get? wishlists {
        buyer: buyer,
        product-id: product-id,
    })
)

(define-read-only (get-wishlist-count (product-id uint))
    (let ((stats (map-get? wishlist-stats product-id)))
        (match stats
            wishlist-data (get wishlist-count wishlist-data)
            u0
        )
    )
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
