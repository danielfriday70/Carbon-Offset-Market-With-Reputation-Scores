(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-project-not-active (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-already-exists (err u106))

(define-constant badge-pioneer u1)
(define-constant badge-trusted u2)
(define-constant badge-volume-king u3)
(define-constant badge-consistency-master u4)
(define-constant badge-eco-champion u5)

(define-constant err-offset-already-retired (err u107))
(define-constant err-offset-not-owned (err u108))
(define-constant err-invalid-dedication (err u109))

(define-constant err-discount-exists (err u114))
(define-constant err-invalid-discount (err u115))

(define-data-var total-retired-offsets uint u0)

(define-data-var project-id-nonce uint u0)
(define-data-var offset-id-nonce uint u0)

(define-map projects
    uint
    {
        owner: principal,
        name: (string-ascii 50),
        description: (string-ascii 200),
        total-offsets: uint,
        available-offsets: uint,
        price-per-offset: uint,
        reputation-score: uint,
        audit-count: uint,
        successful-audits: uint,
        created-at: uint,
        active: bool,
    }
)

(define-map offsets
    uint
    {
        project-id: uint,
        owner: principal,
        amount: uint,
        purchased-at: uint,
        verified: bool,
    }
)

(define-map user-balances
    principal
    uint
)
(define-map project-auditors
    uint
    (list 20 principal)
)

(define-public (register-project
        (name (string-ascii 50))
        (description (string-ascii 200))
        (total-offsets uint)
        (price-per-offset uint)
    )
    (let ((project-id (+ (var-get project-id-nonce) u1)))
        (asserts! (> total-offsets u0) err-invalid-amount)
        (asserts! (> price-per-offset u0) err-invalid-amount)
        (map-set projects project-id {
            owner: tx-sender,
            name: name,
            description: description,
            total-offsets: total-offsets,
            available-offsets: total-offsets,
            price-per-offset: price-per-offset,
            reputation-score: u50,
            audit-count: u0,
            successful-audits: u0,
            created-at: stacks-block-height,
            active: true,
        })
        (var-set project-id-nonce project-id)
        (ok project-id)
    )
)

(define-public (purchase-offsets
        (project-id uint)
        (amount uint)
    )
    (let (
            (project (unwrap! (map-get? projects project-id) err-not-found))
            (total-cost (* amount (get price-per-offset project)))
            (offset-id (+ (var-get offset-id-nonce) u1))
        )
        (asserts! (get active project) err-project-not-active)
        (asserts! (>= (get available-offsets project) amount)
            err-insufficient-balance
        )
        (asserts! (> amount u0) err-invalid-amount)

        (try! (stx-transfer? total-cost tx-sender (get owner project)))

        (map-set projects project-id
            (merge project { available-offsets: (- (get available-offsets project) amount) })
        )

        (map-set offsets offset-id {
            project-id: project-id,
            owner: tx-sender,
            amount: amount,
            purchased-at: stacks-block-height,
            verified: false,
        })

        (var-set offset-id-nonce offset-id)
        (ok offset-id)
    )
)

(define-public (add-auditor
        (project-id uint)
        (auditor principal)
    )
    (let ((project (unwrap! (map-get? projects project-id) err-not-found)))
        (asserts! (is-eq tx-sender (get owner project)) err-unauthorized)
        (let ((current-auditors (default-to (list) (map-get? project-auditors project-id))))
            (asserts! (< (len current-auditors) u20) err-insufficient-balance)
            (map-set project-auditors project-id
                (unwrap! (as-max-len? (append current-auditors auditor) u20)
                    err-insufficient-balance
                ))
            (ok true)
        )
    )
)

(define-public (conduct-audit
        (project-id uint)
        (success bool)
    )
    (let ((project (unwrap! (map-get? projects project-id) err-not-found)))
        (asserts!
            (is-some (index-of (default-to (list) (map-get? project-auditors project-id))
                tx-sender
            ))
            err-unauthorized
        )
        (let (
                (new-audit-count (+ (get audit-count project) u1))
                (new-successful-audits (if success
                    (+ (get successful-audits project) u1)
                    (get successful-audits project)
                ))
                (new-reputation-score (calculate-reputation-score new-successful-audits new-audit-count))
            )
            (map-set projects project-id
                (merge project {
                    audit-count: new-audit-count,
                    successful-audits: new-successful-audits,
                    reputation-score: new-reputation-score,
                })
            )
            (ok new-reputation-score)
        )
    )
)

(define-public (verify-offset (offset-id uint))
    (let ((offset (unwrap! (map-get? offsets offset-id) err-not-found)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set offsets offset-id (merge offset { verified: true }))
        (ok true)
    )
)

(define-public (deactivate-project (project-id uint))
    (let ((project (unwrap! (map-get? projects project-id) err-not-found)))
        (asserts! (is-eq tx-sender (get owner project)) err-unauthorized)
        (map-set projects project-id (merge project { active: false }))
        (ok true)
    )
)

(define-public (update-project-price
        (project-id uint)
        (new-price uint)
    )
    (let ((project (unwrap! (map-get? projects project-id) err-not-found)))
        (asserts! (is-eq tx-sender (get owner project)) err-unauthorized)
        (asserts! (> new-price u0) err-invalid-amount)
        (map-set projects project-id
            (merge project { price-per-offset: new-price })
        )
        (ok true)
    )
)

(define-read-only (get-project (project-id uint))
    (map-get? projects project-id)
)

(define-read-only (get-offset (offset-id uint))
    (map-get? offsets offset-id)
)

(define-read-only (get-project-auditors (project-id uint))
    (map-get? project-auditors project-id)
)

(define-read-only (get-reputation-score (project-id uint))
    (match (map-get? projects project-id)
        project (some (get reputation-score project))
        none
    )
)

(define-read-only (get-user-offsets (user principal))
    (fold check-offset-ownership
        (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12 u13 u14 u15 u16 u17 u18 u19
            u20)
        (list)
    )
)

(define-private (check-offset-ownership
        (offset-id uint)
        (acc (list 20 uint))
    )
    (match (map-get? offsets offset-id)
        offset (if (is-eq (get owner offset) tx-sender)
            (unwrap! (as-max-len? (append acc offset-id) u20) acc)
            acc
        )
        acc
    )
)

(define-private (calculate-reputation-score
        (successful-audits uint)
        (total-audits uint)
    )
    (if (is-eq total-audits u0)
        u50
        (let ((success-rate (/ (* successful-audits u100) total-audits)))
            (if (> success-rate u80)
                (+ u70 (/ (- success-rate u80) u2))
                (if (> success-rate u60)
                    (+ u50 success-rate)
                    (if (> success-rate u40)
                        (+ u30 (/ success-rate u2))
                        (/ success-rate u2)
                    )
                )
            )
        )
    )
)

(define-map retired-offsets
    uint
    {
        original-owner: principal,
        project-id: uint,
        amount: uint,
        dedication: (string-ascii 100),
        retired-at: uint,
        retirement-ceremony-id: uint,
    }
)

(define-data-var ceremony-id-nonce uint u0)

(define-public (retire-offset
        (offset-id uint)
        (dedication (string-ascii 100))
    )
    (let (
            (offset-data (unwrap! (map-get? offsets offset-id) err-not-found))
            (ceremony-id (+ (var-get ceremony-id-nonce) u1))
        )
        (asserts! (is-eq tx-sender (get owner offset-data)) err-offset-not-owned)
        (asserts! (is-none (map-get? retired-offsets offset-id))
            err-offset-already-retired
        )
        (asserts! (> (len dedication) u0) err-invalid-dedication)

        (map-set retired-offsets offset-id {
            original-owner: tx-sender,
            project-id: (get project-id offset-data),
            amount: (get amount offset-data),
            dedication: dedication,
            retired-at: stacks-block-height,
            retirement-ceremony-id: ceremony-id,
        })

        (var-set ceremony-id-nonce ceremony-id)
        (var-set total-retired-offsets
            (+ (var-get total-retired-offsets) (get amount offset-data))
        )

        (ok ceremony-id)
    )
)

(define-read-only (get-retirement-ceremony (offset-id uint))
    (map-get? retired-offsets offset-id)
)

(define-read-only (is-offset-retired (offset-id uint))
    (is-some (map-get? retired-offsets offset-id))
)

(define-read-only (get-total-retired-offsets)
    (var-get total-retired-offsets)
)

(define-read-only (get-user-retired-offsets (user principal))
    (fold check-retirement-ownership
        (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12 u13 u14 u15 u16 u17 u18 u19
            u20)
        u0
    )
)

(define-private (check-retirement-ownership
        (offset-id uint)
        (acc uint)
    )
    (match (map-get? retired-offsets offset-id)
        retirement (if (is-eq (get original-owner retirement) tx-sender)
            (+ acc (get amount retirement))
            acc
        )
        acc
    )
)

(define-map project-badges
    uint
    {
        pioneer: bool,
        trusted: bool,
        volume-king: bool,
        consistency-master: bool,
        eco-champion: bool,
    }
)

(define-map badge-earned-at
    uint
    uint
)

(define-public (evaluate-achievements (project-id uint))
    (let (
            (project (unwrap! (map-get? projects project-id) err-not-found))
            (current-badges (default-to {
                pioneer: false,
                trusted: false,
                volume-king: false,
                consistency-master: false,
                eco-champion: false,
            }
                (map-get? project-badges project-id)
            ))
            (sold-offsets (- (get total-offsets project) (get available-offsets project)))
        )
        (let (
                (pioneer-earned (and (is-eq (get audit-count project) u1) (not (get pioneer current-badges))))
                (trusted-earned (and (> (get reputation-score project) u80) (not (get trusted current-badges))))
                (volume-earned (and (> sold-offsets u500) (not (get volume-king current-badges))))
                (consistency-earned (and
                    (>= (get successful-audits project) u5)
                    (is-eq (get successful-audits project)
                        (get audit-count project)
                    )
                    (not (get consistency-master current-badges))
                ))
                (champion-earned (and
                    (> (get total-offsets project) u1000)
                    (> (get reputation-score project) u70)
                    (not (get eco-champion current-badges))
                ))
            )
            (if (or
                    pioneer-earned
                    trusted-earned
                    volume-earned
                    consistency-earned
                    champion-earned
                )
                (begin
                    (map-set project-badges project-id {
                        pioneer: (or (get pioneer current-badges) pioneer-earned),
                        trusted: (or (get trusted current-badges) trusted-earned),
                        volume-king: (or (get volume-king current-badges) volume-earned),
                        consistency-master: (or (get consistency-master current-badges) consistency-earned),
                        eco-champion: (or (get eco-champion current-badges) champion-earned),
                    })
                    (map-set badge-earned-at project-id stacks-block-height)
                )
                true
          )
            (ok {
                pioneer: pioneer-earned,
                trusted: trusted-earned,
                volume: volume-earned,
                consistency: consistency-earned,
                champion: champion-earned,
            })
        )
    )
)

(define-read-only (get-project-badges (project-id uint))
    (default-to {
        pioneer: false,
        trusted: false,
        volume-king: false,
        consistency-master: false,
        eco-champion: false,
    }
        (map-get? project-badges project-id)
    )
)

(define-read-only (has-badge
        (project-id uint)
        (badge-name (string-ascii 20))
    )
    (let ((badges (get-project-badges project-id)))
        (if (is-eq badge-name "pioneer")
            (get pioneer badges)
            (if (is-eq badge-name "trusted")
                (get trusted badges)
                (if (is-eq badge-name "volume-king")
                    (get volume-king badges)
                    (if (is-eq badge-name "consistency-master")
                        (get consistency-master badges)
                        (if (is-eq badge-name "eco-champion")
                            (get eco-champion badges)
                            false
                        )
                    )
                )
            )
        )
    )
)

(define-read-only (get-badge-count (project-id uint))
    (let ((badges (get-project-badges project-id)))
        (+ (if (get pioneer badges)
            u1
            u0
        )
            (if (get trusted badges)
                u1
                u0
            )
            (if (get volume-king badges)
                u1
                u0
            )
            (if (get consistency-master badges)
                u1
                u0
            )
            (if (get eco-champion badges)
                u1
                u0
            ))
    )
)


(define-constant err-rental-not-found (err u110))
(define-constant err-rental-expired (err u111))
(define-constant err-rental-active (err u112))
(define-constant err-invalid-duration (err u113))

(define-data-var rental-id-nonce uint u0)

(define-map rental-listings
    uint
    {
        offset-id: uint,
        lender: principal,
        rental-price: uint,
        duration-blocks: uint,
        available: bool,
    }
)

(define-map active-rentals
    uint
    {
        rental-id: uint,
        renter: principal,
        started-at: uint,
        ends-at: uint,
    }
)

(define-public (create-rental-listing
        (offset-id uint)
        (rental-price uint)
        (duration-blocks uint)
    )
    (let (
            (offset-data (unwrap! (map-get? offsets offset-id) err-not-found))
            (rental-id (+ (var-get rental-id-nonce) u1))
        )
        (asserts! (is-eq tx-sender (get owner offset-data)) err-offset-not-owned)
        (asserts! (is-none (map-get? retired-offsets offset-id)) err-offset-already-retired)
        (asserts! (is-none (map-get? active-rentals offset-id)) err-rental-active)
        (asserts! (> rental-price u0) err-invalid-amount)
        (asserts! (> duration-blocks u0) err-invalid-duration)
        (map-set rental-listings rental-id {
            offset-id: offset-id,
            lender: tx-sender,
            rental-price: rental-price,
            duration-blocks: duration-blocks,
            available: true,
        })
        (var-set rental-id-nonce rental-id)
        (ok rental-id)
    )
)

(define-public (rent-offset (rental-id uint))
    (let (
            (listing (unwrap! (map-get? rental-listings rental-id) err-rental-not-found))
            (offset-id (get offset-id listing))
            (ends-at (+ stacks-block-height (get duration-blocks listing)))
        )
        (asserts! (get available listing) err-rental-not-found)
        (asserts! (is-none (map-get? active-rentals offset-id)) err-rental-active)
        (try! (stx-transfer? (get rental-price listing) tx-sender (get lender listing)))
        (map-set rental-listings rental-id (merge listing { available: false }))
        (map-set active-rentals offset-id {
            rental-id: rental-id,
            renter: tx-sender,
            started-at: stacks-block-height,
            ends-at: ends-at,
        })
        (ok ends-at)
    )
)

(define-public (end-rental (offset-id uint))
    (let ((rental (unwrap! (map-get? active-rentals offset-id) err-rental-not-found)))
        (asserts! (>= stacks-block-height (get ends-at rental)) err-rental-active)
        (map-delete active-rentals offset-id)
        (ok true)
    )
)

(define-read-only (get-rental-listing (rental-id uint))
    (map-get? rental-listings rental-id)
)

(define-read-only (get-active-rental (offset-id uint))
    (map-get? active-rentals offset-id)
)

(define-read-only (is-offset-rented (offset-id uint))
    (is-some (map-get? active-rentals offset-id))
)

(define-map project-discounts
    uint
    {
        discount-percentage: uint,
        expires-at: uint,
        uses-remaining: uint,
        total-uses: uint,
    }
)

(define-public (create-discount
        (project-id uint)
        (discount-percentage uint)
        (duration-blocks uint)
        (max-uses uint)
    )
    (let ((project (unwrap! (map-get? projects project-id) err-not-found)))
        (asserts! (is-eq tx-sender (get owner project)) err-unauthorized)
        (asserts! (is-none (map-get? project-discounts project-id)) err-discount-exists)
        (asserts! (and (> discount-percentage u0) (<= discount-percentage u100)) err-invalid-discount)
        (asserts! (> duration-blocks u0) err-invalid-duration)
        (map-set project-discounts project-id {
            discount-percentage: discount-percentage,
            expires-at: (+ stacks-block-height duration-blocks),
            uses-remaining: max-uses,
            total-uses: max-uses,
        })
        (ok true)
    )
)

(define-public (remove-discount (project-id uint))
    (let ((project (unwrap! (map-get? projects project-id) err-not-found)))
        (asserts! (is-eq tx-sender (get owner project)) err-unauthorized)
        (map-delete project-discounts project-id)
        (ok true)
    )
)

(define-read-only (get-effective-price (project-id uint))
    (match (map-get? projects project-id)
        project
            (match (map-get? project-discounts project-id)
                discount
                    (if (and
                            (> (get uses-remaining discount) u0)
                            (< stacks-block-height (get expires-at discount))
                        )
                        (some (- (get price-per-offset project)
                            (/ (* (get price-per-offset project) (get discount-percentage discount)) u100)
                        ))
                        (some (get price-per-offset project))
                    )
                (some (get price-per-offset project))
            )
        none
    )
)

(define-read-only (get-discount-info (project-id uint))
    (map-get? project-discounts project-id)
)

(define-read-only (is-discount-active (project-id uint))
    (match (map-get? project-discounts project-id)
        discount
            (and
                (> (get uses-remaining discount) u0)
                (< stacks-block-height (get expires-at discount))
            )
        false
    )
)